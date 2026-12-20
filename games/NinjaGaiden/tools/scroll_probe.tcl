# Sonde de vitesse de defilement : 240 images apres l'appui sur Espace du menu (variable globale fire_f de stage_menu_test.tcl), maintient la fleche droite
# (matrice clavier 8, bit 7) puis releve pendant 400 images le registre de defilement SMS ram_C6C0 ($C6C0, R8 = -valeur) et le compteur de ticks $DFF9.
# Le deplacement par tick ne depend pas de la cadence d'images : il vient de la logique SMS. Utilisation : second -script apres stage_menu_test.tcl ; ecrit PROBE_OUT.scroll.
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set sc_t0 -1
set sc_prev -1
set sc_tprev -1
set sc_ticks 0
set sc_px 0
set sc_signed 0
set sc_frames 0
set sc_moving 0
set sc_max 0
set sc_hist [dict create]
set sc_multi_n 0
set sc_multi_px 0
set sc_notick 0
set sc_out [open "$::env(PROBE_OUT).scroll" w]
proc sc_report {tag} {
    global sc_frames sc_ticks sc_px sc_signed sc_moving sc_max sc_hist sc_multi_n sc_multi_px sc_notick sc_out
    set hl {}
    dict for {k v} $sc_hist { lappend hl [list $k $v] }
    set hl [lsort -integer -index 0 $hl]
    set hs {}
    foreach p $hl { lappend hs [join $p :] }
    set pt 0.0
    if {$sc_ticks > 0} { set pt [expr {double($sc_px) / $sc_ticks}] }
    puts $sc_out [format "defilement_sms (%s) : images=%d ticks=%d defilement_total=%d px (signe %d) moyenne=%.2f px/tick images_en_mouvement=%d max_par_tick=%d ; ticks_isoles (delta_px:ticks) : %s ; ticks_groupes (images avec 2 ticks ou plus) : n=%d px=%d ; defilement_sans_tick=%d" $tag $sc_frames $sc_ticks $sc_px $sc_signed $pt $sc_moving $sc_max [join $hs { }] $sc_multi_n $sc_multi_px $sc_notick]
    flush $sc_out
}
proc sc_body {} {
    global sc_t0 sc_prev sc_tprev sc_ticks sc_px sc_signed sc_frames sc_moving sc_max sc_hist sc_multi_n sc_multi_px sc_notick sc_out
    set fr $::f
    if {$sc_t0 < 0} {
        if {$::fire_f > 0 && $fr - $::fire_f >= 240} {
            set sc_t0 $fr
            keymatrixdown 8 0x80
            puts $sc_out "fleche_droite_appuyee_image=$fr mode=[peek 0xdff2] stage=[peek 0xdfd0] acte=[peek 0xdfd1] C6C0=[peek 0xc6c0]"
            flush $sc_out
        }
        return 0
    }
    if {$fr - $sc_t0 < 60} { return 0 }
    set s [peek 0xc6c0]
    set tk [peek 0xdff9]
    if {$sc_prev >= 0} {
        set d [expr {($s - $sc_prev) & 255}]
        if {$d > 127} { set d [expr {$d - 256}] }
        set dt [expr {($tk - $sc_tprev) & 255}]
        incr sc_frames
        incr sc_ticks $dt
        incr sc_px [expr {abs($d)}]
        incr sc_signed $d
        if {$d != 0} { incr sc_moving }
        if {$dt == 1} {
            dict incr sc_hist $d
            if {abs($d) > $sc_max} { set sc_max [expr {abs($d)}] }
        } elseif {$dt >= 2} {
            incr sc_multi_n
            incr sc_multi_px [expr {abs($d)}]
        } elseif {$d != 0} {
            incr sc_notick
        }
        if {($sc_frames % 100) == 0 && $sc_frames < 400} { sc_report partiel }
    }
    set sc_prev $s
    set sc_tprev $tk
    if {$sc_frames >= 400} {
        sc_report final
        keymatrixup 8 0x80
        close $sc_out
        return 1
    }
    return 0
}
proc sc_step {} {
    global sc_out
    if {[catch { sc_body } r]} {
        catch { puts $sc_out "ERREUR Tcl : $r" ; close $sc_out }
        return
    }
    if {$r == 0} { after frame sc_step }
}
after frame sc_step
