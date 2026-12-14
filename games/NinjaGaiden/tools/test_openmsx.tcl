# Script de validation openMSX pour Ninja Gaiden Stage 1 (SCREEN 5, ASCII8)
# Usage :
#   openmsx -machine C-BIOS_MSX2_64K -cart build/ninja-gaiden/ninja_gaiden_stage1.rom -romtype ASCII8 -script games/NinjaGaiden/tools/test_openmsx.tcl
set throttle off

# Capture initiale (t=2s : écran 0 du stage 1-2 + HUD + Ryu)
after time 2 {
    screenshot /tmp/ng_s1_start.png
    puts "CAPTURE: /tmp/ng_s1_start.png"
}

# Déplacement vers la droite (Flèche droite = row 8, bit 7 sur MSX)
after time 3 { keymatrixdown 8 0x80 }
after time 5 {
    keymatrixup 8 0x80
    screenshot /tmp/ng_s1_scroll_right.png
    puts "CAPTURE: /tmp/ng_s1_scroll_right.png"
}

# Déplacement vers la gauche (Flèche gauche = row 8, bit 4)
after time 6 { keymatrixdown 8 0x10 }
after time 7 {
    keymatrixup 8 0x10
    screenshot /tmp/ng_s1_scroll_left.png
    puts "CAPTURE: /tmp/ng_s1_scroll_left.png"
    quit
}
