# MS-DOS 4.00 - SMARTDRV.SYS Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk

ASMINC   ?= $(ROOT)/asminc
export EMU2_DRIVE_D = $(abspath $(ASMINC))
export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  ?= $(EMU2) $(SDKBIN)/exe2bin.exe

.DELETE_ON_ERROR:
.PHONY: all clean

# flush13 (flush13.c + fl13/flmes) is a separate utility, not part of the
# original default target, so it is not built here.

all: smartdrv.sys

smartdrv.obj: smartdrv.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

smartdrv.obj: ab_macro.asm above.asm cmacros.inc devsym.asm mi.asm syscall.asm

smartdrv.exe: smartdrv.obj $(SDKBIN)/link.exe
	$(LINK) 'smartdrv,,smartdrv/M;'

smartdrv.sys: smartdrv.exe $(SDKBIN)/exe2bin.exe
	$(EXE2BIN) smartdrv.exe smartdrv.sys

clean:
	rm -f smartdrv.obj smartdrv.exe smartdrv.sys smartdrv.map
