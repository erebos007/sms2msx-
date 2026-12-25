# Ecrans fixes de Penguin Land. attente : aucune touche. jouer : touche 1 aux pas ou touches.py l'appuie. Hasard fige comme dans banc.tcl
set rr 0; set debut 0; set tk 0
proc hasard {} { reg r [expr {($::rr*37+11)&127}]; incr ::rr }
debug set_bp 0x23b7 {[octet 0x23b7]==0xED && [octet 0x23b8]==0x5F} hasard
debug set_bp 0x267e {[octet 0x267e]==0xED && [octet 0x267f]==0x5F} hasard
proc touche {} {
 if {!$::debut} { set ::debut 1; repere }
 incr ::tk; set on 0
 if {$::NOM eq "jouer"} { foreach d {120 170 260 420} { if {$::tk>$d && $::tk<=$d+4} {set on 1} } }
 if {$on} {keymatrixdown 8 1} else {keymatrixup 8 1} }
debug set_bp 0x00cf {[octet 0xcf]==0x3E && [octet 0xd4]==0xCD} touche
debug set_bp 0x48f1 {[octet 0x48f1]==0x3E && [octet 0x48f6]==0xCD && [octet 0x48f2]==1} touche
