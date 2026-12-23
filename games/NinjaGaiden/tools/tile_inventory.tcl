# Inventaire des blocs de tuiles : choisit un stage (NG_MENU_SEL = stage*4 + acte), attend que les ticks avancent, puis pendant NG_SITE_FRAMES images
# releve chaque appel de msx_outi32 qui n'est ni une palette ni un envoi differe, et fusionne les envois consecutifs (source +32, destination +32, meme classe)
# en blocs : banque, adresse source (mod 4), destination, nombre de tuiles, nombre d'envois par tuile. Symboles : ci-artifacts/stage2.map.
catch { set throttle off }
catch { set mute on }
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set entries {2 3 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 30 31}
set raw 2
if {[info exists ::env(NG_MENU_SEL)]} { set raw $::env(NG_MENU_SEL) }
set win 600
if {[info exists ::env(NG_SITE_FRAMES)]} { set win $::env(NG_SITE_FRAMES) }
set target [lsearch -exact $entries $raw]
if {$target < 0} { set target 0 }
set keys {}
set cur 0
if {$target >= 14} { lappend keys 0x80 ; set cur 14 }
for {set i 0} {$i < $target - $cur} {incr i} { lappend keys 0x40 }
set out [open $::env(PROBE_OUT) w]
puts $out "cible=valeur $raw (stage [expr {$raw >> 2}] acte [expr {$raw & 3}]) fenetre=$win images"
flush $out
set a_outi32 0
set a_e003 0xe003
if {[file exists ci-artifacts/stage2.map]} {
    set fh [open ci-artifacts/stage2.map r]
    while {[gets $fh line] >= 0} {
        if {[regexp {^(\w+)\s*=\s*\$([0-9A-Fa-f]+)} $line -> nm hx]} {
            if {$nm eq "msx_outi32"} { set a_outi32 [expr "0x$hx"] }
            if {$nm eq "L_E003"} { set a_e003 [expr "0x$hx"] }
        }
    }
    close $fh
}
set active 0
set nout 0
set cls [dict create]
set seen [dict create]
set nframes 0
set ticks 0
proc on_outi32 {} {
    global active nout cls seen a_e003
    if {!$active} { return }
    incr nout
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
    if {$c ne "cram" && $c ne "differe"} {
        dict incr seen "$c $bank $hl $va"
    }
}
if {$a_outi32 != 0} { catch { debug set_bp $a_outi32 {} {on_outi32} } }
proc blk_line {c b s d n lo hi} {
    return [format "  %-22s banque %2d src=%04X (mod4=%d) dest=%04X tuiles=%d envois/tuile=%d-%d" $c $b $s [expr {$s & 3}] $d $n $lo $hi]
}
proc finish {} {
    global out cls seen nout nframes ticks
    set tn [expr {$nout > 0 ? $nout : 1}]
    puts $out [format "fenetre : images=%d ticks=%d msx_outi32=%d" $nframes $ticks $nout]
    set l {}
    dict for {k v} $cls { lappend l [list $k $v] }
    foreach e [lsort -integer -decreasing -index 1 $l] { puts $out [format "  %-24s %5d (%.1f %%)" [lindex $e 0] [lindex $e 1] [expr {100.0 * [lindex $e 1] / $tn}]] }
    set recs {}
    dict for {k n} $seen {
        lassign $k c bank hl va
        lappend recs [list $bank $hl $va $n $c]
    }
    set recs [lsort -integer -index 1 $recs]
    set recs [lsort -integer -index 0 $recs]
    set lines {}
    set cn 0
    set pb -1
    set ps 0
    set pd 0
    set pc ""
    foreach r $recs {
        lassign $r b s d n c
        if {$cn > 0 && $b == $pb && $c eq $pc && $s == $ps + 32 && $d == $pd + 32} {
            incr cn
            if {$n < $lo} { set lo $n }
            if {$n > $hi} { set hi $n }
        } else {
            if {$cn > 0} { lappend lines [blk_line $cc $cb $cs $cd $cn $lo $hi] }
            set cb $b
            set cs $s
            set cd $d
            set cc $c
            set cn 1
            set lo $n
            set hi $n
        }
        set pb $b
        set ps $s
        set pd $d
        set pc $c
    }
    if {$cn > 0} { lappend lines [blk_line $cc $cb $cs $cd $cn $lo $hi] }
    puts $out [format "blocs hors chemin rapide : %d (30 premiers)" [llength $lines]]
    foreach ln [lrange $lines 0 29] { puts $out $ln }
}
proc step_body {} {
    global f ready fire_f run_n tkprev active win nframes ticks keys target out
    incr f
    if {$f > 7000} {
        puts $out "ECHEC : delai depasse (images=$f) stage=[peek 0xdfd0] acte=[peek 0xdfd1] mode=[peek 0xdff2]"
        close $out
        exit
    }
    if {$ready < 0} {
        if {[peek 0xd003] == 0x5a && $f > 100} {
            set ready $f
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
