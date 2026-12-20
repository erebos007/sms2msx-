# Sonde de marge CPU pour la ROM v14 sans rendu moteur (apply_v14_norender.py). Sans moteur, chaque passage de wfc_step est un tour de la boucle d'attente d'image.
# L'adresse de wfc_step est lue dans ci-logs/build-v14.log (ligne « v14 symboles : »). Compte, sur les images 800 a 1100, les passages de wfc_step (tours d'attente)
# et les ticks de simulation ($DFF9, +1 par SAT_Upload).
# Utilisation : second -script apres stage_menu_test.tcl ; ecrit PROBE_OUT.idle.
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set idl_f 0
set idl_cnt 0
set idl_prev -1
set idl_tprev -1
set idl_spins 0
set idl_ticks 0
set idl_n 0
set idl_zero 0
set idl_max 0
set idl_min 1000000
set idl_hist [dict create]
set idl_sym absent
set idl_out [open "$::env(PROBE_OUT).idle" w]
proc idl_hit {} { global idl_cnt ; incr idl_cnt }
catch {
    set lf [open "ci-logs/build-v14.log" r]
    set lt [read $lf]
    close $lf
    if {[regexp {wfc_step=([0-9A-Fa-f]{4})} $lt -> hx]} {
        scan $hx %x ad
        set idl_sym $hx
        debug set_bp $ad {} {idl_hit}
    }
}
proc idl_body {} {
    global idl_f idl_cnt idl_prev idl_tprev idl_spins idl_ticks idl_n idl_zero idl_max idl_min idl_hist idl_out idl_sym
    incr idl_f
    if {$idl_f >= 800 && $idl_f <= 1100} {
        set v $idl_cnt
        set t [peek 0xdff9]
        if {$idl_prev >= 0} {
            set d [expr {$v - $idl_prev}]
            set dt [expr {($t - $idl_tprev) & 0xff}]
            incr idl_n
            incr idl_spins $d
            incr idl_ticks $dt
            if {$d > $idl_max} { set idl_max $d }
            if {$d < $idl_min} { set idl_min $d }
            if {$d == 0} { incr idl_zero }
            dict incr idl_hist $dt
        }
        set idl_prev $v
        set idl_tprev $t
    }
    if {$idl_f >= 1100} {
        set hl {}
        dict for {k v} $idl_hist { lappend hl [list $k $v] }
        set hl [lsort -integer -index 0 $hl]
        set hs {}
        foreach p $hl { lappend hs [join $p :] }
        set n [expr {$idl_n > 0 ? $idl_n : 1}]
        puts $idl_out [format "marge_cpu_sans_rendu (images 800 a 1100, wfc_step=%s) : images=%d ticks=%d (%.2f par image) tours_d_attente=%d (%.1f par image, min=%d max=%d, images_sans_tour=%d) ; ticks_par_image (n:images) : %s" $idl_sym $idl_n $idl_ticks [expr {double($idl_ticks) / $n}] $idl_spins [expr {double($idl_spins) / $n}] $idl_min $idl_max $idl_zero [join $hs { }]]
        close $idl_out
        return 1
    }
    return 0
}
proc idl_step {} {
    global idl_out
    if {[catch { idl_body } r]} {
        catch { puts $idl_out "ERREUR Tcl : $r" ; close $idl_out }
        return
    }
    if {$r == 0} { after frame idl_step }
}
after frame idl_step
