# Test du menu de stages sous openMSX : attend l'affichage du menu (marqueur $5A en $D003), navigue jusqu'a la ligne NG_MENU_SEL (0..31, depart = ligne 2),
# appuie sur Espace, puis journalise $FF40/$FF41, $DFD0/$DFD1 et le mode de jeu ($DFF2) pendant ~900 images. Sorties : PROBE_OUT (texte), captures SHOT_PREFIX_*.png.
catch { set throttle off }
catch { set mute on }
if {[info commands peek] eq ""} { proc peek {a} { debug read memory $a } }
set target 2
if {[info exists ::env(NG_MENU_SEL)]} { set target $::env(NG_MENU_SEL) }
set prefix /tmp/menu
if {[info exists ::env(SHOT_PREFIX)]} { set prefix $::env(SHOT_PREFIX) }
set out [open $::env(PROBE_OUT) w]
set f 0
set ready -1
set keys {}
set seq_done 0
set fire_f -1
set cur 2
if {($target >> 4) != ($cur >> 4)} { lappend keys 0x80 ; set cur [expr {$cur ^ 16}] }
set d [expr {($target & 15) - ($cur & 15)}]
for {set i 0} {$i < abs($d)} {incr i} { lappend keys [expr {$d > 0 ? 0x40 : 0x20}] }
puts $out "cible=$target (stage [expr {$target >> 2}] acte [expr {$target & 3}]) touches=[llength $keys]"
proc state {} { return "FF40=[peek 0xff40] FF41=[peek 0xff41] DFD0=[peek 0xdfd0] DFD1=[peek 0xdfd1] mode=[peek 0xdff2]" }
proc step {} {
    global f ready keys fire_f out prefix target
    incr f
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
        if {$f - $ready == $tf - 2} { puts $out "SEL_avant_espace=[peek 0xd000]" ; screenshot ${prefix}_selection.png }
        if {$f - $ready == $tf} { keymatrixdown 8 0x01 ; set fire_f $f }
        if {$fire_f > 0 && $f == $fire_f + 3} { keymatrixup 8 0x01 }
        if {$fire_f > 0 && ($f - $fire_f) > 0 && (($f - $fire_f) % 100) == 0} {
            puts $out "+[expr {$f - $fire_f}] images : [state]"
            flush $out
        }
        if {$fire_f > 0 && ($f - $fire_f) == 600} { screenshot ${prefix}_jeu.png }
        if {$fire_f > 0 && ($f - $fire_f) >= 900} { puts $out "fin : [state]" ; close $out ; exit }
    }
    after frame step
}
after frame step
