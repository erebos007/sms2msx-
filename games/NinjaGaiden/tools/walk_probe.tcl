# Sonde de marche : comme stage_menu_test.tcl, choisit un stage (NG_MENU_SEL = stage*4 + acte) puis appuie sur Espace ; des que la logique tourne
# (mode $DFF2 = 1 et ticks $DFF9 qui avancent), maintient la fleche droite pendant NG_WALK_FRAMES images (1200 par defaut) et releve le defilement SMS
# ram_C6C0 ($C6C0) et les ticks par image. Sortie : PROBE_OUT.
catch { set throttle off }
catch { set mute on }
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set entries {2 3 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 30 31}
set raw 2
if {[info exists ::env(NG_MENU_SEL)]} { set raw $::env(NG_MENU_SEL) }
set walk_n 1200
if {[info exists ::env(NG_WALK_FRAMES)]} { set walk_n $::env(NG_WALK_FRAMES) }
set target [lsearch -exact $entries $raw]
if {$target < 0} { set target 0 }
set keys {}
set cur 0
if {$target >= 14} { lappend keys 0x80 ; set cur 14 }
for {set i 0} {$i < $target - $cur} {incr i} { lappend keys 0x40 }
set out [open $::env(PROBE_OUT) w]
puts $out "cible=valeur $raw (stage [expr {$raw >> 2}] acte [expr {$raw & 3}]) entree=$target touches=[llength $keys] images_de_marche=$walk_n"
flush $out
set f 0
set ready -1
set fire_f -1
set run_n 0
set w0 -1
set sprev -1
set tkprev -1
set w_frames 0
set w_ticks 0
set w_px 0
set w_signed 0
set dl {}
set hist [dict create]
set blk_t 0
set blk_px 0
set blocks {}
proc win_max {l n} {
    set len [llength $l]
    if {$len < $n} { return -1.0 }
    set sum 0.0
    for {set i 0} {$i < $n} {incr i} { set sum [expr {$sum + [lindex $l $i]}] }
    set best $sum
    for {set i $n} {$i < $len} {incr i} {
        set sum [expr {$sum + [lindex $l $i] - [lindex $l [expr {$i - $n}]]}]
        if {$sum > $best} { set best $sum }
    }
    return $best
}
proc finish {} {
    global out dl hist blocks w_frames w_ticks w_px w_signed
    set mx 0.0
    set nz 0
    foreach v $dl {
        if {$v > $mx} { set mx $v }
        if {$v > 0} { incr nz }
    }
    set hl {}
    dict for {k v} $hist { lappend hl [list $k $v] }
    set hl [lsort -integer -index 0 $hl]
    set hs {}
    foreach p $hl { lappend hs [join $p :] }
    set pt 0.0
    set pz 0.0
    if {$w_ticks > 0} {
        set pt [expr {double($w_px) / $w_ticks}]
        set pz [expr {100.0 * $nz / $w_ticks}]
    }
    puts $out [format "marche_defilement : images=%d ticks=%d defilement_total=%d px (signe %d) moyenne=%.2f px/tick ticks_avec_defilement=%.1f %% max_par_tick=%.1f max_sur_25_ticks=%.1f max_sur_50_ticks=%.1f max_sur_100_ticks=%.1f" $w_frames $w_ticks $w_px $w_signed $pt $pz $mx [win_max $dl 25] [win_max $dl 50] [win_max $dl 100]]
    puts $out "ticks_isoles (delta_px:ticks) : [join $hs { }]"
    puts $out "blocs_de_100_ticks (px) : [join $blocks { }]"
    puts $out "fin : stage=[peek 0xdfd0] acte=[peek 0xdfd1] mode=[peek 0xdff2] C6C0=[peek 0xc6c0]"
}
proc step_body {} {
    global f ready fire_f run_n w0 sprev tkprev w_frames w_ticks w_px w_signed dl hist blk_t blk_px blocks out keys target walk_n
    incr f
    if {$f > 6000} {
        puts $out "ECHEC : delai depasse (images=$f) stage=[peek 0xdfd0] acte=[peek 0xdfd1] mode=[peek 0xdff2]"
        close $out
        exit
    }
    if {$ready < 0} {
        if {[peek 0xd003] == 0x5a && $f > 100} {
            set ready $f
            puts $out "menu_pret_image=$f SEL=[peek 0xd000]"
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
    if {$w0 < 0} {
        if {$f - $fire_f > 100 && [peek 0xdff2] == 1} {
            if {$tkprev >= 0 && $tk != $tkprev} { incr run_n }
            if {$run_n >= 60} {
                set w0 $f
                keymatrixdown 8 0x80
                puts $out "marche_debut_image=$f (Espace +[expr {$f - $fire_f}]) stage=[peek 0xdfd0] acte=[peek 0xdfd1]"
                flush $out
            }
        }
        set tkprev $tk
        return
    }
    set s [peek 0xc6c0]
    if {$sprev >= 0} {
        set d [expr {($s - $sprev) & 255}]
        if {$d > 127} { set d [expr {$d - 256}] }
        set dt [expr {($tk - $tkprev) & 255}]
        incr w_frames
        incr w_ticks $dt
        incr w_px [expr {abs($d)}]
        incr w_signed $d
        if {$dt >= 1} {
            for {set i 0} {$i < $dt} {incr i} { lappend dl [expr {double(abs($d)) / $dt}] }
            if {$dt == 1} { dict incr hist $d }
        }
        incr blk_t $dt
        incr blk_px [expr {abs($d)}]
        if {$blk_t >= 100} {
            lappend blocks $blk_px
            set blk_t 0
            set blk_px 0
        }
    }
    set sprev $s
    set tkprev $tk
    if {$w_frames >= $walk_n} {
        keymatrixup 8 0x80
        finish
        close $out
        exit
    }
}
proc step {} {
    global out
    if {[catch { step_body } err]} {
        catch { puts $out "ERREUR Tcl : $err" ; close $out }
        exit
    }
    after frame step
}
after frame step
