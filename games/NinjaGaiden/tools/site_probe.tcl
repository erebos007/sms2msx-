# Sonde par site d'appel du shim : choisit un stage (NG_MENU_SEL = stage*4 + acte), appuie sur Espace, attend que les ticks avancent, puis pendant
# NG_SITE_FRAMES images (600 par defaut) compte les passages dans le shim (entree $E200, sortie rx) par adresse d'appel et par type d'operation,
# et echantillonne le PC toutes les 1,37 ms de temps emule : un echantillon dans $E000-$EFFF est attribue au site d'appel en cours.
# Les echantillons hors appel RST sont ranges par etiquette de l'etage 2, par tranche de temps, et par appelant trouve dans la pile.
# NG_SITE_WALK=1 maintient la fleche droite pendant la fenetre. Symboles : ci-artifacts/symbols.txt (ROM d'origine + moteur) et ci-artifacts/stage2.map.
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
set NSL 12
set target [lsearch -exact $entries $raw]
if {$target < 0} { set target 0 }
set keys {}
set cur 0
if {$target >= 14} { lappend keys 0x80 ; set cur 14 }
for {set i 0} {$i < $target - $cur} {incr i} { lappend keys 0x40 }
set out [open $::env(PROBE_OUT) w]
puts $out "cible=valeur $raw (stage [expr {$raw >> 2}] acte [expr {$raw & 3}]) marche=$walk fenetre=$win images"
flush $out
set idnames {ctrl_a data_a outc_a outc_b outc_d outc_e outc_h outc_l outi outd otir in_stat in_data in_pad1 in_pad2 inc_a inc_l inc_c irq nop}
set rx_addr 0
set sh_addr 0xe200
proc load_syms {} {
    global syml rx_addr sh_addr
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
                lappend syml(S2) [list $ad $nm]
                if {$nm eq "rx"} { set rx_addr $ad }
                if {$nm eq "shim_rst0"} { set sh_addr $ad }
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
proc find_caller {} {
    set sp [reg SP]
    set bank [peek 0xe114]
    for {set i 0} {$i < 16} {incr i} {
        set a [expr {($sp + 2 * $i) & 0xffff}]
        set w [expr {[peek $a] | ([peek [expr {($a + 1) & 0xffff}]] << 8)}]
        if {$w < 3 || $w >= 0xc000} { continue }
        set op [peek [expr {$w - 3}]]
        if {$op == 0xcd || ($op & 0xc7) == 0xc4} {
            if {$w >= 0xa000} { set k E } else { set k [site_key $bank $w] }
            return [format "%04X(%s)" [expr {$w - 3}] [sym_lookup $k [expr {$w - 3}]]]
        }
    }
    return "?"
}
load_syms
set stk {}
set active 0
set hits [dict create]
set cost [dict create]
set callcost [dict create]
set callers [dict create]
set slc [dict create]
set tot 0
set shim 0
set nframes 0
set ticks 0
proc on_enter {} {
    global stk hits active
    set sp [reg SP]
    set ret [expr {[peek $sp] | ([peek [expr {$sp + 1}]] << 8)}]
    set id [peek $ret]
    set key "[peek 0xe114]:[format %04X [expr {$ret - 1}]]:$id"
    if {[llength $stk] > 24} { set stk {} }
    lappend stk $key
    if {$active} { dict incr hits $key }
}
proc on_exit {} {
    global stk
    if {[llength $stk] > 0} { set stk [lrange $stk 0 end-1] }
}
proc samp {} {
    global active stk cost callcost callers slc tot shim nframes win NSL
    catch {
        if {$active} {
            incr tot
            set pc [reg PC]
            if {$pc >= 0xe000 && $pc < 0xf000} {
                incr shim
                if {[llength $stk] > 0} {
                    dict incr cost [lindex $stk end]
                } else {
                    set lab [lindex [split [sym_lookup S2 $pc] +] 0]
                    dict incr callcost $lab
                    set sl [expr {$nframes * $NSL / $win}]
                    if {$sl >= $NSL} { set sl [expr {$NSL - 1}] }
                    dict incr slc "$sl $lab"
                    dict incr callers "$lab < [find_caller]"
                }
            }
        }
    }
    after time 0.00137 samp
}
catch { debug set_bp $sh_addr {} {on_enter} }
if {$rx_addr != 0} { catch { debug set_bp $rx_addr {} {on_exit} } }
after time 0.00137 samp
proc top_list {d n} {
    set l {}
    dict for {k v} $d { lappend l [list $k $v] }
    set l [lsort -integer -decreasing -index 1 $l]
    return [lrange $l 0 [expr {$n - 1}]]
}
proc finish {} {
    global out hits cost callcost callers slc tot shim nframes ticks idnames win NSL
    set tk [expr {$ticks > 0 ? $ticks : 1}]
    set tt [expr {$tot > 0 ? $tot : 1}]
    puts $out [format "fenetre : images=%d ticks=%d echantillons=%d dont_dans_E000-EFFF=%d (%.1f %%)" $nframes $ticks $tot $shim [expr {100.0 * $shim / $tt}]]
    set keys [dict keys $hits]
    foreach k [dict keys $cost] { if {[lsearch -exact $keys $k] < 0} { lappend keys $k } }
    set rh [dict create]
    set rc [dict create]
    set ih [dict create]
    set ic [dict create]
    set sc [dict create]
    foreach k $keys {
        set p [split $k :]
        set bank [lindex $p 0]
        set a [expr "0x[lindex $p 1]"]
        set id [lindex $p 2]
        set idn [lindex $idnames [expr {$id / 4}]]
        set sn [sym_lookup [site_key $bank $a] $a]
        set nm [lindex [split $sn +] 0]
        set h 0
        set c 0
        if {[dict exists $hits $k]} { set h [dict get $hits $k] }
        if {[dict exists $cost $k]} { set c [dict get $cost $k] }
        dict incr rh $nm $h
        dict incr rc $nm $c
        dict incr ih $idn $h
        dict incr ic $idn $c
        dict set sc "$sn $idn" [list $c $h]
    }
    puts $out "routines du jeu (cout = echantillons dans le shim ; appels) :"
    foreach e [top_list $rc 20] {
        set nm [lindex $e 0]
        puts $out [format "  %-30s cout=%d (%.1f %% des ech.) appels=%d (%.1f par tick)" $nm [lindex $e 1] [expr {100.0 * [lindex $e 1] / $tt}] [dict get $rh $nm] [expr {double([dict get $rh $nm]) / $tk}]]
    }
    puts $out "sites (adresse+decalage type) :"
    set sl {}
    dict for {k v} $sc { lappend sl [list $k [lindex $v 0] [lindex $v 1]] }
    set sl [lsort -integer -decreasing -index 1 $sl]
    foreach e [lrange $sl 0 19] { puts $out [format "  %-40s cout=%d appels=%d" [lindex $e 0] [lindex $e 1] [lindex $e 2]] }
    puts $out "types d'operation (cout ; appels) :"
    foreach e [top_list $ic 20] { puts $out [format "  %-10s cout=%d appels=%d" [lindex $e 0] [lindex $e 1] [dict get $ih [lindex $e 0]]] }
    puts $out "appels directs dans le shim sans RST (cout par routine de l'etage 2) :"
    foreach e [top_list $callcost 10] { puts $out [format "  %-20s %d" [lindex $e 0] [lindex $e 1]] }
    puts $out [format "profil temporel (echantillons par tranche de %d images ; etiquettes principales) :" [expr {$win / $NSL}]]
    foreach e [top_list $callcost 8] {
        set lab [lindex $e 0]
        set row {}
        for {set s 0} {$s < $NSL} {incr s} {
            set v 0
            if {[dict exists $slc "$s $lab"]} { set v [dict get $slc "$s $lab"] }
            lappend row $v
        }
        puts $out [format "  %-14s %s" $lab [join $row { }]]
    }
    puts $out "appelants hors etage 2 (etiquette < adresse du call et symbole, par la pile) :"
    foreach e [top_list $callers 25] { puts $out [format "  %5d  %s" [lindex $e 1] [lindex $e 0]] }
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
