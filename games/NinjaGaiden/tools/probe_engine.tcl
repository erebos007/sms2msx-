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
set pe_rt [dict create]
set pe_r18 [dict create]
set pe_r18chg 0
set pe_r18prev -1
set pe_tk [dict create tot 0 inl 0 eng 0 sh 0 game 0 conv 0]
set pe_cn [dict create]
set pe_cs [dict create]
set pe_ch [dict create]
set pe_ov [dict create]
set pe_cmd [dict create]
set pe_cmdred [dict create]
set pe_cmddup [dict create]
set pe_cmdseen [dict create]
set pe_cellall [dict create]
set pe_cellno [dict create]
set pe_srcall1 [dict create]
set pe_srcno1 [dict create]
set pe_srcall5 [dict create]
set pe_srcno5 [dict create]
set pe_cellhist [dict create]
set pe_ret [dict create]
set pe_coh [dict create]
set pe_rt_starts {0xE000 0xE013 0xE08F 0xE100 0xE114 0xE200 0xE20D 0xE2AE 0xE2ED 0xE350 0xE3A7 0xE3B5 0xE3E7 0xE400 0xE416 0xE42A 0xE555 0xE56A 0xE5DC 0xE65E 0xE673 0xE680 0xE6AD 0xE6E9 0xE747 0xE766 0xE775 0xE797 0xE7B9 0xE7E6 0xE82F 0xE848 0xE908 0xE944 0xE9A8 0xE9DD 0xE9F3 0xEA04 0xEA0C 0xEA2F 0xEA48 0xEAC5 0xEB87 0xEBC9}
set pe_rt_names {e2_debut sh_try msx_vclear msx_bank_a boot shim_rst0 shim_init lut_build tables used_upd pn_d msx_names20 thunk_nt do_outc do_inc handlers h_irq read_pad vctrl vprefetch vread vram_load vdata vram_store mark_cell vset_w conv_row mark_tdirty calc_off emit_row cr_byte msx_outi32 pal_convert pal_changed pl_dist vdp_busy vdp_cmd msx_wfc wait_loop tramp_ea2f ptb palremap sat_upload engine_glue}
catch { debug set_bp 0xea34 {} {set ::pe_eng 1} }
catch { debug set_bp 0xea37 {} {set ::pe_eng 0} }
catch { debug set_bp 0x034a {} {if {$::pe_f >= 800} {dict incr ::pe_tk conv}} }
catch { debug set_bp 0xe9f3 {} {if {$::pe_f >= 800} {pe_on_cmd}} }
proc pe_coherence {f} {
    global pe_coh
    if {[catch {
        binary scan [debug read_block memory 0xf100 1792] cu* names
        binary scan [debug read_block memory 0xf900 112] cu* dirty
        set n 0
        set nd 0
        set ex {}
        for {set i 0} {$i < 896} {incr i} {
            set lo [lindex $names [expr {$i * 2}]]
            set hi [lindex $names [expr {$i * 2 + 1}]]
            set tile [expr {$lo | (($hi & 1) << 8)}]
            set base [expr {($hi & 8) ? 0x380 : 0x300}]
            set sx [expr {($tile & 31) * 8}]
            set sy [expr {$base + ($tile >> 5) * 8}]
            set dx [expr {($i & 31) * 8}]
            set dy [expr {0x200 + ($i >> 5) * 8}]
            set same 1
            for {set r 0} {$r < 8} {incr r} {
                set s [debug read_block VRAM [expr {(($sy + $r) * 128) + ($sx >> 1)}] 4]
                set d [debug read_block VRAM [expr {(($dy + $r) * 128) + ($dx >> 1)}] 4]
                if {$s ne $d} { set same 0; break }
            }
            if {!$same} {
                if {(([lindex $dirty [expr {$i >> 3}]] >> ($i & 7)) & 1) != 0} {
                    incr nd
                } else {
                    incr n
                    if {[llength $ex] < 12} { lappend ex "[expr {$i & 31}],[expr {$i >> 5}]" }
                }
            }
        }
        dict set pe_coh $f "obsoletes_non_marquees=$n marquees_sales=$nd exemples=[join $ex /]"
    } err]} {
        dict set pe_coh $f "erreur=$err"
    }
}
proc pe_on_cmd {} {
    global pe_cmd pe_cmdred pe_cmddup pe_cmdseen pe_cellall pe_cellno pe_srcall1 pe_srcno1 pe_srcall5 pe_srcno5 pe_cellhist pe_ret
    if {[catch {
        binary scan [debug read_block memory 0xf090 15] cu15 v
        lassign $v sxl sxh syl syh dxl dxh dyl dyh nxl nxh nyl nyh clr arg cmd
        set st [peek 0xf00e]
        dict incr pe_cmd [format "etat%d/%02X" $st $cmd]
        set sx [expr {$sxl | (($sxh & 1) << 8)}]
        set sy [expr {$syl | (($syh & 3) << 8)}]
        set dx [expr {$dxl | (($dxh & 1) << 8)}]
        set dy [expr {$dyl | (($dyh & 3) << 8)}]
        set nx [expr {$nxl | (($nxh & 1) << 8)}]
        set ny [expr {$nyl | (($nyh & 3) << 8)}]
        set key "$dx,$dy,$nx,$ny"
        if {[dict exists $pe_cmdseen $key]} {
            dict incr pe_cmddup "etat$st"
        } else {
            dict set pe_cmdseen $key 1
        }
        set same -1
        if {$cmd == 0xD0 && $arg == 0 && $nx > 0 && $ny > 0} {
            set len [expr {($nx + 1) / 2}]
            set same 1
            for {set r 0} {$r < $ny} {incr r} {
                set s [debug read_block VRAM [expr {((($sy + $r) & 1023) * 128) + ($sx >> 1)}] $len]
                set d [debug read_block VRAM [expr {((($dy + $r) & 1023) * 128) + ($dx >> 1)}] $len]
                if {$s ne $d} { set same 0; break }
            }
            if {$same} { dict incr pe_cmdred "etat$st" }
        }
        set sk "$sx,$sy"
        if {$st == 1 && $cmd == 0xD0} {
            set ck "[expr {$dx >> 3}],[expr {($dy & 255) >> 3}]"
            dict incr pe_cellall $ck
            dict incr pe_srcall1 $sk
            if {$same == 1} { dict incr pe_cellno $ck; dict incr pe_srcno1 $sk }
            if {[dict exists $pe_cellhist $ck]} {
                lassign [dict get $pe_cellhist $ck] p1 p2
                if {$sk eq $p1} {
                    dict incr pe_ret meme_que_la_precedente
                } elseif {$sk eq $p2} {
                    dict incr pe_ret meme_que_l_avant_derniere
                } else {
                    dict incr pe_ret autre
                }
                dict set pe_cellhist $ck [list $sk $p1]
            } else {
                dict set pe_cellhist $ck [list $sk x]
                dict incr pe_ret premiere
            }
        }
        if {$st == 5 && $cmd == 0xD0} {
            dict incr pe_srcall5 $sk
            if {$same == 1} { dict incr pe_srcno5 $sk }
        }
    } err]} {
        dict incr pe_cmd "erreur"
    }
}
proc pe_top {all no n} {
    set l {}
    dict for {k v} $all { lappend l [list $k $v [expr {[dict exists $no $k] ? [dict get $no $k] : 0}]] }
    set l [lsort -integer -decreasing -index 1 $l]
    set s {}
    foreach p [lrange $l 0 [expr {$n - 1}]] { lappend s "[lindex $p 0]=[lindex $p 1]/[lindex $p 2]" }
    return [join $s { }]
}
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
    global pe_f pe_hist pe_gaps pe_pc pe_tgap pe_blank pe_pcb pe_rst pe_rsti pe_rstn pe_rsta pe_rt pe_r18 pe_r18chg pe_cn pe_cs pe_ch pe_ov pe_cmd pe_cmdred pe_cmddup pe_cellall pe_cellno pe_srcall1 pe_srcno1 pe_srcall5 pe_srcno5 pe_ret pe_coh
    set o [open "$::env(PROBE_OUT).engine" w]
    set hs {}
    dict for {k v} $pe_hist { lappend hs "etat$k=$v" }
    puts $o "sonde moteur : images 800 a $pe_f"
    puts $o "images_par_etat_moteur (ESTATE) : [lsort $hs]"
    set rl {}
    dict for {k v} $pe_r18 { lappend rl [list $k $v] }
    set rl [lsort -integer -index 0 $rl]
    set s {}
    foreach p $rl { lappend s [join $p :] }
    puts $o "valeurs_R18 (valeur : images ; changements=$pe_r18chg) : [join $s { }]"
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
    foreach c {1 2-3 4+} {
        set n [expr {[dict exists $pe_cn $c] ? [dict get $pe_cn $c] : 0}]
        if {$n > 0} {
            set s {}
            foreach k {tot inl eng sh game conv} {
                set v [expr {[dict exists $pe_cs "$c,$k"] ? [dict get $pe_cs "$c,$k"] : 0}]
                lappend s [format "%s=%.1f" $k [expr {double($v) / $n}]]
            }
            puts $o "ticks_par_classe (images video par tick : $c ; ticks=$n ; echantillons moyens par tick : [join $s { }] ; inl = moteur appele en ligne par L_EBCA, eng = moteur total, sh = sh_try, game = jeu, conv = entrees dans sh_try2 par tick)"
        }
    }
    set ch {}
    dict for {k v} $pe_ch { lappend ch "$k=$v" }
    puts $o "conversions_par_tick (classe/nombre_de_conversions=ticks) : [lsort -dictionary $ch]"
    if {[dict size $pe_coh] > 0} {
        set pl {}
        dict for {k v} $pe_coh { lappend pl "image$k : $v" }
        puts $o "terrain_coherence (cellules dont la page du terrain differe du cache de tuiles ; obsoletes_non_marquees = absentes de la table des cellules sales) : [join $pl { ; }]"
    }
    if {[dict size $pe_ov] > 0} {
        set pl {}
        dict for {k v} $pe_ov { lappend pl [list $k $v] }
        set pl [lsort -integer -decreasing -index 1 $pl]
        set s {}
        foreach p [lrange $pl 0 39] { lappend s [join $p :] }
        puts $o "moteur_vdp_recouvrement (CE1 = commande VDP en cours, CE0 = VDP libre ; zone : echantillons) : [join $s { }]"
    }
    if {[dict size $pe_cmd] > 0} {
        set pl {}
        dict for {k v} $pe_cmd { lappend pl "$k=$v" }
        puts $o "commandes_par_etat_et_code (etat/code=nombre ; etat = ESTATE a l'emission, D0 = HMMM, 98 = LMMM) : [lsort -dictionary $pl]"
        set pl {}
        dict for {k v} $pe_cmdred { lappend pl "$k=$v" }
        puts $o "hmmm_deja_identiques (HMMM dont la destination valait deja la source avant la commande) : [lsort -dictionary $pl]"
        set pl {}
        dict for {k v} $pe_cmddup { lappend pl "$k=$v" }
        puts $o "destinations_repetees_dans_une_presentation (memes x,y,largeur,hauteur deja ecrits depuis la presentation precedente) : [lsort -dictionary $pl]"
        puts $o "presentations_dans_la_fenetre : [llength $pe_gaps]"
    }
    if {[dict size $pe_cellall] > 0} {
        set ta 0
        set tn 0
        set toujours 0
        dict for {k v} $pe_cellall {
            incr ta $v
            set nn [expr {[dict exists $pe_cellno $k] ? [dict get $pe_cellno $k] : 0}]
            incr tn $nn
            if {$nn == $v} { incr toujours }
        }
        puts $o "etat1_cellules (destination de l'etat 1) : distinctes=[dict size $pe_cellall] copies=$ta sans_effet=$tn cellules_dont_toutes_les_copies_sont_sans_effet=$toujours"
        puts $o "etat1_cellules_top (colonne,ligne=copies/sans_effet ; 30 plus copiees) : [pe_top $pe_cellall $pe_cellno 30]"
        puts $o "etat1_sources_top (sx,sy=copies/sans_effet ; 25 plus copiees) : [pe_top $pe_srcall1 $pe_srcno1 25]"
        set pl {}
        dict for {k v} $pe_ret { lappend pl "$k=$v" }
        puts $o "etat1_retours_par_cellule (source de la copie comparee aux deux copies precedentes de la meme cellule) : [lsort -dictionary $pl]"
    }
    if {[dict size $pe_srcall5] > 0} {
        puts $o "etat5_sources_top (sx,sy=copies/sans_effet ; 25 plus copiees) : [pe_top $pe_srcall5 $pe_srcno5 25]"
    }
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
    set tr 0
    dict for {k v} $pe_rt { incr tr $v }
    if {$tr > 0} {
        set pl {}
        dict for {k v} $pe_rt { lappend pl [list $k $v] }
        set pl [lsort -integer -decreasing -index 1 $pl]
        set s {}
        foreach p [lrange $pl 0 29] { lappend s [join $p :] }
        puts $o "cpu_etage2_par_routine (echantillons : nombre, total=$tr) : [join $s { }]"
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
    global pe_f pe_eng pe_pc pe_pcb pe_rt pe_tk pe_ov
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
            } elseif {$pc >= 0xe2bf && $pc <= 0xe2f0} {
                set k moteur_l2c
            } elseif {$pc >= 0xe396 && $pc <= 0xe3b4} {
                set k moteur_palcmp
            } elseif {$pc >= 0xe908 && $pc <= 0xe943} {
                set k moteur_pal_convert
            } elseif {$pc >= 0xe944 && $pc <= 0xe9dc} {
                set k moteur_pal_nearest
            } elseif {$pc >= 0xea48 && $pc <= 0xeac4} {
                set k moteur_ptb
            } elseif {$pc >= 0xeac5 && $pc <= 0xeb86} {
                set k moteur_remap
            } elseif {$pc >= 0xa940 && $pc < 0xa9a0} {
                set k moteur_ajust_r18
            } elseif {$pc >= 0xa000 && $pc < 0xc000} {
                set k "moteur_[format {%X} [expr {$pc >> 8}]]"
            } else {
                set k moteur_autre
            }
            if {[catch {debug read "VDP status regs" 2} s2]} { set s2 0 }
            dict incr pe_ov "CE[expr {$s2 & 1}]/$k"
        } elseif {$pc >= 0xe000} {
            set k "etage2_[format {%X} [expr {$pc >> 8}]]"
        } elseif {$pc >= 0xc000} {
            set k ram_c000_dfff
        } elseif {$pc >= 0x8000} {
            set k jeu_8000_bfff
        } elseif {$pc >= 0x34a && $pc < 0x56a} {
            set k v9_sh_try
        } elseif {$pc >= 0x38c1 && $pc < 0x3915} {
            set k v9_nm20
        } else {
            set k jeu_0000_7fff
        }
        dict incr pe_pc $k
        dict incr pe_tk tot
        if {[peek 0xed00] == 1} { dict incr pe_tk inl }
        if {$pe_eng} { dict incr pe_tk eng }
        if {$k eq "v9_sh_try"} { dict incr pe_tk sh }
        if {[string match jeu_* $k]} { dict incr pe_tk game }
        if {$pc >= 0xe000 && !$pe_eng} {
            global pe_rt_starts pe_rt_names
            dict incr pe_rt [lindex $pe_rt_names [lsearch -integer -bisect $pe_rt_starts $pc]]
        }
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
    global pe_f pe_prev pe_last pe_hist pe_gaps pe_tprev pe_tlast pe_tgap pe_blank pe_r18 pe_r18chg pe_r18prev pe_tk pe_cn pe_cs pe_ch pe_cmdseen
    incr pe_f
    set e [peek 0xf00d]
    set t [peek 0xdff9]
    if {$pe_f >= 800} {
        dict incr pe_hist [peek 0xf00e]
        set r18 [vdpreg 18]
        dict incr pe_r18 $r18
        if {$pe_r18prev >= 0 && $r18 != $pe_r18prev} { incr pe_r18chg }
        set pe_r18prev $r18
        if {([vdpreg 1] & 0x40) == 0} { lappend pe_blank $pe_f }
        if {$pe_prev >= 0 && $e != $pe_prev} {
            lappend pe_gaps [expr {$pe_f - $pe_last}]
            set pe_last $pe_f
            set pe_cmdseen [dict create]
        }
        if {$pe_tprev >= 0 && $t != $pe_tprev} {
            set g [expr {$pe_f - $pe_tlast}]
            dict incr pe_tgap $g
            set c [expr {$g == 1 ? "1" : ($g <= 3 ? "2-3" : "4+")}]
            dict incr pe_cn $c
            dict for {k v} $pe_tk { dict incr pe_cs "$c,$k" $v }
            dict incr pe_ch "$c/[dict get $pe_tk conv]"
            set pe_tk [dict create tot 0 inl 0 eng 0 sh 0 game 0 conv 0]
            set pe_tlast $pe_f
        }
    }
    set pe_prev $e
    set pe_tprev $t
    if {$pe_f == 1000 || $pe_f == 1100 || $pe_f == 1190} { pe_coherence $pe_f }
    if {$pe_f >= 900 && ($pe_f % 100) == 0} { pe_report }
    after frame pe_step
}
after frame pe_step
after time 0.00137 pe_sample
