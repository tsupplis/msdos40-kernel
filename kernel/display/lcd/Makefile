# MS-DOS 4.00 - LCD.CPI Makefile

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

OBJS     = font-r3.obj 437-cpi.obj 850-cpi.obj 860-cpi.obj 863-cpi.obj 865-cpi.obj copyrigh.obj

all: lcd.cpi

$(OBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

$(OBJS): $(ASMINC)/copyrigh.inc

lcd.cpi: $(OBJS) lcd.lnk $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @lcd.lnk
	$(EXE2BIN) font-r3.exe lcd.cpi
	rm -f font-r3.exe

clean:
	rm -f $(OBJS) font-r3.exe lcd.cpi
