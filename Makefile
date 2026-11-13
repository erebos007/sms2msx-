ROOT ?= /mnt/data/z88dk-install/z88dk
OUT ?= build
CC = $(ROOT)/bin/zcc
export PATH := $(ROOT)/bin:$(PATH)
export ZCCCFG := $(ROOT)/lib/config
CFLAGS = +msx -subtype=rom2 -create-app -Isrc/backend/msx2

.PHONY: all smoke vdp-probe clean
all: smoke vdp-probe

smoke:
	mkdir -p $(OUT)
	$(CC) $(CFLAGS) -o $(OUT)/msx2-smoke tests/cpu/msx2_rom_smoke.c

vdp-probe:
	mkdir -p $(OUT)
	$(CC) $(CFLAGS) -o $(OUT)/vdp-probe tests/vdp/v9938_vram_probe.c src/backend/msx2/vdp.c

clean:
	rm -f $(OUT)/*

