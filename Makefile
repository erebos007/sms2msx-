ROOT ?= /mnt/data/z88dk-install/z88dk
OUT ?= build
CC = $(ROOT)/bin/zcc
export PATH := $(ROOT)/bin:$(PATH)
export ZCCCFG := $(ROOT)/lib/config
CFLAGS = +msx -subtype=rom2 -create-app -Isrc/backend/msx2

.PHONY: all smoke vdp-probe screen5-probe bank-probe mapper-probe band0-probe validate clean
all: smoke vdp-probe screen5-probe bank-probe

smoke:
	mkdir -p $(OUT)
	$(CC) $(CFLAGS) -o $(OUT)/msx2-smoke tests/cpu/msx2_rom_smoke.c

vdp-probe:
	mkdir -p $(OUT)
	$(CC) $(CFLAGS) -o $(OUT)/vdp-probe tests/vdp/v9938_vram_probe.c src/backend/msx2/vdp.c

screen5-probe:
	mkdir -p $(OUT)
	$(CC) $(CFLAGS) -o $(OUT)/v9938-screen5-coord-hmmm tests/vdp/v9938_screen5_coord_hmmm_probe.c src/backend/msx2/vdp.c

bank-probe:
	mkdir -p $(OUT)
	$(CC) $(CFLAGS) -o $(OUT)/v9938-vram-bank-isolation tests/vdp/v9938_vram_bank_isolation_probe.c src/backend/msx2/vdp.c

mapper-probe:
	sh tools/run-mapper-probe.sh

band0-probe:
	sh tools/run-band0-validation.sh

validate:
	sh tools/validate-toolchain.sh
	sh tools/run-screen5-probe.sh
	sh tools/run-bank-isolation-probe.sh

clean:
	rm -f $(OUT)/*.rom $(OUT)/*.bin $(OUT)/*.map $(OUT)/*.sym
