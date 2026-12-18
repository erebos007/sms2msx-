# Test du menu de stages sous openMSX : attend l'affichage du menu (marqueur $5A en $D003), navigue jusqu'a l'entree dont la valeur brute (stage*4 + acte)
# vaut NG_MENU_SEL (la liste a 27 entrees du menu est reproduite ci-dessous), appuie sur Espace, puis journalise $FF40/$FF41, $DFD0/$DFD1 et le mode de jeu ($DFF2)
# pendant ~900 images et conclut OK/ECHEC. Sorties : PROBE_OUT (texte), captures SHOT_PREFIX_*.png.
# La sonde du moteur (probe_engine.tcl) tourne en parallele : sans aucune entree apres le choix du stage, elle mesure a l'arret les etats du moteur,
# les intervalles entre presentations, la duree des ticks et la repartition du CPU (images 800 a ~1100). Son rapport est ajoute a PROBE_OUT en fin de test.
# Un point d'arret sur vdp_cmd ($E9F3) compte les commandes VDP envoyees dans la meme fenetre (code en $F09E, largeur $F098, hauteur $F09A) et estime leur duree
# avec les couts optimaux de l'article de Grauw : HMMM = hauteur * (64 + largeur/2 * 88) cycles VDP, LMMM = hauteur * (64 + largeur * 120), horloge VDP 21,477 MHz.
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
proc on_cmd {} {
    global f cmd_n cmd_hist cmd_cyc cmd_pix
    if {$f < 800 || $f >= 1100} { return }
    set op [peek 0xf09e]
    set w [expr {[peek 0xf098] | ([peek 0xf099] << 8)}]
    set h [expr {[peek 0xf09a] | ([peek 0xf09b] << 8)}]
    incr cmd_n
    dict incr cmd_hist [format {%02X:%dx%d} $op $w $h]
    if {$op == 0xd0} {
        set cmd_cyc [expr {$cmd_cyc + $h * (64 + ($w / 2) * 88)}]
    } elseif {$op == 0x98} {
        set cmd_cyc [expr {$cmd_cyc + $h * (64 + $w * 120)}]
    }
    incr cmd_pix [expr {$w * $h}]
}
catch { debug set_bp 0xe9f3 {} {on_cmd} }
proc cmd_report {} {
    global cmd_n cmd_hist cmd_cyc cmd_pix
    set l {}
    dict for {k v} $cmd_hist { lappend l [list $k $v] }
    set l [lsort -integer -decreasing -index 1 $l]
    set s {}
    foreach p [lrange $l 0 14] { lappend s [join $p =] }
    set ms [expr {$cmd_cyc / 21477.0}]
    return [format "commandes_vdp (images 800 a 1100 = 300 images = 6000 ms) : n=%d, surface=%d px, duree VDP estimee=%.0f ms (%.1f %% du temps) ; par code:LxH : %s" $cmd_n $cmd_pix $ms [expr {$ms / 60.0}] [join $s { }]]
}
proc state {} { return "FF40=[peek 0xff40] FF41=[peek 0xff41] DFD0=[peek 0xdfd0] DFD1=[peek 0xdfd1] mode=[peek 0xdff2]" }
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
        if {$fire_f > 0 && ($f - $fire_f) >= 900} {
            set res ECHEC
            if {[peek 0xdfd0] == $exp_stage && [peek 0xdfd1] == $exp_act} { set res OK }
            catch {
                set fh [open "$::env(PROBE_OUT).engine" r]
                puts $out [read $fh]
                close $fh
            }
            puts $out [cmd_report]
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
