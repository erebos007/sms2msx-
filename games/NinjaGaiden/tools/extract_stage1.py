#!/usr/bin/env python3
"""
Extracteur reproductible des assets du Stage 1 de Ninja Gaiden (SMS -> MSX2 SCREEN 5).
Lit directement les sources ASM désassemblées (banque00.asm, banque01.asm, banque04.asm,
banque08.asm, banque13.asm) et produit les tables binaires et ASM prêtes pour z88dk-z80asm.

Usage :
    python3 extract_stage1.py --src /chemin/vers/ninja_gaiden_desasm/src --out games/NinjaGaiden/assets
"""
import argparse
import os
import re
import json


def load_bank_bytes(src_dir: str, bank_idx: int) -> dict[int, int]:
    fn = f"banque{bank_idx:02d}.asm"
    path = os.path.join(src_dir, fn)
    mem: dict[int, int] = {}
    cur_addr = None
    rx_db_addr = re.compile(r'^\s*db\s+(.+?);\s*\$([0-9A-Fa-f]{4})')
    rx_db_str = re.compile(r'^\s*db\s+"([^"]*)"\s*(?:;.*)?$')
    rx_ds = re.compile(r'^\s*ds\s+\$([0-9A-Fa-f]+)\s*,\s*\$([0-9A-Fa-f]+)')
    rx_org = re.compile(r'^\s*org\s+\$([0-9A-Fa-f]{4})')
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            m_org = rx_org.match(line)
            if m_org:
                cur_addr = int(m_org.group(1), 16)
                continue
            m = rx_db_addr.match(line)
            if m:
                cur_addr = int(m.group(2), 16)
                for tok in m.group(1).split(","):
                    tok = tok.strip()
                    if tok.startswith("$"):
                        mem[cur_addr] = int(tok[1:], 16)
                        cur_addr += 1
                continue
            m_ds = rx_ds.match(line)
            if m_ds and cur_addr is not None:
                cnt = int(m_ds.group(1), 16)
                val = int(m_ds.group(2), 16)
                for _ in range(cnt):
                    mem[cur_addr] = val
                    cur_addr += 1
                continue
            m_str = rx_db_str.match(line)
            if m_str and cur_addr is not None:
                for ch in m_str.group(1):
                    mem[cur_addr] = ord(ch)
                    cur_addr += 1
    return mem


def rd16(mem: dict[int, int], addr: int) -> int:
    return mem[addr] | (mem[addr + 1] << 8)


def decode_gfx_stream(bank_mem: dict[int, int], src_addr: int) -> bytes:
    """Décode un flux compressé SMS (Gfx_LoadStream / Gfx_DecodeOp)."""
    length = rd16(bank_mem, src_addr)
    end_addr = src_addr + 2 + length
    hl = src_addr + 2
    window = bytearray(0x800)
    wpos = 0
    out = bytearray()

    def put_win(val: int) -> None:
        nonlocal wpos
        window[wpos] = val
        wpos = (wpos + 1) & 0x7FF

    while hl < end_addr:
        op = bank_mem[hl]
        hl += 1
        if (op & 0x80) == 0:
            b2 = bank_mem[hl]
            hl += 1
            dist = (op << 4) | (b2 >> 4)
            count = (b2 & 0x0F) + 2
            src_pos = (wpos - dist) & 0x7FF
            tmp = bytearray()
            for _ in range(count):
                val = window[src_pos]
                out.append(val)
                tmp.append(val)
                src_pos = (src_pos + 1) & 0x7FF
            for val in tmp:
                put_win(val)
        elif (op & 0x40) == 0:
            count = (op & 0x3F) + 1
            for _ in range(count):
                val = bank_mem[hl]
                hl += 1
                out.append(val)
                put_win(val)
        else:
            if op & 0x20:
                hi = op & 0x07
                lo = bank_mem[hl]
                hl += 1
                repeats = ((hi << 8) | lo) + 2
            else:
                repeats = (op & 0x07) + 2
            pat_len = ((op >> 3) & 0x03) + 1
            pat = [bank_mem[hl + i] for i in range(pat_len)]
            hl += pat_len
            for _ in range(repeats):
                for val in pat:
                    out.append(val)
                    put_win(val)
    return bytes(out)


def sms_to_v9938_palette(sms_colors: list[int]) -> bytes:
    """Convertit 16 couleurs SMS (00BBGGRR) en 32 octets V9938 (RB: 0RRR0BBB, G: 00000GGG)."""
    lut = (0, 2, 5, 7)
    out = bytearray()
    for c in sms_colors:
        r = lut[c & 0x03]
        g = lut[(c >> 2) & 0x03]
        b = lut[(c >> 4) & 0x03]
        out.append((r << 4) | b)
        out.append(g)
    return bytes(out)


def sms_tile_to_screen5(vram: bytearray, vram_addr: int) -> bytes:
    """Convertit une tuile SMS 8x8 planaire (32 octets) en SCREEN 5 (32 octets, 2 pixels/octet, gauche=nibble haut)."""
    out = bytearray(32)
    for y in range(8):
        p0 = vram[vram_addr + y * 4 + 0]
        p1 = vram[vram_addr + y * 4 + 1]
        p2 = vram[vram_addr + y * 4 + 2]
        p3 = vram[vram_addr + y * 4 + 3]
        row = []
        for x in range(8):
            bit = 7 - x
            px = (
                ((p0 >> bit) & 1)
                | (((p1 >> bit) & 1) << 1)
                | (((p2 >> bit) & 1) << 2)
                | (((p3 >> bit) & 1) << 3)
            )
            row.append(px)
        for pair in range(4):
            out[y * 4 + pair] = (row[pair * 2] << 4) | row[pair * 2 + 1]
    return bytes(out)


def write_asm_bytes(path: str, section: str, label: str, data: bytes) -> None:
    lines = [
        f"; Généré automatiquement par extract_stage1.py ({len(data)} octets)",
        f"SECTION {section}",
        f"PUBLIC {label}",
        f"{label}:",
    ]
    for i in range(0, len(data), 16):
        chunk = data[i : i + 16]
        lines.append("    defb " + ",".join(f"${b:02X}" for b in chunk))
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True, help="Dossier ninja_gaiden_desasm/src")
    ap.add_argument("--out", required=True, help="Dossier de sortie des assets")
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)

    b0 = load_bank_bytes(args.src, 0)
    b1 = load_bank_bytes(args.src, 1)
    b4 = load_bank_bytes(args.src, 4)
    b8 = load_bank_bytes(args.src, 8)
    b13 = load_bank_bytes(args.src, 13)
    banks = {0: b0, 1: b1, 4: b4, 8: b8, 13: b13}

    bg_pal_sms = [b0[0x1C29 + i] for i in range(16)]
    sp_pal_sms = [b0[0x1C39 + i] for i in range(16)]
    bg_pal_v9938 = sms_to_v9938_palette(bg_pal_sms)
    write_asm_bytes(os.path.join(args.out, "stage1_palette.asm"), "rodata_compiler", "ng_stage1_palette", bg_pal_v9938)

    vram = bytearray(0x4000)
    for bnk, vaddr, saddr in [(8, 0x0180, 0x86E7), (8, 0x3380, 0x8CD1), (13, 0x2020, 0x8000)]:
        dec = decode_gfx_stream(banks[bnk], saddr)
        vram[vaddr : vaddr + len(dec)] = dec

    tiles_s5 = bytearray()
    for tid in range(128):
        tiles_s5.extend(sms_tile_to_screen5(vram, 0x2000 + tid * 32))
    write_asm_bytes(os.path.join(args.out, "stage1_tiles_s5.asm"), "PAGE_1", "ng_stage1_tiles_s5", bytes(tiles_s5))

    mt_data = bytes(b4[0x8104 + i] for i in range(75 * 4))
    write_asm_bytes(os.path.join(args.out, "stage1_metatiles.asm"), "rodata_compiler", "ng_stage1_metatiles", mt_data)

    act2_ptrs = [rd16(b4, 0x80D4 + 2 * i) for i in range(23)]
    act3_ptrs = [rd16(b4, 0x8102)]
    unique_ptrs = sorted(set(act2_ptrs + act3_ptrs))
    ptr_to_idx = {p: idx for idx, p in enumerate(unique_ptrs)}

    screens_blob = bytearray()
    for p in unique_ptrs:
        screens_blob.extend(b4[p + i] for i in range(16 * 11))
    act2_order = bytes(ptr_to_idx[p] for p in act2_ptrs)
    act3_order = bytes(ptr_to_idx[p] for p in act3_ptrs)

    write_asm_bytes(os.path.join(args.out, "stage1_screens.asm"), "PAGE_1", "ng_stage1_screens", bytes(screens_blob))
    write_asm_bytes(os.path.join(args.out, "stage1_act2_order.asm"), "rodata_compiler", "ng_stage1_act2_order", act2_order)
    write_asm_bytes(os.path.join(args.out, "stage1_act3_order.asm"), "rodata_compiler", "ng_stage1_act3_order", act3_order)

    col_data = bytes(b4[0x8000 + i] for i in range(120))
    write_asm_bytes(os.path.join(args.out, "stage1_collision.asm"), "rodata_compiler", "ng_stage1_collision", col_data)

    # 6. HUD nametable (64 octets = 32x2 tuiles depuis banque 1 dat_528C, indices $9C..$BF -> 0..35)
    hud_map = bytes((b1[0x528C + i] - 0x9C) & 0xFF for i in range(64))
    write_asm_bytes(os.path.join(args.out, "stage1_hud.asm"), "rodata_compiler", "ng_stage1_hud_map", hud_map)

    # 7. Tuiles HUD (36 tuiles depuis VRAM $3380..$37FF -> 1152 octets SCREEN 5)
    hud_tiles_s5 = bytearray()
    for tid in range(36):
        hud_tiles_s5.extend(sms_tile_to_screen5(vram, 0x3380 + tid * 32))
    write_asm_bytes(os.path.join(args.out, "stage1_hud_tiles_s5.asm"), "PAGE_1", "ng_stage1_hud_tiles_s5", bytes(hud_tiles_s5))

    # 8. Tuiles Sprites communs / Ryu (80 tuiles depuis VRAM $0180..$0B7F -> 2560 octets SCREEN 5)
    ryu_tiles_s5 = bytearray()
    for tid in range(80):
        ryu_tiles_s5.extend(sms_tile_to_screen5(vram, 0x0180 + tid * 32))
    write_asm_bytes(os.path.join(args.out, "stage1_ryu_tiles_s5.asm"), "PAGE_2", "ng_stage1_ryu_tiles_s5", bytes(ryu_tiles_s5))

    manifest = {
        "stage": 1,
        "acts": [2, 3],
        "unique_screens": len(unique_ptrs),
        "act2_screens": len(act2_ptrs),
        "act3_screens": len(act3_ptrs),
        "metatiles": 75,
        "tiles_s5_bytes": len(tiles_s5),
        "collision_bytes": len(col_data),
        "prio_threshold": 0x6E,
        "bg_pal_sms": [f"${c:02X}" for c in bg_pal_sms],
        "sp_pal_sms": [f"${c:02X}" for c in sp_pal_sms],
    }
    with open(os.path.join(args.out, "stage1_manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)
    print(f"Extraction terminée : {len(unique_ptrs)} écrans uniques, {len(tiles_s5)} octets de tuiles S5, 75 métatuiles.")


if __name__ == "__main__":
    main()
