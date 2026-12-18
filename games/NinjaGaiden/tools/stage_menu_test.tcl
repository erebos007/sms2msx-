# Test du menu de stages sous openMSX : attend l'affichage du menu (marqueur $5A en $D003), navigue jusqu'a l'entree dont la valeur brute (stage*4 + acte)
# vaut NG_MENU_SEL (la liste a 27 entrees du menu est reproduite ci-dessous), appuie sur Espace, puis journalise $FF40/$FF41, $DFD0/$DFD1 et le mode de jeu ($DFF2)
# pendant ~900 images et conclut OK/ECHEC. Sorties : PROBE_OUT (texte), captures SHOT_PREFIX_*.png.
# A +700 images, statistiques des couleurs distinctes par rangee de 8 pixels des 448 tuiles de la page de motifs bruts (VRAM $18000, indices de palette SMS) :
# un mode a tuiles type SCREEN 4 n'admet que 2 couleurs par rangee de 8 pixels.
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
