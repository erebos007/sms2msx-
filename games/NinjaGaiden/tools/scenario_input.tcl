# Entrees de scenario pour stage_menu_test.tcl (a charger avec un second -script). NG_SCENARIO : arret (aucune entree), marche (fleche droite maintenue),
# combat (fleche droite maintenue + Espace toutes les 30 images + N toutes les 45 images). Les entrees commencent a l'image 650 (le jeu est en mode 1 des l'image ~570),
# la fenetre de mesure de la sonde va de l'image 800 a 1100. Matrice MSX : ligne 8 bit 7 = fleche droite, bit 0 = Espace ; ligne 4 bit 3 = N.
set sc_f 0
set sc_mode arret
if {[info exists ::env(NG_SCENARIO)]} { set sc_mode $::env(NG_SCENARIO) }
proc sc_step {} {
    global sc_f sc_mode
    incr sc_f
    set f $sc_f
    if {$sc_mode ne "arret" && $f >= 650} {
        if {$f == 650} { keymatrixdown 8 0x80 }
        if {$sc_mode eq "combat"} {
            set t [expr {$f - 650}]
            if {($t % 30) == 0} { keymatrixdown 8 0x01 }
            if {($t % 30) == 3} { keymatrixup 8 0x01 }
            if {($t % 45) == 15} { keymatrixdown 4 0x08 }
            if {($t % 45) == 18} { keymatrixup 4 0x08 }
        }
    }
    after frame sc_step
}
after frame sc_step
