# Rejeu openMSX de la ROM Ninja Gaiden v6 (ASCII8) : ticks de jeu et presentations d'ecran.
# Variables d'environnement : PROBE_OUT (fichier de sortie), NG_SCENARIO (walk ou intro), SHOT_PREFIX (captures).
# walk  : 500 images de boot, fleche droite maintenue 1000 images (meme scenario que tools/measure_emu.py).
# intro : demarrage avec l'intro (ROM NG_KEEP_INTRO=1), impulsions sur Espace, captures toutes les 400 images.
set throttle off
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set scenario walk
if {[info exists ::env(NG_SCENARIO)]} { set scenario $::env(NG_SCENARIO) }
set prefix /tmp/ng_v6_$scenario
if {[info exists ::env(SHOT_PREFIX)]} { set prefix $::env(SHOT_PREFIX) }
set out [open $::env(PROBE_OUT) w]
set boot 500
set total 1700
if {$scenario ne "walk"} { set total 2600 }
set f 0
set ticks 0
set flips 0
set prev_t 0
set prev_e 0

proc finish {} {
    global out boot total ticks flips scenario
    set pal 0
    catch { set pal [expr {([vdpreg 9] & 2) != 0}] }
    set hz [expr {$pal ? 50.0 : 60.0}]
    set sec [expr {($total - $boot) / $hz}]
    puts $out "scenario=$scenario video=[expr {$pal ? "PAL" : "NTSC"}] frames_mesurees=[expr {$total - $boot}]"
    puts $out "ticks_jeu=$ticks presentations=$flips"
    puts $out [format "images_jeu_par_s=%.2f images_ecran_par_s=%.2f" [expr {$ticks / $sec}] [expr {$flips / $sec}]]
    close $out
    exit
}

proc step {} {
    global f out boot total scenario prefix prev_t prev_e ticks flips
    incr f
    set t [peek 0xdff9]
    set e [peek 0xf00d]
    if {$f > $boot} {
        incr ticks [expr {($t - $prev_t) & 255}]
        if {$e != $prev_e} { incr flips }
    }
    set prev_t $t
    set prev_e $e
    if {$scenario eq "walk"} {
        if {$f == $boot} { keymatrixdown 8 0x80 }
        if {$f == $boot + 1000} { keymatrixup 8 0x80 }
    } else {
        if {$f > 300 && ($f % 100) == 0} { keymatrixdown 8 0x01 }
        if {$f > 300 && ($f % 100) == 6} { keymatrixup 8 0x01 }
    }
    if {($f % 400) == 0 || $f == $total - 1} { screenshot ${prefix}_$f.png }
    if {($f % 100) == 0} { puts $out "frame=$f ticks=$ticks presentations=$flips compteur=$t epage=$e" ; flush $out }
    if {$f >= $total} { finish ; return }
    after frame step
}
after frame step
