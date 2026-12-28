# MS-DOS 4.00 - 5202.CPI Makefile

ROOT     ?= $(CURDIR)/../../..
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

all: 5202.cpi

5202.obj: 5202.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

5202.obj: $(ASMINC)/copyrigh.inc

5202.cpi: 5202.obj $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) '5202;'
	$(EXE2BIN) 5202.exe 5202.cpi
	rm -f 5202.exe

clean:
	rm -f 5202.obj 5202.exe 5202.cpi
