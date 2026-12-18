# Test du menu de stages sous openMSX : attend l'affichage du menu (marqueur $5A en $D003), navigue jusqu'a l'entree dont la valeur brute (stage*4 + acte)
# vaut NG_MENU_SEL (la liste a 27 entrees du menu est reproduite ci-dessous), appuie sur Espace, puis journalise $FF40/$FF41, $DFD0/$DFD1 et le mode de jeu ($DFF2)
# pendant ~900 images et conclut OK/ECHEC. Sorties : PROBE_OUT (texte), captures SHOT_PREFIX_*.png.
# A +700 images : statistiques des couleurs distinctes par rangee de 8 pixels des 448 tuiles de la page de motifs bruts (VRAM $18000, indices de palette SMS).
# A +720 images : meme mesure ponderee par l'usage reel des tuiles dans la table de noms emulee (NAMES, $F100) = ce qui est a l'ecran, avec la part de pixels
# a recolorer et l'ecart de couleur moyen si l'on ne garde que les 2 couleurs les plus frequentes de chaque rangee (mode a tuiles type SCREEN 4).
# A +730 images, pour le stage 0 seulement : export compact (zlib + base64) de la palette CRAM, des 24 premieres lignes de noms et des motifs utilises,
# pour reconstruire hors ligne une image avant/apres du decor.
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
proc state {} { return "FF40=[peek 0xff40] FF41=[peek 0xff41] DFD0=[peek 0xdfd0] DFD1=[peek 0xdfd1] mode=[peek 0xdff2]" }
proc color_stats {} {
    set base 0x18000
    set nonempty 0
    set rows 0
    set h1 0 ; set h2 0 ; set h3 0 ; set h4 0
    set tiles_ok2 0
    for {set t 0} {$t < 448} {incr t} {
        set tx [expr {$t & 31}]
        set ty [expr {$t >> 5}]
        set any 0
        set ok2 1
        set trows {}
        for {set r 0} {$r < 8} {incr r} {
            set a [expr {$base + ($ty * 8 + $r) * 128 + $tx * 4}]
            array unset seen
            for {set b 0} {$b < 4} {incr b} {
                set v [vpeek [expr {$a + $b}]]
                if {$v != 0} { set any 1 }
                set seen([expr {$v >> 4}]) 1
                set seen([expr {$v & 15}]) 1
            }
            lappend trows [array size seen]
        }
        if {!$any} { continue }
        incr nonempty
        foreach k $trows {
            incr rows
            if {$k <= 1} { incr h1 } elseif {$k == 2} { incr h2 } elseif {$k == 3} { incr h3 } else { incr h4 }
            if {$k > 2} { set ok2 0 }
        }
        if {$ok2} { incr tiles_ok2 }
    }
    if {$rows == 0} { return "couleurs_par_rangee : aucune tuile non vide" }
    return [format "couleurs_par_rangee (tuiles non vides=%d, rangees=%d) : 1 couleur=%.1f%% 2=%.1f%% 3=%.1f%% 4+=%.1f%% ; tuiles dont toutes les rangees ont <=2 couleurs=%d/%d" $nonempty $rows [expr {100.0 * $h1 / $rows}] [expr {100.0 * $h2 / $rows}] [expr {100.0 * $h3 / $rows}] [expr {100.0 * $h4 / $rows}] $tiles_ok2 $nonempty]
}
proc cdist {pal a b} {
    set ca [lindex $pal $a]
    set cb [lindex $pal $b]
    return [expr {abs(($ca & 3) - ($cb & 3)) + abs((($ca >> 2) & 3) - (($cb >> 2) & 3)) + abs((($ca >> 4) & 3) - (($cb >> 4) & 3))}]
}
proc screen_stats {} {
    set cnt [dict create]
    for {set i 0} {$i < 896} {incr i} {
        set lo [peek [expr {0xf100 + 2 * $i}]]
        set hi [peek [expr {0xf101 + 2 * $i}]]
        dict incr cnt [expr {$lo | (($hi & 1) << 8)}]
    }
    set pal {}
    for {set c 0} {$c < 16} {incr c} { lappend pal [peek [expr {0xf020 + $c}]] }
    set rows 0 ; set r12 0 ; set r3 0 ; set r4 0 ; set pix 0 ; set mism 0 ; set dsum 0 ; set cells 0
    dict for {t n} $cnt {
        incr cells $n
        set tx [expr {$t & 31}]
        set ty [expr {$t >> 5}]
        if {$ty >= 14} { continue }
        for {set r 0} {$r < 8} {incr r} {
            set a [expr {0x18000 + ($ty * 8 + $r) * 128 + $tx * 4}]
            set h [lrepeat 16 0]
            for {set b 0} {$b < 4} {incr b} {
                set v [vpeek [expr {$a + $b}]]
                set hi [expr {$v >> 4}] ; set lo [expr {$v & 15}]
                lset h $hi [expr {[lindex $h $hi] + 1}]
                lset h $lo [expr {[lindex $h $lo] + 1}]
            }
            set k 0 ; set c1 -1 ; set c2 -1 ; set n1 0 ; set n2 0
            for {set c 0} {$c < 16} {incr c} {
                set x [lindex $h $c]
                if {$x > 0} { incr k }
                if {$x > $n1} { set c2 $c1 ; set n2 $n1 ; set c1 $c ; set n1 $x } elseif {$x > $n2} { set c2 $c ; set n2 $x }
            }
            incr rows $n
            incr pix [expr {8 * $n}]
            if {$k <= 2} { incr r12 $n } elseif {$k == 3} { incr r3 $n } else { incr r4 $n }
            if {$k > 2} {
                for {set c 0} {$c < 16} {incr c} {
                    set x [lindex $h $c]
                    if {$x == 0 || $c == $c1 || $c == $c2} { continue }
                    set d1 [cdist $pal $c $c1]
                    set d2 [expr {$c2 >= 0 ? [cdist $pal $c $c2] : 99}]
                    set d [expr {$d1 < $d2 ? $d1 : $d2}]
                    incr mism [expr {$x * $n}]
                    incr dsum [expr {$x * $n * $d}]
                }
            }
        }
    }
    if {$rows == 0} { return "screen4_pondere : aucune case" }
    set avg 0.0
    if {$mism > 0} { set avg [expr {double($dsum) / $mism}] }
    return [format "screen4_pondere (cases=%d, rangees=%d) : <=2 couleurs=%.1f%% 3=%.1f%% 4+=%.1f%% ; pixels a recolorer=%.1f%% ; ecart moyen par pixel recolore=%.2f (echelle 0-9)" $cells $rows [expr {100.0 * $r12 / $rows}] [expr {100.0 * $r3 / $rows}] [expr {100.0 * $r4 / $rows}] [expr {100.0 * $mism / $pix}] $avg]
}
# Export : 32 octets de CRAM, 768 noms (24 lignes x 32, 2 octets), puis par tuile utilisee : indice (2 octets, gros-boutiste) + 32 octets de motif brut.
proc dump_blob {} {
    set bytes {}
    for {set c 0} {$c < 32} {incr c} { lappend bytes [peek [expr {0xf020 + $c}]] }
    set used [dict create]
    for {set i 0} {$i < 768} {incr i} {
        set lo [peek [expr {0xf100 + 2 * $i}]]
        set hi [peek [expr {0xf101 + 2 * $i}]]
        lappend bytes $lo $hi
        dict set used [expr {$lo | (($hi & 1) << 8)}] 1
    }
    set data [binary format c* $bytes]
    foreach t [lsort -integer [dict keys $used]] {
        set tx [expr {$t & 31}]
        set ty [expr {$t >> 5}]
        set tb [list [expr {$t >> 8}] [expr {$t & 255}]]
        for {set r 0} {$r < 8} {incr r} {
            set a [expr {0x18000 + ($ty * 8 + $r) * 128 + $tx * 4}]
            for {set b 0} {$b < 4} {incr b} { lappend tb [vpeek [expr {$a + $b}]] }
        }
        append data [binary format c* $tb]
    }
    set z [zlib compress $data]
    return "DUMP_B64 [binary encode base64 -maxlen 0 $z]"
}
proc step_body {} {
    global f ready keys fire_f out prefix target exp_stage exp_act
    incr f
    if {$f > 8000} { puts $out "ECHEC : delai depasse (images=$f)" ; close $out ; exit }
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
        if {$fire_f > 0 && ($f - $fire_f) == 700} { puts $out [color_stats] ; flush $out }
        if {$fire_f > 0 && ($f - $fire_f) == 720} { puts $out [screen_stats] ; flush $out }
        if {$fire_f > 0 && ($f - $fire_f) == 730 && $exp_stage == 0} { puts $out [dump_blob] ; flush $out }
        if {$fire_f > 0 && ($f - $fire_f) >= 900} {
            set res ECHEC
            if {[peek 0xdfd0] == $exp_stage && [peek 0xdfd1] == $exp_act} { set res OK }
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
