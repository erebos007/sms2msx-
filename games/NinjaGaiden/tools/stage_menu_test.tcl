# Test du menu de stages sous openMSX : attend l'affichage du menu (marqueur $5A en $D003), navigue jusqu'a l'entree dont la valeur brute (stage*4 + acte)
# vaut NG_MENU_SEL (la liste a 27 entrees du menu est reproduite ci-dessous), appuie sur Espace, puis journalise $FF40/$FF41, $DFD0/$DFD1 et le mode de jeu ($DFF2)
# pendant ~900 images et conclut OK/ECHEC. Sorties : PROBE_OUT (texte), captures SHOT_PREFIX_*.png.
# La sonde du moteur (probe_engine.tcl) tourne en parallele : sans aucune entree apres le choix du stage, elle mesure a l'arret les etats du moteur,
# les intervalles entre presentations, la duree des ticks et la repartition du CPU (images 800 a ~1100). Son rapport est ajoute a PROBE_OUT en fin de test.
# Points d'arret (fenetre 800-1100) :
#  - vdp_cmd ($E9F3) : commandes VDP (code $F09E, largeur $F098, hauteur $F09A), duree estimee (couts optimaux de Grauw, VDP 21,477 MHz),
#    cellules redessinees dans le terrain (HMMM depuis le stock de tuiles vers la page 2) et restaurations vers les pages d'affichage ;
#  - sh_try ($034A) : conversions de 32 octets de motif (source (OB_SRC), emplacement (CR_OFF)), compte celles identiques a la derniere pour le meme emplacement
#    (en v14 cet appel a lieu au moment de la conversion differee, pas de l'envoi par le jeu) ;
#  - emit_row ($E7E6) : chemin lent, compare les 4 octets convertis a ceux deja presents en VRAM ;
#  - L_A3D2 du moteur (banque 51 en $A000, octets 3A 81 F0) : le cache de restauration de la page est invalide, donc recopie complete du terrain ; on note la raison
#    (drapeau d'invalidation, changement de SX, de SY, du bit 6 de R0, ou rectangle hors limites).
# A chaque limite d'image (fenetre 800-1100), on note si le moteur s'execute (pe_eng, pose par la sonde sur $EA34/$EA37) et si les interruptions sont coupees.
# Echantillonneur de latence d'IRQ (toutes les 1,37 ms de temps emule) : lit le drapeau F (bit 7) du registre d'etat S#0 sans l'acquitter ; la longueur des series
# d'echantillons a F=1 est la latence de l'IRQ (1 echantillon = 1,37 ms). La duree de chaque appel du moteur ($EA34 -> $EA37) est mesuree dans la meme unite.
# En fin de test : somme des octets des stocks de tuiles (page brute VRAM $18000 et page recoloree $1C000, 14 Kio chacune) hors emplacements animes (ceux vus par sh_try dans la fenetre),
# pour comparer deux ROM, et file d'attente v14 ($ED10 = nombre de tuiles en attente ; sans objet avant v14).
# Sonde de la file v14 : les adresses de tf1, tf_all, wfc_step, tile_sh et L_EBC9 sont lues dans ci-logs/build-v14.log (ligne « v14 symboles : »), absentes pour les autres ROM.
# Rafales : a chaque appel de tile_sh, DEFER ($ED12) vaut 1 si la tuile est enfilee, 0 si elle est convertie tout de suite ; comptes par image.
# Trace par image : passages de wfc_step, tuiles converties par tf1 (file non vide et L_EBC9 nul), vidages forces (tf_all avec file a 32), taille de la file au debut de l'image.
# Ticks : compteur $DFF9 lu a chaque image, entrees du gestionnaire d'IRQ (h_irq, $E555) comptees par image ; ligne ticks_vidages_v14 = images -3 a +4 autour de chaque vidage force.
# Toute erreur Tcl est journalisee et termine openMSX (sinon le processus reste vivant jusqu'au delai du workflow).
catch { set throttle off }
catch { set mute on }
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set entries {2 3 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 30 31}
set raw 2
if {[info exists ::env(NG_MENU_SEL)]} { set raw $::env(NG_MENU_SEL) }
set target [lsearch -exact $entries $raw]
if {$target < 0} { set target 0 }
set exp_stage [expr {$raw >> 2}]
set exp_act [expr {$raw & 3}]
set prefix /tmp/menu
if {[info exists ::env(SHOT_PREFIX)]} { set prefix $::env(SHOT_PREFIX) }
set out [open $::env(PROBE_OUT) w]
set f 0
set ready -1
set keys {}
set fire_f -1
set cur 0
if {$target >= 14} { lappend keys 0x80 ; set cur 14 }
for {set i 0} {$i < $target - $cur} {incr i} { lappend keys 0x40 }
puts $out "cible=valeur $raw (stage $exp_stage acte $exp_act) entree=$target touches=[llength $keys]"
flush $out
catch { source [file join [file dirname [info script]] probe_engine.tcl] } perr
if {$perr ne ""} { puts $out "sonde : $perr" ; flush $out }
set cmd_n 0
set cmd_hist [dict create]
set cmd_cyc 0.0
set cmd_pix 0
set cell_hist [dict create]
set cell_n 0
set rest_n 0
set rest_other 0
proc on_cmd {} {
    global f cmd_n cmd_hist cmd_cyc cmd_pix cell_hist cell_n rest_n rest_other
    if {$f < 800 || $f >= 1100} { return }
    set op [peek 0xf09e]
    set w [expr {[peek 0xf098] | ([peek 0xf099] << 8)}]
    set h [expr {[peek 0xf09a] | ([peek 0xf09b] << 8)}]
    set dx [expr {[peek 0xf094] | ([peek 0xf095] << 8)}]
    set dy [expr {[peek 0xf096] | ([peek 0xf097] << 8)}]
    set sy [expr {[peek 0xf092] | ([peek 0xf093] << 8)}]
    incr cmd_n
    dict incr cmd_hist [format {%02X:%dx%d} $op $w $h]
    if {$op == 0xd0} {
        set cmd_cyc [expr {$cmd_cyc + $h * (64 + ($w / 2) * 88)}]
        if {$dy >= 512 && $dy < 736 && $sy >= 768} {
            incr cell_n
            dict incr cell_hist "[expr {$dx / 8}],[expr {($dy - 512) / 8}]"
        } elseif {$dy < 512 || ($dy >= 512 && $dy < 1024 && $sy < 768)} {
            incr rest_n
        } else {
            incr rest_other
        }
    } elseif {$op == 0x98} {
        set cmd_cyc [expr {$cmd_cyc + $h * (64 + $w * 120)}]
    }
    incr cmd_pix [expr {$w * $h}]
}
catch { debug set_bp 0xe9f3 {} {on_cmd} }
set up_n 0
set up_same 0
set up_first 0
set up_last [dict create]
set up_slots [dict create]
proc on_up {} {
    global f up_n up_same up_first up_last up_slots
    if {$f < 800 || $f >= 1100} { return }
    set slot [expr {[peek 0xf0a0] | ([peek 0xf0a1] << 8)}]
    set src [expr {[peek 0xf0f0] | ([peek 0xf0f1] << 8)}]
    set s {}
    for {set i 0} {$i < 32} {incr i} { append s [format {%02x} [peek [expr {$src + $i}]]] }
    incr up_n
    dict incr up_slots $slot
    if {[dict exists $up_last $slot]} {
        if {[dict get $up_last $slot] eq $s} { incr up_same }
    } else {
        incr up_first
    }
    dict set up_last $slot $s
}
catch { debug set_bp 0x034a {} {on_up} }
set row_n 0
set row_same 0
proc on_row {} {
    global f row_n row_same
    if {$f < 800 || $f >= 1100} { return }
    set pd [reg D] ; set pe [reg E] ; set pb [reg B] ; set pc [reg C]
    set off [expr {[peek 0xf0a0] | ([peek 0xf0a1] << 8)}]
    set same 1
    for {set k 0} {$k < 4} {incr k} {
        set s0 [expr {7 - 2 * $k}]
        set s1 [expr {6 - 2 * $k}]
        set v [expr {((($pc >> $s0) & 1) << 7) | ((($pb >> $s0) & 1) << 6) | ((($pe >> $s0) & 1) << 5) | ((($pd >> $s0) & 1) << 4) | ((($pc >> $s1) & 1) << 3) | ((($pb >> $s1) & 1) << 2) | ((($pe >> $s1) & 1) << 1) | (($pd >> $s1) & 1)}]
        if {[vpeek [expr {0x18000 + $off + $k}]] != $v} { set same 0 }
    }
    incr row_n
    if {$same} { incr row_same }
}
catch { debug set_bp 0xe7e6 {} {on_row} }
set inv_hist [dict create]
set inv_n 0
proc on_inv {} {
    global f inv_hist inv_n
    if {$f < 800 || $f >= 1100} { return }
    if {[peek 0xa3d2] != 0x3a || [peek 0xa3d3] != 0x81 || [peek 0xa3d4] != 0xf0} { return }
    set ix [reg IX]
    set flag [peek $ix]
    set cnt [peek [expr {$ix + 1}]]
    set csx [peek [expr {$ix + 2}]]
    set csy [peek [expr {$ix + 3}]]
    set cr0 [peek [expr {$ix + 4}]]
    set sx [peek 0xf081]
    set sy [peek 0xf082]
    set r0 [expr {[peek 0xf083] & 0x40}]
    if {$flag != 0} {
        set why "drapeau_invalide(rects=$cnt)"
    } elseif {$sx != $csx} {
        set why "SX:$csx->$sx"
    } elseif {$sy != $csy} {
        set why "SY:$csy->$sy"
    } elseif {$r0 != $cr0} {
        set why "R0"
    } else {
        set why "rect_hors_limites(rects=$cnt)"
    }
    incr inv_n
    dict incr inv_hist $why
}
catch { debug set_bp 0xa3d2 {} {on_inv} }
set erun 0
set erun_hist [dict create]
set eng_frames 0
set iff_off 0
set eng_n 0
set samp 0
set lat_run 0
set lat_hist [dict create]
set lat_f 0
set lat_f_eng 0
set lat_err 0
set lat_total 0
set eng_t0 -1
set eng_dur [dict create]
set qmax 0
set qsum 0
proc lat_sample {} {
    global f samp lat_run lat_hist lat_f lat_f_eng lat_err lat_total
    incr samp
    if {$f >= 800 && $f < 1100} {
        incr lat_total
        if {[catch { debug read "VDP status regs" 0 } st]} {
            incr lat_err
            set st 0
        }
        if {$st & 0x80} {
            incr lat_run
            incr lat_f
            if {$::pe_eng} { incr lat_f_eng }
        } elseif {$lat_run > 0} {
            dict incr lat_hist $lat_run
            set lat_run 0
        }
    }
    after time 0.00137 lat_sample
}
after time 0.00137 lat_sample
proc eng_enter {} {
    global f samp eng_t0
    if {$f >= 800 && $f < 1100} { set eng_t0 $samp }
}
proc eng_leave {} {
    global f samp eng_t0 eng_dur
    if {$f >= 800 && $f < 1100 && $eng_t0 >= 0} {
        dict incr eng_dur [expr {$samp - $eng_t0}]
        set eng_t0 -1
    }
}
catch { debug set_bp 0xea34 {} {eng_enter} }
catch { debug set_bp 0xea37 {} {eng_leave} }
set wf_n 0
set t1_n 0
set t1_vide 0
set t1_refus 0
set ta_n 0
set ta_pleine 0
set q_syms absentes
set q_ebc9 0
set ts_enq [dict create]
set ts_imm [dict create]
set tr_wf [dict create]
set tr_cv [dict create]
set tr_fl [dict create]
set tr_q [dict create]
set tk_v [dict create]
set irq_n [dict create]
proc ng_irq_hit {} {
    global f irq_n
    if {$f < 800 || $f >= 1100} { return }
    dict incr irq_n $f
}
catch { debug set_bp 0xe555 {} {ng_irq_hit} }
proc ng_wf_hit {} {
    global f wf_n tr_wf
    if {$f < 800 || $f >= 1100} { return }
    incr wf_n
    dict incr tr_wf $f
}
proc ng_t1_hit {} {
    global f t1_n t1_vide t1_refus q_ebc9 tr_cv
    if {$f < 800 || $f >= 1100} { return }
    incr t1_n
    if {[peek 0xed10] == 0} {
        incr t1_vide
    } elseif {[peek $q_ebc9] != 0} {
        incr t1_refus
    } else {
        dict incr tr_cv $f
    }
}
proc ng_ta_hit {} {
    global f ta_n ta_pleine tr_fl
    if {$f < 800 || $f >= 1100} { return }
    incr ta_n
    if {[peek 0xed10] >= 32} {
        incr ta_pleine
        dict incr tr_fl $f
    }
}
proc ng_ts_hit {} {
    global f ts_enq ts_imm
    if {$f < 800 || $f >= 1100} { return }
    if {[peek 0xed12] != 0} {
        dict incr ts_enq $f
    } else {
        dict incr ts_imm $f
    }
}
catch {
    set lf [open "ci-logs/build-v14.log" r]
    set lt [read $lf]
    close $lf
    if {[regexp {v14 symboles : ([^\n]*)} $lt -> lst]} {
        set q_syms $lst
        foreach tok $lst {
            if {[regexp {^([A-Za-z0-9_]+)=([0-9A-Fa-f]{4})$} $tok -> nm hx]} {
                scan $hx %x ad
                if {$nm eq "tf1"} { debug set_bp $ad {} {ng_t1_hit} }
                if {$nm eq "tf_all"} { debug set_bp $ad {} {ng_ta_hit} }
                if {$nm eq "wfc_step"} { debug set_bp $ad {} {ng_wf_hit} }
                if {$nm eq "tile_sh"} { debug set_bp $ad {} {ng_ts_hit} }
                if {$nm eq "L_EBC9"} { set q_ebc9 $ad }
            }
        }
    }
}
proc q_report {} {
    global wf_n t1_n t1_vide t1_refus ta_n ta_pleine q_syms
    return [format "sonde_file_v14 (images 800 a 1100) : symboles=%s ; wfc_step=%d tf1=%d (file_vide=%d refus_instantane_moteur=%d) tf_all=%d dont_file_pleine=%d" $q_syms $wf_n $t1_n $t1_vide $t1_refus $ta_n $ta_pleine]
}
proc ts_report {} {
    global ts_enq ts_imm
    set fl [lsort -integer [dict keys $ts_enq]]
    set tot 0
    set mx 0
    set hist [dict create]
    foreach fr $fl {
        set n [dict get $ts_enq $fr]
        incr tot $n
        if {$n > $mx} { set mx $n }
        dict incr hist $n
    }
    set hl {}
    dict for {k v} $hist { lappend hl [list $k $v] }
    set hl [lsort -integer -index 0 $hl]
    set hs {}
    foreach p $hl { lappend hs [join $p :] }
    set eps {}
    set s -1
    set last -1
    set sum 0
    foreach fr $fl {
        set n [dict get $ts_enq $fr]
        if {$s < 0} {
            set s $fr
            set last $fr
            set sum $n
        } elseif {$fr - $last <= 1} {
            set last $fr
            incr sum $n
        } else {
            lappend eps "${s}+[expr {$last - $s + 1}]:$sum"
            set s $fr
            set last $fr
            set sum $n
        }
    }
    if {$s >= 0} { lappend eps "${s}+[expr {$last - $s + 1}]:$sum" }
    set itot 0
    dict for {k v} $ts_imm { incr itot $v }
    return [format "rafales_tuiles_v14 (images 800 a 1100) : enfilees=%d sur %d images, max_par_image=%d ; histogramme (tuiles_par_image:images) : %s ; episodes (debut+duree_en_images:tuiles, %d en tout, 15 premiers) : %s ; envois_immediats=%d sur %d images" $tot [llength $fl] $mx [join $hs { }] [llength $eps] [join [lrange $eps 0 14] { }] $itot [dict size $ts_imm]]
}
proc ng_dget {d k} {
    if {[dict exists $d $k]} { return [dict get $d $k] }
    return 0
}
proc ng_hist_str {h} {
    set l {}
    dict for {k v} $h { lappend l [list $k $v] }
    set l [lsort -integer -index 0 $l]
    set s {}
    foreach p $l { lappend s [join $p :] }
    return [join $s { }]
}
proc tr_report {} {
    global ts_enq tr_wf tr_cv tr_fl tr_q
    set wh [dict create]
    set ch [dict create]
    set zeros 0
    set zrun 0
    set zmax 0
    for {set fr 800} {$fr < 1100} {incr fr} {
        set w [ng_dget $tr_wf $fr]
        dict incr wh $w
        dict incr ch [ng_dget $tr_cv $fr]
        if {$w == 0} {
            incr zeros
            incr zrun
            if {$zrun > $zmax} { set zmax $zrun }
        } else {
            set zrun 0
        }
    }
    set bl {}
    for {set b 800} {$b < 1100} {incr b 15} {
        set se 0
        set sw 0
        set sc 0
        set qm 0
        for {set fr $b} {$fr < $b + 15} {incr fr} {
            incr se [ng_dget $ts_enq $fr]
            incr sw [ng_dget $tr_wf $fr]
            incr sc [ng_dget $tr_cv $fr]
            set q [ng_dget $tr_q $fr]
            if {$q > $qm} { set qm $q }
        }
        lappend bl "${b}:$se/$sw/$sc/$qm"
    }
    set fl [lsort -integer [dict keys $tr_fl]]
    set pf {}
    foreach fr [lrange $fl 0 7] {
        set seg {}
        for {set g [expr {$fr - 6}]} {$g <= $fr} {incr g} {
            lappend seg "${g}:[ng_dget $ts_enq $g]/[ng_dget $tr_wf $g]/[ng_dget $tr_cv $g]/[ng_dget $tr_q $g]"
        }
        lappend pf [join $seg ,]
    }
    return [format "trace_file_v14 (images 800 a 1100) : wfc_step_par_image (n:images) : %s ; images_sans_wfc_step=%d dont_plus_longue_serie=%d ; conversions_par_image (n:images) : %s ; blocs_de_15_images (debut:enfilees/wfc_step/converties/file_max) : %s ; images_avec_vidage_force=%s ; avant_chaque_vidage (image:enfilees/wfc_step/converties/file_au_debut) : %s" [ng_hist_str $wh] $zeros $zmax [ng_hist_str $ch] [join $bl { }] [join $fl { }] [join $pf { | }]]
}
proc tk_report {} {
    global tk_v irq_n tr_fl tr_wf tr_q
    set noirq 0
    set irqt 0
    for {set fr 800} {$fr < 1100} {incr fr} {
        set n [ng_dget $irq_n $fr]
        incr irqt $n
        if {$n == 0} { incr noirq }
    }
    set pf {}
    foreach fr [lrange [lsort -integer [dict keys $tr_fl]] 0 6] {
        set seg {}
        for {set g [expr {$fr - 3}]} {$g <= $fr + 4} {incr g} {
            lappend seg "${g}:[ng_dget $tk_v $g]/[ng_dget $irq_n $g]/[ng_dget $tr_wf $g]/[ng_dget $tr_q $g]"
        }
        lappend pf "vidage@${fr} [join $seg ,]"
    }
    return [format "ticks_vidages_v14 (images 800 a 1100) : irq_servies=%d images_sans_irq=%d ; (image:tick/irq/wfc_step/file) : %s" $irqt $noirq [join $pf { | }]]
}
proc lat_report {} {
    global lat_hist lat_f lat_f_eng lat_err lat_total eng_dur
    set l {}
    dict for {k v} $lat_hist { lappend l [list $k $v] }
    set l [lsort -integer -index 0 $l]
    set s {}
    foreach p $l { lappend s [join $p :] }
    set d {}
    dict for {k v} $eng_dur { lappend d [list $k $v] }
    set d [lsort -integer -index 0 $d]
    set ds {}
    set dn 0
    set dsum 0
    foreach p $d { lappend ds [join $p :] ; incr dn [lindex $p 1] ; incr dsum [expr {[lindex $p 0] * [lindex $p 1]}] }
    set mean 0.0
    if {$dn > 0} { set mean [expr {1.37 * $dsum / $dn}] }
    return [format "latence_irq_vblank (echantillons de 1,37 ms, %d echantillons dans la fenetre, %d erreurs de lecture) : echantillons_F=1 : %d dont moteur_actif=%d ; series (longueur:nombre) : %s\nappels_du_moteur (duree en echantillons de 1,37 ms : nombre) : n=%d, duree moyenne=%.1f ms ; %s" $lat_total $lat_err $lat_f $lat_f_eng [join $s { }] $dn $mean [join $ds { }]]
}
proc stock_report {} {
    global up_slots qmax qsum eng_n
    set excl [dict create]
    dict for {off n} $up_slots {
        for {set k 0} {$k < 8} {incr k} {
            for {set b 0} {$b < 4} {incr b} { dict set excl [expr {$off + $k * 128 + $b}] 1 }
        }
    }
    set sum 0
    set cnt 0
    foreach base {0x18000 0x1c000} {
        for {set o 0} {$o < 0x3800} {incr o} {
            if {[dict exists $excl $o]} { continue }
            incr sum [vpeek [expr {$base + $o}]]
            incr cnt
        }
    }
    set avg 0.0
    if {$eng_n > 0} { set avg [expr {double($qsum) / $eng_n}] }
    return [format "stock_de_tuiles_hors_animation : emplacements_animes=%d, octets_sommes=%d, somme=%d ; file_d_attente_v14 (\$ED10) : max=%d moyenne=%.2f a_la_fin=%d" [dict size $up_slots] $cnt $sum $qmax $avg [peek 0xed10]]
}
proc cmd_report {} {
    global cmd_n cmd_hist cmd_cyc cmd_pix cell_hist cell_n rest_n rest_other up_n up_same up_first up_slots row_n row_same inv_hist inv_n erun_hist eng_frames iff_off eng_n
    set l {}
    dict for {k v} $cmd_hist { lappend l [list $k $v] }
    set l [lsort -integer -decreasing -index 1 $l]
    set s {}
    foreach p [lrange $l 0 14] { lappend s [join $p =] }
    set ms [expr {$cmd_cyc / 21477.0}]
    set r [format "commandes_vdp (images 800 a 1100 = 300 images = 6000 ms) : n=%d, surface=%d px, duree VDP estimee=%.0f ms (%.1f %% du temps) ; par code:LxH : %s" $cmd_n $cmd_pix $ms [expr {$ms / 60.0}] [join $s { }]]
    set cl {}
    dict for {k v} $cell_hist { lappend cl [list $k $v] }
    set cl [lsort -integer -decreasing -index 1 $cl]
    set cs {}
    foreach p [lrange $cl 0 29] { lappend cs [join $p =] }
    append r "\ncellules_terrain_redessinees : total=$cell_n, distinctes=[llength $cl], restaurations_vers_pages=$rest_n, autres_HMMM=$rest_other ; top (colonne,ligne=nombre) : [join $cs { }]"
    set pct 0.0
    if {$up_n > 0} { set pct [expr {100.0 * $up_same / $up_n}] }
    append r [format "\nconversions_de_motifs_sh_try : n=%d, emplacements_distincts=%d, identiques_au_precedent=%d (%.1f %%), premiers_vus=%d" $up_n [dict size $up_slots] $up_same $pct $up_first]
    set pr 0.0
    if {$row_n > 0} { set pr [expr {100.0 * $row_same / $row_n}] }
    append r [format "\nlignes_motif_chemin_lent_emit_row : n=%d, identiques_a_la_VRAM=%d (%.1f %%)" $row_n $row_same $pr]
    set il {}
    dict for {k v} $inv_hist { lappend il [list $k $v] }
    set il [lsort -integer -decreasing -index 1 $il]
    set is {}
    foreach p [lrange $il 0 19] { lappend is [join $p =] }
    append r "\nrecopies_completes_du_terrain (cache invalide) : n=$inv_n ; raisons : [join $is { }]"
    set rl {}
    dict for {k v} $erun_hist { lappend rl [list $k $v] }
    set rl [lsort -integer -index 0 $rl]
    set rs {}
    foreach p $rl { lappend rs [join $p :] }
    append r "\nmoteur_actif_aux_limites_d_image (images 800 a 1100) : $eng_frames sur $eng_n images, interruptions coupees dans $iff_off ; series_consecutives (longueur:nombre) : [join $rs { }]"
    return $r
}
proc state {} { return "FF40=[peek 0xff40] FF41=[peek 0xff41] DFD0=[peek 0xdfd0] DFD1=[peek 0xdfd1] mode=[peek 0xdff2]" }
proc step_body {} {
    global f ready keys fire_f out prefix target exp_stage exp_act
    incr f
    if {$f > 8000} { puts $out "ECHEC : delai depasse (images=$f)" ; close $out ; exit }
    if {$f >= 800 && $f < 1100} {
        global pe_eng erun erun_hist eng_frames iff_off eng_n qmax qsum tr_q tk_v
        incr eng_n
        set q [peek 0xed10]
        dict set tr_q $f $q
        dict set tk_v $f [peek 0xdff9]
        if {$q > $qmax} { set qmax $q }
        incr qsum $q
        if {$pe_eng} {
            incr erun
            incr eng_frames
            if {[catch { reg IFF1 } iff] == 0 && $iff == 0} { incr iff_off }
        } elseif {$erun > 0} {
            dict incr erun_hist $erun
            set erun 0
        }
    }
    if {$ready < 0} {
        if {[peek 0xd003] == 0x5a && $f > 100} { set ready $f ; puts $out "menu_pret_image=$f SEL=[peek 0xd000]" ; screenshot ${prefix}_menu.png }
        if {$f > 3000} { puts $out "ECHEC : menu jamais affiche (images=$f)" ; close $out ; exit }
    } else {
        set t [expr {$f - $ready - 30}]
        set n [llength $keys]
        if {$t >= 0 && $t < 8 * $n} {
            set k [expr {$t / 8}]
            if {($t % 8) == 0} { keymatrixdown 8 [lindex $keys $k] }
            if {($t % 8) == 3} { keymatrixup 8 [lindex $keys $k] }
        }
        set tf [expr {30 + 8 * $n + 20}]
        if {$f - $ready == $tf - 2} { puts $out "SEL_avant_espace=[peek 0xd000] (attendu $target)" ; screenshot ${prefix}_selection.png }
        if {$f - $ready == $tf} { keymatrixdown 8 0x01 ; set fire_f $f }
        if {$fire_f > 0 && $f == $fire_f + 3} { keymatrixup 8 0x01 }
        if {$fire_f > 0 && ($f - $fire_f) > 0 && (($f - $fire_f) % 100) == 0} {
            puts $out "+[expr {$f - $fire_f}] images : [state]"
            flush $out
        }
        if {$fire_f > 0 && ($f - $fire_f) == 600} { screenshot ${prefix}_jeu.png }
        if {$fire_f > 0 && ($f - $fire_f) >= 900} {
            set res ECHEC
            if {[peek 0xdfd0] == $exp_stage && [peek 0xdfd1] == $exp_act} { set res OK }
            catch {
                set fh [open "$::env(PROBE_OUT).engine" r]
                puts $out [read $fh]
                close $fh
            }
            puts $out [cmd_report]
            catch { puts $out [lat_report] }
            catch { puts $out [q_report] }
            catch { puts $out [ts_report] }
            catch { puts $out [tr_report] }
            catch { puts $out [tk_report] }
            catch { puts $out [stock_report] }
            puts $out "fin : [state] RESULTAT=$res"
            close $out
            exit
        }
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
