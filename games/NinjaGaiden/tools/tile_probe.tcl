# Sonde des envois de tuiles : choisit un stage (NG_MENU_SEL = stage*4 + acte), attend que les ticks avancent, puis pendant NG_SITE_FRAMES images
# classe chaque appel de msx_outi32 (envoi d'une tuile de 32 octets) : cram, destination hors zone des motifs, source non alignee, source hors fenetre ROM,
# banque sans miroir preconverti (table L_E003), file pleine, ou differe (chemin rapide v14). Les appels sont ranges par banque et adresse d'appel du jeu.
# Mesure aussi la redondance (meme source et meme destination que le dernier envoi a cette destination), les paires banque:source>destination,
# les adresses sources exactes des envois hors chemin rapide et la repartition de hl & 3 par banque.
# NG_SITE_WALK=1 maintient la fleche droite. Symboles : ci-artifacts/symbols.txt et ci-artifacts/stage2.map.
catch { set throttle off }
catch { set mute on }
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set entries {2 3 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 30 31}
set raw 2
if {[info exists ::env(NG_MENU_SEL)]} { set raw $::env(NG_MENU_SEL) }
set walk 0
if {[info exists ::env(NG_SITE_WALK)]} { set walk $::env(NG_SITE_WALK) }
set win 600
if {[info exists ::env(NG_SITE_FRAMES)]} { set win $::env(NG_SITE_FRAMES) }
set target [lsearch -exact $entries $raw]
if {$target < 0} { set target 0 }
set keys {}
set cur 0
if {$target >= 14} { lappend keys 0x80 ; set cur 14 }
for {set i 0} {$i < $target - $cur} {incr i} { lappend keys 0x40 }
set out [open $::env(PROBE_OUT) w]
puts $out "cible=valeur $raw (stage [expr {$raw >> 2}] acte [expr {$raw & 3}]) marche=$walk fenetre=$win images"
flush $out
set a_outi32 0
set a_conv 0
set a_e003 0xe003
proc load_syms {} {
    global syml a_outi32 a_conv a_e003
    if {[file exists ci-artifacts/symbols.txt]} {
        set fh [open ci-artifacts/symbols.txt r]
        while {[gets $fh line] >= 0} {
            set p [split $line { }]
            if {[llength $p] == 3} { lappend syml([lindex $p 0]) [list [expr "0x[lindex $p 1]"] [lindex $p 2]] }
        }
        close $fh
    }
    if {[file exists ci-artifacts/stage2.map]} {
        set fh [open ci-artifacts/stage2.map r]
        while {[gets $fh line] >= 0} {
            if {[regexp {^(\w+)\s*=\s*\$([0-9A-Fa-f]+)} $line -> nm hx]} {
                set ad [expr "0x$hx"]
                if {$nm eq "msx_outi32"} { set a_outi32 $ad }
                if {$nm eq "conv_row"} { set a_conv $ad }
                if {$nm eq "L_E003"} { set a_e003 $ad }
            }
        }
        close $fh
    }
    if {[array exists syml]} {
        foreach k [array names syml] { set syml($k) [lsort -integer -index 0 $syml($k)] }
    }
}
proc sym_lookup {key addr} {
    global syml
    if {![array exists syml] || ![info exists syml($key)]} { return [format %04X $addr] }
    set l $syml($key)
    set lo 0
    set hi [expr {[llength $l] - 1}]
    set best -1
    while {$lo <= $hi} {
        set mid [expr {($lo + $hi) / 2}]
        if {[lindex $l $mid 0] <= $addr} { set best $mid ; set lo [expr {$mid + 1}] } else { set hi [expr {$mid - 1}] }
    }
    if {$best < 0} { return [format %04X $addr] }
    set e [lindex $l $best]
    return [format "%s+%d" [lindex $e 1] [expr {$addr - [lindex $e 0]}]]
}
proc site_key {bank a} {
    if {$a < 0x8000} { return F }
    return [format %02d $bank]
}
load_syms
set active 0
set nout 0
set nconv 0
set cls [dict create]
set sites [dict create]
set srcp [dict create]
set last [dict create]
set red [dict create]
set pairs [dict create]
set srcx [dict create]
set al [dict create]
set nframes 0
set ticks 0
proc on_outi32 {} {
    global active nout cls sites srcp a_e003 last red pairs srcx al
    if {!$active} { return }
    incr nout
    set sp [reg SP]
    set ret [expr {[peek $sp] | ([peek [expr {$sp + 1}]] << 8)}]
    set site [expr {$ret - 3}]
    set bank [peek 0xe114]
    set hl [reg HL]
    set va [expr {[peek 0xf003] | ([peek 0xf004] << 8)}]
    set nt [expr {[peek 0xf006] | ([peek 0xf007] << 8)}]
    set code [peek 0xf002]
    set q [peek 0xed10]
    if {$code == 3} {
        set c cram
    } elseif {($va & 0x1f) != 0 || ($va + 32) > $nt} {
        set c dest_hors_motifs
    } elseif {($hl & 3) != 0} {
        set c src_non_alignee
    } elseif {$hl < 0x8000 || $hl >= 0xc000} {
        set c src_hors_rom
    } elseif {[peek [expr {$a_e003 + $bank}]] == 0} {
        set c src_banque_sans_miroir
    } elseif {$q >= 32} {
        set c file_pleine
    } else {
        set c differe
    }
    dict incr cls $c
    dict incr sites "$c [format %02d $bank] [format %04X $site]"
    if {$c ne "differe" && $c ne "cram"} {
        dict incr srcp "$c banque=$bank page=[format %02X [expr {$hl >> 8}]]"
    }
    if {$c ne "cram" && $c ne "dest_hors_motifs"} {
        set sk "[format %02d $bank]:[format %04X $hl]"
        if {[dict exists $last $va] && [dict get $last $va] eq $sk} { dict incr red $c }
        dict set last $va $sk
        dict incr pairs "$sk>[format %04X $va]"
        if {[string match src_* $c]} {
            dict incr srcx $sk
            dict incr al "[format %02d $bank] mod4=[expr {$hl & 3}] ($c)"
        }
    }
}
proc on_conv {} {
    global active nconv
    if {$active} { incr nconv }
}
if {$a_outi32 != 0} { catch { debug set_bp $a_outi32 {} {on_outi32} } }
if {$a_conv != 0} { catch { debug set_bp $a_conv {} {on_conv} } }
proc top_list {d n} {
    set l {}
    dict for {k v} $d { lappend l [list $k $v] }
    set l [lsort -integer -decreasing -index 1 $l]
    return [lrange $l 0 [expr {$n - 1}]]
}
proc finish {} {
    global out cls sites srcp nout nconv nframes ticks red pairs srcx al
    set tk [expr {$ticks > 0 ? $ticks : 1}]
    set tn [expr {$nout > 0 ? $nout : 1}]
    puts $out [format "fenetre : images=%d ticks=%d msx_outi32=%d (%.2f par tick) conv_row=%d" $nframes $ticks $nout [expr {double($nout) / $tk}] $nconv]
    puts $out "classes des envois de tuile :"
    foreach e [top_list $cls 10] { puts $out [format "  %-24s %5d (%.1f %%)" [lindex $e 0] [lindex $e 1] [expr {100.0 * [lindex $e 1] / $tn}]] }
    puts $out "redondance (meme source et meme destination que le dernier envoi a cette destination) :"
    foreach e [top_list $cls 10] {
        set c [lindex $e 0]
        set r 0
        if {[dict exists $red $c]} { set r [dict get $red $c] }
        puts $out [format "  %-24s redondants=%d sur %d" $c $r [lindex $e 1]]
    }
    puts $out [format "paires banque:source>destination distinctes : %d" [dict size $pairs]]
    foreach e [top_list $pairs 8] { puts $out [format "  %5d  %s" [lindex $e 1] [lindex $e 0]] }
    puts $out "repartition de hl & 3 pour les sources hors chemin rapide :"
    foreach e [top_list $al 10] { puts $out [format "  %5d  %s" [lindex $e 1] [lindex $e 0]] }
    puts $out [format "adresses sources hors chemin rapide (banque:adresse, triees, %d distinctes, 64 premieres) :" [dict size $srcx]]
    set line ""
    set n 0
    foreach k [lrange [lsort [dict keys $srcx]] 0 63] {
        append line " $k"
        incr n
        if {$n % 8 == 0} {
            puts $out " $line"
            set line ""
        }
    }
    if {$line ne ""} { puts $out " $line" }
    puts $out "sources hors chemin rapide (classe, banque, page haute de l'adresse) :"
    foreach e [top_list $srcp 20] { puts $out [format "  %5d  %s" [lindex $e 1] [lindex $e 0]] }
    puts $out "sites d'appel (classe banque adresse du call, symbole) :"
    foreach e [top_list $sites 25] {
        set p [split [lindex $e 0] { }]
        set bank [lindex $p 1]
        set a [expr "0x[lindex $p 2]"]
        puts $out [format "  %5d  %-22s %s:%s  %s" [lindex $e 1] [lindex $p 0] $bank [lindex $p 2] [sym_lookup [site_key $bank $a] $a]]
    }
}
proc step_body {} {
    global f ready fire_f run_n tkprev active walk win nframes ticks keys target out
    incr f
    if {$f > 7000} {
        puts $out "ECHEC : delai depasse (images=$f) stage=[peek 0xdfd0] acte=[peek 0xdfd1] mode=[peek 0xdff2]"
        close $out
        exit
    }
    if {$ready < 0} {
        if {[peek 0xd003] == 0x5a && $f > 100} {
            set ready $f
            puts $out "menu_pret_image=$f"
        }
        if {$f > 3000} {
            puts $out "ECHEC : menu jamais affiche (images=$f)"
            close $out
            exit
        }
        return
    }
    if {$fire_f < 0} {
        set t [expr {$f - $ready - 30}]
        set n [llength $keys]
        if {$t >= 0 && $t < 8 * $n} {
            set k [expr {$t / 8}]
            if {($t % 8) == 0} { keymatrixdown 8 [lindex $keys $k] }
            if {($t % 8) == 3} { keymatrixup 8 [lindex $keys $k] }
        }
        if {$f - $ready == 30 + 8 * $n + 20} {
            keymatrixdown 8 0x01
            set fire_f $f
            puts $out "espace_image=$f SEL=[peek 0xd000] (entree attendue $target)"
        }
        return
    }
    if {$f == $fire_f + 3} { keymatrixup 8 0x01 }
    set tk [peek 0xdff9]
    if {!$active} {
        if {$f - $fire_f > 100 && [peek 0xdff2] == 1} {
            if {$tkprev >= 0 && $tk != $tkprev} { incr run_n }
            if {$run_n >= 60} {
                set active 1
                if {$walk} { keymatrixdown 8 0x80 }
                puts $out "fenetre_debut_image=$f stage=[peek 0xdfd0] acte=[peek 0xdfd1]"
                flush $out
            }
        }
        set tkprev $tk
        return
    }
    incr nframes
    incr ticks [expr {($tk - $tkprev) & 255}]
    set tkprev $tk
    if {$nframes >= $win} {
        set active 0
        if {$walk} { keymatrixup 8 0x80 }
        finish
        close $out
        exit
    }
}
set f 0
set ready -1
set fire_f -1
set run_n 0
set tkprev -1
proc step {} {
    global out
    if {[catch { step_body } err]} {
        catch { puts $out "ERREUR Tcl : $err" ; close $out }
        exit
    }
    after frame step
}
after frame step
