# Lance par banc_ecrans.sh. Journal : A pas duree attente = premier dessin, en secondes, et temps depuis le repere ;
# I pas somme = image montree a ce pas ; C lignes nombre = retard du changement de palette en cours d'image ; FIN.
catch { set mute on }; catch { set save_settings_on_exit off }
set throttle off; set maxframeskip 100
set NOM $::env(NOM); set jal [open $::env(OUT) w]
set t_rep 0; set t_all 0; set fini 0; set vu 0; set neuf 0; array set retard {}
proc octet {a} { debug read memory $a }
proc mot {a} { expr {[octet $a]+256*[octet [expr {$a+1}]]} }
proc maintenant {} { machine_info time }
proc repere {} { set ::t_rep [maintenant] }
proc au_retour {p} { debug set_bp -once [mot [reg sp]] {} $p }
proc ici {a o} { expr {[octet $::env(A_SCENE)]==1 && [octet $a]==$o} }
proc fin {} { if {$::fini} return; set ::fini 1; foreach q [lsort -integer [array names ::retard]] { puts $::jal "C $q $::retard($q)" }; puts $::jal FIN; close $::jal; exit }
proc fin_allume {} { set t [maintenant]; puts $::jal [format "A %d %.4f %.4f" [mot $::env(A_PAS)] [expr {$t-$::t_all}] [expr {$t-$::t_rep}]] }
# En retard, le jeu montre l'image d'avant : seules les images qui suivent un dessin comptent.
# Ce que montre le VDP : 192 ou 212 lignes a partir du registre 23, reglages, palette. Avec deux palettes, l'interruption
# les envoie a l'image suivante : lues la ou elles sont preparees, m4ec_haut puis m4ec_bas, 32 octets chacune
proc image {} {
 set r [debug read_block "VDP regs" 0 32]; binary scan $r cu* v
 set p [mot $::env(A_PAS)]
 if {$::neuf && [debug read "VDP status regs" 2]&1} { puts $::jal "O $p" } elseif {$::neuf && [lindex $v 1]&64} {
  set n [expr {[lindex $v 9]&128 ? 212 : 192}]; set y [lindex $v 23]; set b [expr {([lindex $v 2]>>5&3)*0x8000}]
  set k [expr {$n<256-$y ? $n : 256-$y}]
  set d [debug read_block "physical VRAM" [expr {$b+$y*128}] [expr {$k*128}]]
  if {$k<$n} { append d [debug read_block "physical VRAM" $b [expr {($n-$k)*128}]] }
  append d [string index $r 18] [debug read_block memory $::env(A_m4ec_coupe) 1]
  if {[octet $::env(A_m4ec_coupe)]} { append d [debug read_block memory $::env(A_m4ec_haut) 64] } else { append d [debug read_block "VDP palette" 0 32] }
  puts $::jal "I $p [zlib crc32 $d]" }
 set ::neuf 0
 if {$p>=$::env(NT)} fin }
debug set_bp $::env(A_m4ec_allume) {[ici $::env(A_m4ec_allume) $::env(O_allume)]} { set vu 1; set neuf 1; set t_all [maintenant]; au_retour fin_allume }
debug set_bp $::env(A_m4ec_dessine) {[ici $::env(A_m4ec_dessine) $::env(O_dessine)]} { set neuf 1 }
debug set_bp $::env(A_m4ec_montre) {[ici $::env(A_m4ec_montre) $::env(O_montre)]} { au_retour image }
debug set_bp $::env(A_mi_pal) {[ici $::env(A_mi_pal) $::env(O_pal)] && [reg hl]==$::env(A_m4ec_bas)} {
 set d [expr {([machine_info VDP_msx_y_pos]+[debug read "VDP regs" 23]-[octet $::env(A_m4ec_coupe)])&255}]; if {$d>127} {incr d -256}; incr retard($d) }
# Avant le premier ecran, PAS contient n'importe quoi
proc garde {} { if {$::vu && [mot $::env(A_PAS)]>=$::env(NT)} fin; after time 1 garde }
after time 1 garde
source $::env(PILOTE)
