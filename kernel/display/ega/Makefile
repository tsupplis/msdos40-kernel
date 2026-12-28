# MS-DOS 4.00 - EGA.CPI Makefile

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

OBJS     = cpi-head.obj 437-cpi.obj 850-cpi.obj 860-cpi.obj 863-cpi.obj 865-cpi.obj copyrigh.obj

all: ega.cpi

$(OBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

$(OBJS): $(ASMINC)/copyrigh.inc \
        $(foreach cp,437 850 860 863 865,$(addprefix $(cp)-,8x8.asm 8x14.asm 8x16.asm))

ega.cpi: $(OBJS) ega.lnk $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @ega.lnk
	$(EXE2BIN) cpi-head.exe ega.cpi
	rm -f cpi-head.exe

clean:
	rm -f $(OBJS) cpi-head.exe ega.cpi
