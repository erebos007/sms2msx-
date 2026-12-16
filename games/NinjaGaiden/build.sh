#!/bin/sh
# Build natif Ninja Gaiden (Stage 1, MSX2 SCREEN 5, ASCII8) sur le socle SMS2MSX
# Usage :
#   NG_SMS_SRC=/chemin/vers/ninja_gaiden_desasm/src sh games/NinjaGaiden/build.sh
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
ASSETS_DIR="$SCRIPT_DIR/assets"
BUILD_DIR="$ROOT_DIR/build/ninja-gaiden"

mkdir -p "$BUILD_DIR"

if [ -n "$NG_SMS_SRC" ]; then
    echo "[1/3] Extraction des assets Stage 1 depuis $NG_SMS_SRC..."
    python3 "$SCRIPT_DIR/tools/extract_stage1.py" --src "$NG_SMS_SRC" --out "$ASSETS_DIR"
elif [ ! -f "$ASSETS_DIR/stage1_tiles_s5.asm" ]; then
    echo "ERREUR : $ASSETS_DIR/stage1_tiles_s5.asm introuvable."
    echo "Definissez NG_SMS_SRC=/chemin/vers/ninja_gaiden_desasm/src pour extraire les assets."
    exit 1
fi

# Les gros assets vont dans la banque logique 1 (RODATA_1, fenetre $8000-$BFFF) ;
# les sections PAGE_1/PAGE_2 n'existent pas dans la carte memoire z88dk et etaient ignorees.
sed -i 's/^SECTION PAGE_[12]$/SECTION RODATA_1/' "$ASSETS_DIR"/stage1_*.asm

echo "[2/3] Compilation de la MegaROM ASCII8 (SCREEN 5, PAL 50 Hz)..."
SMS2MSX_CARTRIDGE=ASCII8 SMS2MSX_DISPLAY_HZ=50 \
sh "$ROOT_DIR/tools/build-framework-rom.sh" "$BUILD_DIR/ninja_gaiden_stage1" \
    "$SCRIPT_DIR/runtime/ng_adapter.asm" \
    "$SCRIPT_DIR/runtime/ng_video.asm" \
    "$ASSETS_DIR/stage1_palette.asm" \
    "$ASSETS_DIR/stage1_metatiles.asm" \
    "$ASSETS_DIR/stage1_act2_order.asm" \
    "$ASSETS_DIR/stage1_act3_order.asm" \
    "$ASSETS_DIR/stage1_collision.asm" \
    "$ASSETS_DIR/stage1_hud.asm" \
    "$ASSETS_DIR/stage1_tiles_s5.asm" \
    "$ASSETS_DIR/stage1_screens.asm" \
    "$ASSETS_DIR/stage1_hud_tiles_s5.asm" \
    "$ASSETS_DIR/stage1_ryu_tiles_s5.asm"

echo "[3/3] ROM generee : $BUILD_DIR/ninja_gaiden_stage1.rom"
ls -la "$BUILD_DIR/ninja_gaiden_stage1.rom"
