#!/bin/sh
# Local-only playable Penguin Land Level 1 ROM, using shared SCREEN4/G3 engine.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$ROOT"
SMS2MSX_ROOT="$ROOT"; export SMS2MSX_ROOT
. "$ROOT/tools/env.sh"
export PATH="$Z88DK_HOME/bin:$PATH" ZCCCFG="$Z88DK_HOME/lib/config"
: "${SMS2MSX_PLAYABLE_MAPPERS:=ASCII8}"
OUT="$ROOT/build/penguinland-playable"
ASSETS="$ROOT/build/screen4-assets"
mkdir -p "$OUT" "$ASSETS"
python3 - <<'PY'
from pathlib import Path
import base64, hashlib, io, zipfile
assets=Path('games/PenguinLand/assets'); out=Path('build/screen4-assets')
with zipfile.ZipFile(io.BytesIO(base64.b64decode((assets/'Level1_V9938_runtime_assets_v1.zip.b64').read_bytes()))) as z:
 for name in ('level01_patterns_v9938_packed_90.bin','level01_tilemap_v9938_compact.bin'):
  (out/name).write_bytes(z.read(name))
cram=base64.b64decode((assets/'level01_sms_cram.bin.b64').read_bytes())
assert len(cram)==16
assert hashlib.sha256(cram).hexdigest()=='30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd'
(out/'level01_sms_cram.bin').write_bytes(cram)
PY
python3 tools/extract/pack_level01_screen4_g3.py \
  --patterns "$ASSETS/level01_patterns_v9938_packed_90.bin" \
  --tilemap "$ASSETS/level01_tilemap_v9938_compact.bin" \
  --out-dir "$ASSETS" > "$OUT/assets.log"
python3 tools/extract/convert_sms_cram_to_v9938.py \
  --cram "$ASSETS/level01_sms_cram.bin" \
  --out-bin "$ASSETS/level01_v9938_palette.bin" \
  --out-header "$ASSETS/level01_v9938_palette.h" > "$OUT/palette.log"
# Default build is byte-for-byte unchanged. The opt-in path requires the
# private original SMS ROM and verifies its SHA-256 before generating the
# complete C0 class plane and 106-pattern SCREEN4 assets. No ROM assets are
# checked in; the source file is read locally only.
if [ "${SMS2MSX_B2_LIVE:-0}" = "1" ] && [ -z "${SMS2MSX_ORIGINAL_SMS_ROM:-}" ]; then
  echo "Live Button2 requires a source-verified original ROM for logical terrain classes" >&2
  exit 2
fi
if [ "${SMS2MSX_GAMEPLAY_TRACE:-0}" = "1" ] && [ "${SMS2MSX_EGG_PLAYABLE:-0}" != "1" ]; then
  echo "Gameplay trace requires B2 live + egg playable" >&2; exit 2
fi
if [ "${SMS2MSX_EGG_PLAYABLE:-0}" = "1" ] && [ "${SMS2MSX_B2_LIVE:-0}" != "1" ]; then
  echo "Egg playable requires real Button2 classes and source assets" >&2; exit 2
fi
if [ "${SMS2MSX_B2_LIVE_TEST_POSITION:-0}" = "1" ] && [ "${SMS2MSX_B2_LIVE:-0}" != "1" ]; then
  echo "Test positioning requires live Button2" >&2; exit 2
fi
if [ "${SMS2MSX_B2_LIVE:-0}" = "1" ] && [ "${SMS2MSX_B2_DIAGNOSTIC:-0}" = "1" ]; then
  echo "Live input and synthetic Button2 diagnostics are mutually exclusive" >&2;exit 2
fi
if [ "${SMS2MSX_B2_H24_DIAGNOSTIC:-0}" = "1" ] && [ "${SMS2MSX_B2_DIAGNOSTIC:-0}" != "1" ]; then
  echo "H24 gate diagnostic requires the Button2 diagnostic and source assets" >&2
  exit 2
fi
if [ "${SMS2MSX_B2_DIAGNOSTIC:-0}" = "1" ] && [ -z "${SMS2MSX_ORIGINAL_SMS_ROM:-}" ]; then
  echo "Button 2 diagnostic requires the verified original SMS ROM" >&2
  exit 2
fi
BANK3="$OUT/bank3.c"
C0_COMPILE_FLAGS=""
C0_EXTRA_SOURCES=""
C0_EXTRA_H24=""
ACTOR_SOURCE=games/PenguinLand/runtime/actor_sim.c
PNT_SOURCES="games/PenguinLand/runtime/pnt_ring_recovery.c games/PenguinLand/runtime/pnt_frame_scheduler.c"
GAMEPLAY_SOURCE=games/PenguinLand/runtime/playable_gameplay.c
PLAYABLE_MAIN=games/PenguinLand/runtime/level01_playable.c
SAT_FALLBACK_SOURCES="src/backend/msx2/sprite_sat.c src/backend/msx2/sprite_sat_writer.c"
if [ -n "${SMS2MSX_ORIGINAL_SMS_ROM:-}" ]; then
  python3 tools/mapper/augment_level01_c0_assets.py \
    --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
    --asset-b64 "$ROOT/games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64" \
    --out "$ASSETS" > "$OUT/c0-assets.log"
  python3 tools/mapper/generate_level01_c0_bank3.py --assets "$ASSETS" \
    --out "$OUT/bank3.c" > "$OUT/bank3.log"
  C0_COMPILE_FLAGS="-DPL_REAL_LEVEL01_C0_ASSETS"
  if [ "${SMS2MSX_B2_LIVE:-0}" = "1" ]; then
    python3 tools/mapper/augment_level01_button2_assets.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" --assets "$ASSETS" > "$OUT/button2-live-assets.log"
    python3 tools/mapper/generate_level01_button2_bank3.py --assets "$ASSETS" --out "$OUT/bank3.c" > "$OUT/bank3.log"
    C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_B2_LIVE"
    B2_TERRAIN=games/PenguinLand/runtime/button2_terrain.c
    B2_GATE="games/PenguinLand/runtime/button2_h24_gate.c games/PenguinLand/runtime/button2_h24_world.c"
    TERRAIN_WORLD="games/PenguinLand/runtime/terrain_mutation_world.c games/PenguinLand/runtime/terrain_c0_coordinates.c"
    B2_LIVE_SOURCE=games/PenguinLand/runtime/button2_live.c
    PLAYABLE_SAT=games/PenguinLand/runtime/playable_sat.c
    if [ "${SMS2MSX_EGG_PLAYABLE:-0}" = "1" ]; then
      B2_LIVE_SOURCE=games/PenguinLand/runtime/button2_live.asm
      SPRITE_METADATA="$ASSETS/level01_source_sprites.h"
      if [ "${SMS2MSX_ONEGG_EXPERIMENT:-0}" = "1" ] && [ "${SMS2MSX_EGG_H28_START:-0}" != "1" ]; then
        SPRITE_METADATA="$ASSETS/level01_source_sprites.asm"
        PLAYABLE_SAT="games/PenguinLand/runtime/playable_sat.asm $SPRITE_METADATA"
      fi
      SAT_FALLBACK_SOURCES=
      ACTOR_SOURCE=games/PenguinLand/runtime/actor_sim.asm
      PNT_SOURCES=games/PenguinLand/runtime/pnt_frame_scheduler.asm
      EGG_SOURCE=games/PenguinLand/runtime/egg_preview.asm
      TERRAIN_WORLD=games/PenguinLand/runtime/terrain_world.asm
      B2_TERRAIN=games/PenguinLand/runtime/button2_terrain.asm
      B2_GATE=games/PenguinLand/runtime/button2_h24_live.asm
      if [ "${SMS2MSX_EGG_H28_START:-0}" = "1" ]; then
        EGG_SOURCE=games/PenguinLand/runtime/egg_preview.c
      fi
      C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/player_terrain.asm"
      C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/player_walk_input.asm"
      python3 "$ROOT/tools/mapper/extract_level01_postmap.py" \
        --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" --out "$ASSETS/postmap" > "$OUT/postmap.log"
      python3 "$ROOT/tools/mapper/generate_level01_ending.py" \
        --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" --postmap "$ASSETS/postmap/postmap_manifest.json" \
        --out "$ASSETS/level01_ending.asm"
      PLAY_PALETTE="$ASSETS/level01_v9938_play_palette.h"
      if [ "${SMS2MSX_ONEGG_EXPERIMENT:-0}" = "1" ] &&
         [ "${SMS2MSX_EGG_H28_START:-0}" != "1" ] &&
         [ "${SMS2MSX_GAMEPLAY_TRACE:-0}" != "1" ] &&
         [ "${SMS2MSX_B2_LIVE_TEST_POSITION:-0}" != "1" ] &&
         [ "${SMS2MSX_C0_DIAGNOSTIC:-0}" != "1" ]; then
        PLAYABLE_MAIN=games/PenguinLand/runtime/level01_playable.asm
        PLAY_PALETTE="$ASSETS/level01_v9938_play_palette.asm"
        C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES $PLAY_PALETTE"
      fi
      python3 tools/mapper/generate_level01_play_palette.py \
        --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" --out "$PLAY_PALETTE"
      BANK3="$OUT/bank3.asm"
      C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/terrain_bank3.asm"
      python3 tools/mapper/generate_level01_button2_bank3.py --assets "$ASSETS" \
        --out "$BANK3" --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" > "$OUT/bank3.log"
      GANGOW_TABLE="$ASSETS/level01_gangow_spawns.h"
      GANGOW_SOURCE=games/PenguinLand/runtime/gangow_level.c
      if [ "${SMS2MSX_ONEGG_EXPERIMENT:-0}" = "1" ] && [ "${SMS2MSX_EGG_H28_START:-0}" != "1" ]; then
        GANGOW_TABLE="$ASSETS/level01_gangow_spawns.asm"
        GANGOW_SOURCE="games/PenguinLand/runtime/gangow_level.asm $GANGOW_TABLE"
      fi
      python3 tools/mapper/generate_level01_sprite_art.py \
        --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" --out "$SPRITE_METADATA" --patterns-c "$OUT/sprite_patterns.asm" --gangow-spawns "$GANGOW_TABLE" --bonus-spawns "$ASSETS/level01_bonus_spawns.asm"
      C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_EGG_PLAYABLE"
      MOVING_BLOCKS=games/PenguinLand/runtime/moving_blocks.c
      if [ "${SMS2MSX_ONEGG_EXPERIMENT:-0}" = "1" ] && [ "${SMS2MSX_EGG_H28_START:-0}" != "1" ]; then
        MOVING_BLOCKS=games/PenguinLand/runtime/moving_blocks.asm
      fi
      C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES $OUT/sprite_patterns.asm $MOVING_BLOCKS games/PenguinLand/runtime/sprite_pattern_cache.asm games/PenguinLand/runtime/round_bonus.asm $ASSETS/level01_bonus_spawns.asm games/PenguinLand/runtime/ending.asm $ASSETS/level01_ending.asm games/PenguinLand/runtime/terrain_c0_live.asm"
      if [ "${SMS2MSX_EGG_H28_START:-0}" = "1" ]; then
        C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_EGG_H28_START"
      fi
      # OnEgg shares egg velocity storage with the normal rolling path,
      # including in the H28 fixture where rolling itself is disabled.
      if [ "${SMS2MSX_EGG_H28_START:-0}" != "1" ] || [ "${SMS2MSX_ONEGG_EXPERIMENT:-0}" = "1" ]; then
        if [ "${SMS2MSX_ONEGG_EXPERIMENT:-0}" = "1" ] && [ "${SMS2MSX_EGG_H28_START:-0}" != "1" ]; then
          C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/egg_push.asm"
        else
          C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/egg_push.c"
        fi
      fi
      if [ "${SMS2MSX_ONEGG_EXPERIMENT:-0}" = "1" ]; then
        C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_ONEGG_EXPERIMENT"
        C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/onegg.asm games/PenguinLand/runtime/onegg_runtime.asm games/PenguinLand/runtime/level01_psg.asm"
        if [ "${SMS2MSX_EGG_H28_START:-0}" != "1" ]; then
          GAMEPLAY_SOURCE=games/PenguinLand/runtime/playable_gameplay.asm
        fi
      fi
      if [ "${SMS2MSX_GAMEPLAY_TRACE:-0}" = "1" ]; then
        C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_GAMEPLAY_TRACE"
        C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/playable_trace.c"
      fi
      if [ "${SMS2MSX_EGG_H28_START:-0}" = "1" ]; then
        C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/cameel_timer.c games/PenguinLand/runtime/cameel_actors.c"
      else
        C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/cameel_actors.asm"
      fi
      C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/bg_anim.asm games/PenguinLand/runtime/round_status.asm games/PenguinLand/runtime/gangow_actor.asm games/PenguinLand/runtime/gangow_timed.asm $GANGOW_SOURCE $EGG_SOURCE games/PenguinLand/runtime/egg_state12.asm games/PenguinLand/runtime/egg_state12_world.asm games/PenguinLand/runtime/egg_state12_step.asm"
    fi
    C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES $GAMEPLAY_SOURCE $PLAYABLE_SAT $TERRAIN_WORLD $B2_GATE $B2_TERRAIN $B2_LIVE_SOURCE"
    if [ "${SMS2MSX_B2_LIVE_TEST_POSITION:-0}" = "1" ]; then
      C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_B2_LIVE_TEST_POSITION"
    fi
  fi
  if [ "${SMS2MSX_B2_DIAGNOSTIC:-0}" = "1" ]; then
    if [ "${SMS2MSX_B2_H24_DIAGNOSTIC:-0}" = "1" ]; then
      C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_B2_H24_DIAGNOSTIC"
      C0_EXTRA_H24="games/PenguinLand/runtime/button2_h24_gate.c games/PenguinLand/runtime/button2_h24_world.c"
    fi
    if [ "${SMS2MSX_C0_DIAGNOSTIC:-0}" != "1" ]; then echo "B2 diagnostic requires C0 diagnostic camera sweep" >&2;exit 2; fi
    python3 tools/mapper/augment_level01_button2_assets.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" --assets "$ASSETS" > "$OUT/button2-assets.log"
    python3 tools/mapper/generate_level01_button2_bank3.py --assets "$ASSETS" --out "$OUT/bank3.c" > "$OUT/bank3.log"
    C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_B2_DIAGNOSTIC"
  fi
  if [ "${SMS2MSX_C0_DIAGNOSTIC:-0}" = "1" ]; then
    C0_COMPILE_FLAGS="$C0_COMPILE_FLAGS -DPL_C0_DIAGNOSTIC"
    C0_EXTRA_SOURCES="games/PenguinLand/runtime/terrain_c0_event.c games/PenguinLand/runtime/terrain_c0_world.c games/PenguinLand/runtime/terrain_c0_coordinates.c games/PenguinLand/runtime/terrain_c0_diagnostic.c"
    if [ "${SMS2MSX_B2_DIAGNOSTIC:-0}" = "1" ]; then
      C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/button2_terrain.c games/PenguinLand/runtime/terrain_mutation_world.c games/PenguinLand/runtime/button2_terrain_diagnostic.c"
    fi
  fi
else
  python3 tools/mapper/generate_level01_sat_bank3.py --assets "$ASSETS" \
    --out "$OUT/bank3.c" > "$OUT/bank3.log"
fi
BANK_STUBS=
for bank in 1 2 4 5 6 7; do
  if [ "$bank" = 6 ] && [ "${SMS2MSX_EGG_PLAYABLE:-0}" = "1" ]; then
    continue
  fi
  printf 'SECTION CODE_%s\n    defb %s\n' "$bank" "$bank" > "$OUT/bank$bank.asm"
  BANK_STUBS="$BANK_STUBS $OUT/bank$bank.asm"
done
BANK6=
POSTMAP_RUNTIME=
if [ "${SMS2MSX_EGG_PLAYABLE:-0}" = "1" ]; then
  BANK6="$OUT/bank6.asm"
  POSTMAP_RUNTIME=games/PenguinLand/runtime/postmap.asm
  python3 tools/mapper/generate_level01_postmap_bank6.py --assets "$ASSETS/postmap" \
    --bank "$BANK6"
fi
case "$C0_EXTRA_SOURCES" in
  *level01_psg.asm*)
    set --
    if [ -n "${SMS2MSX_PSG_CAPTURE:-}" ]; then
      set -- "$@" --capture "$SMS2MSX_PSG_CAPTURE"
    fi
    if [ -n "${SMS2MSX_PSG_EFFECT_CAPTURE:-}" ]; then
      set -- "$@" --effects "$SMS2MSX_PSG_EFFECT_CAPTURE"
    fi
    if [ "${SMS2MSX_VIDEO_OUTPUT:-screen4}" = screen5-blit ]; then
      set -- "$@" --title
    fi
    python3 tools/mapper/generate_level01_psg_music.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" "$@" --out "$OUT/psg_music.asm"
    C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/level01_music.asm $OUT/psg_music.asm"
    ;;
  *round_bonus.asm*)
    # Legacy playable profiles do not link the OnEgg or PSG runtimes.
    cat > "$OUT/bonus_legacy.asm" <<'EOF'
SECTION code_compiler
PUBLIC pl_psg_request
pl_psg_request: ret
SECTION bss_compiler
PUBLIC _pl_onegg_jump_modifier
_pl_onegg_jump_modifier: defs 1
EOF
    C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES $OUT/bonus_legacy.asm"
    ;;
esac
case "${SMS2MSX_VIDEO_OUTPUT:-screen4}" in
  screen4) video_option=0 ;;
  screen4-interpolate) video_option=1 ;;
  screen5) video_option=5 ;;
  screen5-blit) video_option=6 ;;
  *) echo "Unsupported video output" >&2; exit 2 ;;
esac
if [ "$PLAYABLE_MAIN" = games/PenguinLand/runtime/level01_playable.asm ]; then
  case "${SMS2MSX_VIDEO_SOUND_RESERVE:-0}" in
    0|1) reserve="${SMS2MSX_VIDEO_SOUND_RESERVE:-0}" ;;
    *) echo "Invalid sound reserve" >&2; exit 2 ;;
  esac
  case "${SMS2MSX_FAST_GAME:-0}:$video_option" in
    0:*) fast_game=0; fast_period=0; adaptive=0 ;;
    1:6) fast_game=1; fast_period=0; adaptive=0 ;;
    2.2:6) fast_game=1; fast_period=5; adaptive=0 ;;
    2.33:6) fast_game=1; fast_period=3; adaptive=0 ;;
    auto:6) fast_game=1; fast_period=0; adaptive=1 ;;
    *) echo "Fast game requires the SCREEN 5 blit profile" >&2; exit 2 ;;
  esac
  printf 'PUBLIC pl_video_option, pl_video_sound_reserve, pl_fast_game, pl_fast_period, pl_adaptive_game\ndefc pl_video_option = %s\ndefc pl_video_sound_reserve = %s\ndefc pl_fast_game = %s\ndefc pl_fast_period = %s\ndefc pl_adaptive_game = %s\n' "$video_option" "$reserve" "$fast_game" "$fast_period" "$adaptive" > "$OUT/video_option.asm"
  case "${SMS2MSX_DEV_EGG_CODE:-0}:$video_option" in
    0:*) dev_egg=0 ;;
    1:6) dev_egg=1 ;;
    *) echo "The development egg code requires SCREEN 5 blit" >&2; exit 2 ;;
  esac
  printf 'PUBLIC pl_dev_egg_code\ndefc pl_dev_egg_code = %s\n' "$dev_egg" >> "$OUT/video_option.asm"
  C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/level01_video.asm games/PenguinLand/runtime/level01_bitmap.asm games/PenguinLand/runtime/level01_bitmap_player.asm $OUT/video_option.asm"
  if [ "$video_option" -ge 5 ]; then
    python3 tools/mapper/generate_level01_bitmap.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
      --asset-b64 "$ROOT/games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64" \
      --postmap "$ASSETS/postmap" --ending "$ASSETS/level01_ending.asm" --out "$OUT/bitmap_tiles.asm"
  else
    printf 'SECTION CODE_1\nPUBLIC pl_bitmap_tiles\npl_bitmap_tiles: defb 0\n' > "$OUT/bitmap_tiles.asm"
  fi
  if [ "$video_option" = 6 ]; then
    python3 tools/mapper/generate_level01_bitmap_player.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
      --terrain "$BANK3" --out "$OUT/bitmap_poses.asm"
  else
    printf 'SECTION code_compiler\nPUBLIC pl_bitmap_pose_rects\npl_bitmap_pose_rects: defb 0\nPUBLIC pl_bitmap_anim_level1, pl_bitmap_anim_level2\npl_bitmap_anim_level1: defb 0\npl_bitmap_anim_level2: defb 0\nSECTION CODE_6\nPUBLIC pl_bitmap_pose_stream\npl_bitmap_pose_stream: defb 0\n' > "$OUT/bitmap_poses.asm"
  fi
  C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES $OUT/bitmap_tiles.asm $OUT/bitmap_poses.asm"
  if [ "$video_option" = 6 ]; then
    python3 tools/mapper/generate_penguinland_title.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
      --out "$OUT/title_assets.asm"
    python3 tools/mapper/generate_penguinland_intro.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
      --out "$OUT/intro_assets.asm"
    python3 tools/mapper/generate_penguinland_campaign.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
      --terrain "$BANK3" --out "$OUT/campaign_assets.asm"
    printf 'PUBLIC pl_round_limit\ndefc pl_round_limit = 50\n' >> "$OUT/video_option.asm"
    python3 tools/mapper/generate_penguinland_finale.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
      --out "$OUT/finale_assets.asm"
    python3 tools/mapper/generate_penguinland_editor.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
      --out "$OUT/editor_assets.asm"
    python3 tools/mapper/generate_penguinland_sound_test.py --sms-rom "$SMS2MSX_ORIGINAL_SMS_ROM" \
      --out "$OUT/sound_test_assets.asm"
    C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES games/PenguinLand/runtime/campaign_progress.asm games/PenguinLand/runtime/sound_test.asm $OUT/sound_test_assets.asm games/PenguinLand/runtime/editor.asm $OUT/editor_assets.asm games/PenguinLand/runtime/campaign_finale.asm $OUT/finale_assets.asm $OUT/campaign_assets.asm games/PenguinLand/runtime/campaign.asm games/PenguinLand/runtime/title.asm $OUT/title_assets.asm games/PenguinLand/runtime/round_intro.asm $OUT/intro_assets.asm"
  else
    printf 'PUBLIC pl_round_limit\ndefc pl_round_limit = 2\n' >> "$OUT/video_option.asm"
    printf 'SECTION code_compiler\nPUBLIC pl_editor_prepare, pl_campaign_load, pl_campaign_palette, pl_campaign_spawns, pl_campaign_bonuses, pl_campaign_anim\npl_editor_prepare: ret\npl_campaign_load: ret\npl_campaign_palette:\npl_campaign_spawns:\npl_campaign_bonuses:\npl_campaign_anim:\n' >> "$OUT/video_option.asm"
    printf 'SECTION code_compiler\nPUBLIC pl_title_start, pl_transition_intro, pl_frontend_trigger, pl_frontend_buttons, pl_demo_sample, pl_finale_start\npl_finale_start: ret\npl_transition_intro: ret\npl_title_start: xor a\npl_frontend_trigger: ret\npl_frontend_buttons: ld l,0\n    ret\npl_demo_sample: ret\n' >> "$OUT/video_option.asm"
  fi
elif [ "$video_option" != 0 ]; then
  echo "Alternate video output requires the native playable profile" >&2; exit 2
elif [ "${PLAYABLE_SAT#*playable_sat.asm}" != "$PLAYABLE_SAT" ]; then
  printf 'SECTION code_compiler\nPUBLIC pl_video_option, pl_bitmap_offer_player\ndefc pl_video_option = 0\npl_bitmap_offer_player: or a\n    ret\n' > "$OUT/video_option.asm"
  C0_EXTRA_SOURCES="$C0_EXTRA_SOURCES $OUT/video_option.asm"
fi
for mapper in $SMS2MSX_PLAYABLE_MAPPERS; do
 case "$mapper" in ASCII8) short=ascii8;; ASCII16) short=ascii16;; *) echo "Unsupported mapper: $mapper" >&2;exit 2;;esac
 rom="$OUT/penguinland_level01_${short}"
 "$Z88DK_HOME/bin/zcc" +msx -subtype=rom "-pragma-define:MAPPER_$mapper" \
  -DPL_MUTABLE_BANKED -DSMS2MSX_BENCH_OUTI8 -DPL_NO_EGG_PUSH $C0_COMPILE_FLAGS -Ca-DSMS2MSX_PNT_BANKED=1 -create-app -m \
  -I"$ASSETS" -I"$ROOT/games/PenguinLand/runtime" -I"$ROOT/src/backend/msx2" -o "$rom" \
  "$PLAYABLE_MAIN" \
  src/core/input_button2.asm \
  src/backend/msx2/vdp.asm src/backend/msx2/vdp_burst.asm \
  $SAT_FALLBACK_SOURCES \
  games/PenguinLand/runtime/world_collision.asm \
  "$ACTOR_SOURCE" \
  $C0_EXTRA_SOURCES $C0_EXTRA_H24 \
  games/PenguinLand/runtime/pnt_dirty_queue.asm \
  $PNT_SOURCES \
  src/backend/msx2/pnt_chunk_upload.asm \
  $BANK_STUBS "$BANK3" $BANK6 $POSTMAP_RUNTIME > "$rom.build.log" 2>&1
 python3 - "$rom.map" "$PLAYABLE_MAIN" <<'PYMAP'
from pathlib import Path
import re,sys
map_path=Path(sys.argv[1])
s=map_path.read_text()
if sys.argv[2].endswith(".asm"):
    native_c_sources = re.findall(r"(?:games/PenguinLand|src/backend/msx2|build/penguinland-playable)/[^ ,]*\.c(?=::|:)", s)
    assert not native_c_sources, f"C sources in native ROM: {sorted(set(native_c_sources))}"
rom = map_path.with_suffix(".rom")
size = rom.stat().st_size
assert 0x20000 <= size <= 0x200000 and size & (size - 1) == 0, f"invalid MegaROM size: {size}"
for payload in map_path.parent.glob(f"{map_path.stem}_BANK_*.bin"):
    bank = int(payload.stem.rsplit("_", 1)[1], 16)
    payload_size = payload.stat().st_size
    assert payload_size <= 0x4000, f"{payload.name} exceeds 16 KiB"
    assert not payload_size or bank * 0x4000 + payload_size <= size, f"{payload.name} missing from ROM"
m=re.search(r'^__CODE_END_head\s*= \$([0-9A-Fa-f]+)',s,re.M)
assert m, 'fixed ROM code head not found'
end=int(m.group(1),16)
assert end<0x5F00, f'fixed ROM code head exceeds conservative limit: 0x{end:04x}'
print('fixed CODE end',hex(end))
def address(symbol):
    match=re.search(rf'^{symbol}\s*= \$([0-9A-Fa-f]+)',s,re.M)
    if not match:
        raise ValueError(f"{map_path}: missing {symbol}")
    return int(match[1],16)

if re.search(r'^pl_progress_end\s*=',s,re.M):
    assert (address('pl_progress_end') & 0xFFFF) <= 0xA000, 'SRAM code overlaps its mapped window'

ram_end=address('__DATA_END_head')
assert ram_end<=0xF000, f'linked data leave too little room for the MSX stack: {ram_end:#06x}'
if re.search(r'^_level_classes\s*=',s,re.M):
    ranges=sorted((address(symbol),size,symbol) for symbol,size in (
        ('_level_world',32*110),('_level_classes',32*110),('_pl_level01_results',48)))
    for (start,size,symbol),(next_start,_,next_symbol) in zip(ranges,ranges[1:]):
        assert start+size<=next_start, f'{symbol} overlaps {next_symbol}'
    assert 0xC000<=ranges[0][0] and ranges[-1][0]+ranges[-1][1]<=ram_end
    print('linked telemetry',hex(address('_pl_level01_results')))
PYMAP
 sha256sum "$rom.rom"
done
