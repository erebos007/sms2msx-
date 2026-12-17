# Sonde du moteur : etats, intervalles de presentation, duree des ticks, repartition du PC par zone (sortie : PROBE_OUT.engine)
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set pe_f 0
set pe_prev -1
set pe_last 800
set pe_hist [dict create]
set pe_gaps {}
set pe_eng 0
set pe_pc [dict create]
set pe_tprev -1
set pe_tlast 800
set pe_tgap [dict create]
set pe_blank {}
set pe_pcb [dict create]
set pe_rst [dict create]
set pe_rsti [dict create]
set pe_rstn 0
set pe_rsta 0
catch { debug set_bp 0xea34 {} {set ::pe_eng 1} }
catch { debug set_bp 0xea37 {} {set ::pe_eng 0} }
proc pe_on_rst {} {
    global pe_f pe_rst pe_rsti pe_rstn pe_rsta
    if {$pe_f < 800} { return }
    incr pe_rsta
    if {([vdpreg 1] & 0x40) != 0} { return }
    set sp [reg SP]
    set ra [expr {[peek $sp] | ([peek [expr {$sp + 1}]] << 8)}]
    incr pe_rstn
    set a [format {%X} [expr {($ra >> 4) << 4}]]
    if {$ra >= 0x8000 && $ra < 0xc000} { set a "b[peek 0xe114]_$a" }
    dict incr pe_rst $a
    dict incr pe_rsti [peek $ra]
}
if {[info exists ::env(NG_SCENARIO)] && $::env(NG_SCENARIO) eq "walk"} {
    catch { debug set_bp 0xe200 {} {pe_on_rst} }
}
proc pe_report {} {
    global pe_f pe_hist pe_gaps pe_pc pe_tgap pe_blank pe_pcb pe_rst pe_rsti pe_rstn pe_rsta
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
    set tg {}
    dict for {k v} $pe_tgap { lappend tg [list $k $v] }
    set tg [lsort -integer -index 0 $tg]
    set s {}
    foreach p $tg { lappend s [join $p :] }
    puts $o "duree_des_ticks (images video entre deux ticks : nombre) : [join $s { }]"
    set tot 0
    dict for {k v} $pe_pc { incr tot $v }
    if {$tot > 0} {
        set pl {}
        dict for {k v} $pe_pc { lappend pl [list $k $v] }
        set pl [lsort -integer -decreasing -index 1 $pl]
        set s {}
        foreach p $pl { lappend s [join $p :] }
        puts $o "cpu_par_zone (echantillons : nombre, total=$tot) : [join $s { }]"
    }
    set tb 0
    dict for {k v} $pe_pcb { incr tb $v }
    if {$tb > 0} {
        set pl {}
        dict for {k v} $pe_pcb { lappend pl [list $k $v] }
        set pl [lsort -integer -decreasing -index 1 $pl]
        set s {}
        foreach p [lrange $pl 0 24] { lappend s [join $p :] }
        puts $o "cpu_ecran_eteint (echantillons : nombre, total=$tb, tranches de 16 octets pour l'etage 2) : [join $s { }]"
    }
    if {$pe_rstn > 0} {
        set pl {}
        dict for {k v} $pe_rst { lappend pl [list $k $v] }
        set pl [lsort -integer -decreasing -index 1 $pl]
        set s {}
        foreach p [lrange $pl 0 24] { lappend s [join $p :] }
        puts $o "appelants_rst0_ecran_eteint (total=$pe_rstn, tous ecrans=$pe_rsta ; adresse de la tranche de 16 octets, bN_ = banque en slot 2) : [join $s { }]"
        set pl {}
        dict for {k v} $pe_rsti { lappend pl [list $k $v] }
        set pl [lsort -integer -decreasing -index 1 $pl]
        set s {}
        foreach p [lrange $pl 0 14] { lappend s [join $p :] }
        puts $o "gestionnaires_rst0_ecran_eteint (octet d'index : nombre) : [join $s { }]"
    }
    puts $o "images_ecran_eteint (R1 bit 6 a 0) : n=[llength $pe_blank] premieres=[lrange $pe_blank 0 39]"
    close $o
}
proc pe_sample {} {
    global pe_f pe_eng pe_pc pe_pcb
    if {$pe_f >= 800} {
        set pc [reg PC]
        if {$pe_eng} {
            if {$pc >= 0xa03a && $pc <= 0xa04a} {
                set k moteur_attente_vdp
            } elseif {$pc >= 0xa051 && $pc <= 0xa064} {
                set k moteur_lecture_statut
            } elseif {$pc >= 0xe9dd && $pc <= 0xe9f2} {
                set k moteur_vdp_busy
            } elseif {$pc >= 0xe9f3 && $pc <= 0xea03} {
                set k moteur_vdp_cmd
            } else {
                set k moteur_autre
            }
        } elseif {$pc >= 0xe000} {
            set k "etage2_[format {%X} [expr {$pc >> 8}]]"
        } elseif {$pc >= 0xc000} {
            set k ram_c000_dfff
        } elseif {$pc >= 0x8000} {
            set k jeu_8000_bfff
        } else {
            set k jeu_0000_7fff
        }
        dict incr pe_pc $k
        if {([vdpreg 1] & 0x40) == 0} {
            if {$pc >= 0xe000 && !$pe_eng} {
                set kb "etage2_[format {%X} [expr {$pc >> 4}]]x"
            } else {
                set kb $k
            }
            dict incr pe_pcb $kb
        }
    }
    after time 0.00137 pe_sample
}
proc pe_step {} {
    global pe_f pe_prev pe_last pe_hist pe_gaps pe_tprev pe_tlast pe_tgap pe_blank
    incr pe_f
    set e [peek 0xf00d]
    set t [peek 0xdff9]
    if {$pe_f >= 800} {
        dict incr pe_hist [peek 0xf00e]
        if {([vdpreg 1] & 0x40) == 0} { lappend pe_blank $pe_f }
        if {$pe_prev >= 0 && $e != $pe_prev} {
            lappend pe_gaps [expr {$pe_f - $pe_last}]
            set pe_last $pe_f
        }
        if {$pe_tprev >= 0 && $t != $pe_tprev} {
            dict incr pe_tgap [expr {$pe_f - $pe_tlast}]
            set pe_tlast $pe_f
        }
    }
    set pe_prev $e
    set pe_tprev $t
    if {$pe_f >= 900 && ($pe_f % 100) == 0} { pe_report }
    after frame pe_step
}
after frame pe_step
after time 0.00137 pe_sample
