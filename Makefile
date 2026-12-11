SMS2MSX_ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
Z88DK_HOME ?= $(SMS2MSX_ROOT)/.tools/z88dk-2.5
OUT ?= build
CC = $(Z88DK_HOME)/bin/zcc
export PATH := $(Z88DK_HOME)/bin:$(PATH)
export ZCCCFG := $(Z88DK_HOME)/lib/config
CFLAGS = +msx -subtype=rom2 -create-app -I$(SMS2MSX_ROOT)/src/backend/msx2

.PHONY: devlab-check devlab-doctor devlab-setup framework-check all smoke vdp-probe screen5-probe bank-probe mapper-probe band0-probe penguinland-55band-probe validate clean
devlab-check:
	sh devlab/validate-local.sh

devlab-doctor:
	sh devlab/doctor.sh

devlab-setup:
	sh devlab/bootstrap.sh

framework-check:
	sh devlab/validate-framework.sh

all: smoke vdp-probe screen5-probe bank-probe mapper-probe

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

penguinland-55band-probe:
	sh tools/run-penguinland-55band-runtime-probe.sh

validate:
	sh tools/validate-toolchain.sh
	sh tools/run-screen5-probe.sh
	sh tools/run-bank-isolation-probe.sh
	sh tools/run-mapper-probe.sh

clean:
	rm -f $(OUT)/*.rom $(OUT)/*.bin $(OUT)/*.map $(OUT)/*.sym
