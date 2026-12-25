# Ecrans fixes de Ninja Gaiden : saute le menu du portage, puis demande le mode et le numero de NOM (6_3 : mode 6, stage 3).
# 2 titre, 5 titre de chapitre, 6 scene avant un stage, 8 scene apres, 9 « continuer », 1 introduction, 10 fin
set demande 0; scan $NOM %d_%d nmode nstage
debug set_bp 0x4900 {[octet 0x4900]==0xF3 && [octet 0x4902]==0x0F} { debug write memory 0xffe5 255; foreach a {0xffe2 0xffe3 0xffe4} {debug write memory $a 0}; set sp [reg sp]; reg pc [mot $sp]; reg sp [expr {$sp+2}] }
debug set_bp 0x0086 {!$demande && [octet 0xdff2]==1 && [octet 0x86]==0xED} { set demande 1; debug write memory 0xdff2 $nmode; debug write memory 0xdfd0 $nstage; repere }
