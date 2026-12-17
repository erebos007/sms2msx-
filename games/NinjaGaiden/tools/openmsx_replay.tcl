# Rejeu openMSX de la ROM Ninja Gaiden v6 (ASCII8) : cadence de jeu, presentations, progression des modes de jeu.
# Variables d'environnement : PROBE_OUT (fichier de sortie), NG_SCENARIO (walk ou intro), SHOT_PREFIX (captures).
# walk  : fleche droite maintenue de l'image 500 a 1500 (ROM a demarrage direct dans le stage 1) ; une capture brute
#         par image video entre les images 800 et 1499 (shot_walk_f<N>.png) et une ligne `image R#2 EPAGE ticks` par image
#         dans shot_walk_frames.txt, analysees par analyze_frames.py.
#         A partir de l'image 1000, impulsions sur Espace (saut) toutes les 90 images pendant 25 images.
#         Des points d'arret sur les ecritures des ports 0x99 (registre 2 = page affichee) et 0x9A (palette) comptent celles qui
#         tombent hors du retour de balayage vertical (bit VR du registre d'etat 2) a partir de l'image 800.
# balayage : la fleche droite est relachee au debut du balayage (Ryu reste immobile) ; chaque ligne `balayage` donne aussi
#         la CRAM SMS complete (32 octets en hexadecimal : 16 couleurs de decor puis 16 de sprites).
# intro : ROM NG_KEEP_INTRO=1. Espace par impulsions des l'image 300 (intro, ecrans de titre), puis a partir de
#         l'image 1500 fleche droite maintenue et impulsions sur N. A partir de l'image 2700, balayage des 32 couples
#         stage/acte : poke de $DFD0/$DFD1 et de $DFF4 (mode suivant = 7), 200 images chacun, avec journal et capture.
# Cadence stable : ticks et presentations comptes entre l'image 800 et la fin (le boot du BIOS et le fondu initial
# sont exclus). Le mode de jeu ($DFF2), le stage ($DFD0) et l'acte ($DFD1) sont journalises a chaque changement.
set throttle off
set maxframeskip 0
set minframeskip 0
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
if {[info commands poke] eq ""} { proc poke {a v} { debug write memory $a $v } }
set scenario walk
if {[info exists ::env(NG_SCENARIO)]} { set scenario $::env(NG_SCENARIO) }
set prefix /tmp/ng_v6_$scenario
if {[info exists ::env(SHOT_PREFIX)]} { set prefix $::env(SHOT_PREFIX) }
set out [open $::env(PROBE_OUT) w]
set sweep0 2700
set sweeplen 200
set total 1700
if {$scenario ne "walk"} { set total [expr {$sweep0 + 32 * $sweeplen}] }
set f 0
set ticks 0
set flips 0
set prev_t -1
set prev_e -1
set prev_state ""
set nshots 0
set fr ""
if {$scenario eq "walk"} { set fr [open ${prefix}_frames.txt w] }
set t800 0
set fl800 0
set r2n 0
set r2out 0
set paln 0
set palout 0
set prev99 -1
proc vr_now {} {
    set vr 1
    catch { set vr [expr {([debug read "VDP status regs" 2] & 0x40) != 0}] }
    return $vr
}
proc ng_w99 {} {
    global prev99 r2n r2out
    set v $::wp_last_value
    if {$v == 0x82 && ($prev99 == 0x1f || $prev99 == 0x3f || $prev99 == 0x5f || $prev99 == 0x7f)} {
        incr r2n
        if {![vr_now]} { incr r2out }
    }
    set prev99 $v
}
proc ng_w9a {} {
    global paln palout
    incr paln
    if {![vr_now]} { incr palout }
}
catch { debug set_watchpoint write_io 0x99 {} {ng_w99} }
catch { debug set_watchpoint write_io 0x9a {} {ng_w9a} }
set tick_base 0

proc game_state {} {
    return "mode=[peek 0xdff2] stage=[peek 0xdfd0] act=[peek 0xdfd1]"
}

proc cram_hex {} {
    set s ""
    for {set i 0} {$i < 32} {incr i} { append s [format "%02x" [peek [expr {0xf020 + $i}]]] }
    return $s
}

proc cram_sum {} {
    set s 0
    for {set i 0} {$i < 32} {incr i} { set s [expr {($s * 31 + [peek [expr {0xf020 + $i}]]) & 0xffff}] }
    return [format "%04x" $s]
}

proc finish {} {
    global out total ticks flips scenario t800 fl800 fr r2n r2out paln palout
    if {$fr ne ""} { close $fr }
    set pal 0
    catch { set pal [expr {([vdpreg 9] & 2) != 0}] }
    set hz [expr {$pal ? 50.0 : 60.0}]
    puts $out "scenario=$scenario video=[expr {$pal ? "PAL" : "NTSC"}] frames_totales=$total"
    set n [expr {$total - 800}]
    set sec [expr {$n / $hz}]
    set dt [expr {$ticks - $t800}]
    set df [expr {$flips - $fl800}]
    puts $out "stable (images 800 a $total) : ticks_jeu=$dt presentations=$df"
    puts $out [format "images_jeu_par_s=%.2f images_ecran_par_s=%.2f" [expr {$dt / $sec}] [expr {$df / $sec}]]
    puts $out "etat_final: [game_state]"
    puts $out "bascules_R2=$r2n dont_hors_VR=$r2out ecritures_palette=$paln dont_hors_VR=$palout (images 800 a la fin)"
    close $out
    exit
}

proc step {} {
    global f out total scenario prefix ticks flips prev_t prev_e prev_state nshots t800 fl800 sweep0 sweeplen tick_base fr r2n r2out paln palout
    incr f
    set t [peek 0xdff9]
    set e [peek 0xf00d]
    if {$prev_t >= 0} {
        incr ticks [expr {($t - $prev_t) & 255}]
        if {$e != $prev_e} { incr flips }
    }
    set prev_t $t
    set prev_e $e
    if {$f == 800} { set t800 $ticks ; set fl800 $flips ; set r2n 0 ; set r2out 0 ; set paln 0 ; set palout 0 }
    if {$scenario eq "walk" && $f >= 800 && $f < 1500} {
        screenshot -raw ${prefix}_f$f.png
        puts $fr "$f [vdpreg 2] $e $t"
    }
    if {$scenario eq "walk"} {
        if {$f == 500} { keymatrixdown 8 0x80 }
        if {$f == 1500} { keymatrixup 8 0x80 }
        if {$f >= 1000 && ($f % 90) == 0} { keymatrixdown 8 0x01 }
        if {$f >= 1000 && ($f % 90) == 25} { keymatrixup 8 0x01 }
    } else {
        if {$f < $sweep0} {
            if {$f > 300 && ($f % 100) == 0} { keymatrixdown 8 0x01 }
            if {$f > 300 && ($f % 100) == 6} { keymatrixup 8 0x01 }
            if {$f == 1500} { keymatrixdown 8 0x80 }
            if {$f > 1500 && ($f % 90) == 45} { keymatrixdown 4 0x08 }
            if {$f > 1500 && ($f % 90) == 50} { keymatrixup 4 0x08 }
        } else {
            set k [expr {($f - $sweep0) / $sweeplen}]
            set r [expr {($f - $sweep0) % $sweeplen}]
            set st [expr {$k / 4}]
            set ac [expr {$k % 4}]
            if {$r == 0} {
                poke 0xdfd0 $st
                poke 0xdfd1 $ac
                poke 0xdff4 7
                keymatrixup 8 0x80
                set tick_base $ticks
            }
            if {$r == $sweeplen - 10} { screenshot ${prefix}_s${st}a${ac}.png }
            if {$r == $sweeplen - 1} {
                puts $out "balayage stage=$st acte=$ac ticks=[expr {$ticks - $tick_base}] [game_state] palette=[cram_sum] cram=[cram_hex]"
                flush $out
            }
        }
    }
    set s [game_state]
    if {$s ne $prev_state && $f < $sweep0} {
        puts $out "frame=$f $s ticks=$ticks presentations=$flips"
        set prev_state $s
        if {$nshots < 20} { screenshot ${prefix}_etat$f.png ; incr nshots }
    }
    if {($f % 400) == 0 && $f < $sweep0} { screenshot ${prefix}_$f.png }
    if {($f % 200) == 0 && $f <= $sweep0} { puts $out "frame=$f ticks=$ticks presentations=$flips compteur=$t epage=$e [game_state]" ; flush $out }
    if {$f >= $total} { finish ; return }
    after frame step
}
after frame step
