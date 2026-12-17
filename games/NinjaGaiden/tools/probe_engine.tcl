# Sonde du moteur (second script openMSX, charge apres openmsx_replay.tcl) : a chaque image video a partir de la 800,
# lit l'etat du moteur ESTATE ($F00E) et note l'intervalle en images video entre deux changements de page (EPAGE, $F00D).
# Sortie : $PROBE_OUT.engine, reecrite toutes les 100 images (le script de rejeu quitte openMSX a la fin).
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set pe_f 0
set pe_prev -1
set pe_last 800
set pe_hist [dict create]
set pe_gaps {}
proc pe_report {} {
    global pe_f pe_hist pe_gaps
    set o [open "$::env(PROBE_OUT).engine" w]
    set hs {}
    dict for {k v} $pe_hist { lappend hs "etat$k=$v" }
    puts $o "sonde moteur : images 800 a $pe_f"
    puts $o "images_par_etat_moteur (ESTATE) : [lsort $hs]"
    if {[llength $pe_gaps] > 1} {
        set sorted [lsort -integer $pe_gaps]
        set sum 0
        foreach g $pe_gaps { incr sum $g }
        set n [llength $sorted]
        puts $o [format "intervalle_entre_presentations (images video) : n=%d min=%d median=%d moyenne=%.1f max=%d" $n [lindex $sorted 0] [lindex $sorted [expr {$n / 2}]] [expr {double($sum) / $n}] [lindex $sorted end]]
        puts $o "intervalles : [lrange $pe_gaps 0 59]"
    }
    close $o
}
proc pe_step {} {
    global pe_f pe_prev pe_last pe_hist pe_gaps
    incr pe_f
    set e [peek 0xf00d]
    if {$pe_f >= 800} {
        dict incr pe_hist [peek 0xf00e]
        if {$pe_prev >= 0 && $e != $pe_prev} {
            lappend pe_gaps [expr {$pe_f - $pe_last}]
            set pe_last $pe_f
        }
    }
    set pe_prev $e
    if {$pe_f >= 900 && ($pe_f % 100) == 0} { pe_report }
    after frame pe_step
}
after frame pe_step
