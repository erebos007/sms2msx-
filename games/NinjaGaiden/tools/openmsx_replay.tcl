# Rejeu openMSX de la ROM Ninja Gaiden v6 (ASCII8) : cadence de jeu, presentations, progression des modes de jeu.
# Variables d'environnement : PROBE_OUT (fichier de sortie), NG_SCENARIO (walk ou intro), SHOT_PREFIX (captures).
# walk  : fleche droite maintenue a partir de l'image 500 (ROM a demarrage direct dans le stage 1).
# intro : ROM NG_KEEP_INTRO=1 ; impulsions sur Espace des l'image 300 ; a partir de l'image 1500, fleche droite
#         maintenue et impulsions sur N (bouton 2), pour traverser le jeu.
# La cadence est mesuree a partir du premier changement du compteur de ticks ($DFF9) : le boot du BIOS est exclu.
# Le mode de jeu ($DFF2), le stage ($DFD0) et l'acte ($DFD1) sont journalises a chaque changement, avec une capture.
set throttle off
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set scenario walk
if {[info exists ::env(NG_SCENARIO)]} { set scenario $::env(NG_SCENARIO) }
set prefix /tmp/ng_v6_$scenario
if {[info exists ::env(SHOT_PREFIX)]} { set prefix $::env(SHOT_PREFIX) }
set out [open $::env(PROBE_OUT) w]
set total 1700
if {$scenario ne "walk"} { set total 4000 }
set f 0
set start -1
set ticks 0
set flips 0
set prev_t -1
set prev_e -1
set prev_state ""
set nshots 0

proc game_state {} {
    return "mode=[peek 0xdff2] stage=[peek 0xdfd0] act=[peek 0xdfd1]"
}

proc finish {} {
    global out total start ticks flips scenario
    set pal 0
    catch { set pal [expr {([vdpreg 9] & 2) != 0}] }
    set hz [expr {$pal ? 50.0 : 60.0}]
    puts $out "scenario=$scenario video=[expr {$pal ? "PAL" : "NTSC"}] premier_tick=$start frames_totales=$total"
    if {$start >= 0 && $total > $start} {
        set sec [expr {($total - $start) / $hz}]
        puts $out "frames_mesurees=[expr {$total - $start}] ticks_jeu=$ticks presentations=$flips"
        puts $out [format "images_jeu_par_s=%.2f images_ecran_par_s=%.2f" [expr {$ticks / $sec}] [expr {$flips / $sec}]]
    } else {
        puts $out "aucun tick de jeu observe"
    }
    puts $out "etat_final: [game_state]"
    close $out
    exit
}

proc step {} {
    global f out total scenario prefix start ticks flips prev_t prev_e prev_state nshots
    incr f
    set t [peek 0xdff9]
    set e [peek 0xf00d]
    if {$prev_t >= 0 && $t != $prev_t && $start < 0} { set start $f }
    if {$start >= 0} {
        incr ticks [expr {($t - $prev_t) & 255}]
        if {$e != $prev_e} { incr flips }
    }
    set prev_t $t
    set prev_e $e
    if {$scenario eq "walk"} {
        if {$f == 500} { keymatrixdown 8 0x80 }
        if {$f == 1500} { keymatrixup 8 0x80 }
    } else {
        if {$f > 300 && ($f % 100) == 0} { keymatrixdown 8 0x01 }
        if {$f > 300 && ($f % 100) == 6} { keymatrixup 8 0x01 }
        if {$f == 1500} { keymatrixdown 8 0x80 }
        if {$f > 1500 && ($f % 90) == 45} { keymatrixdown 4 0x08 }
        if {$f > 1500 && ($f % 90) == 50} { keymatrixup 4 0x08 }
    }
    set s [game_state]
    if {$s ne $prev_state} {
        puts $out "frame=$f $s ticks=$ticks presentations=$flips"
        set prev_state $s
        if {$nshots < 20} { screenshot ${prefix}_etat$f.png ; incr nshots }
    }
    if {($f % 400) == 0 || $f == $total - 1} { screenshot ${prefix}_$f.png }
    if {($f % 200) == 0} { puts $out "frame=$f ticks=$ticks presentations=$flips compteur=$t epage=$e [game_state]" ; flush $out }
    if {$f >= $total} { finish ; return }
    after frame step
}
after frame step
