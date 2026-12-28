# MS-DOS 4.00 - KEYBOARD.SYS Makefile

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

OBJS     = kdfnow.obj kdfsp.obj kdfpo.obj kdffr120.obj kdffr189.obj kdfdk.obj \
           kdfsg.obj kdfge.obj kdfit141.obj kdfit142.obj kdfuk166.obj kdfuk168.obj \
           kdfsf.obj kdfbe.obj kdfnl.obj kdfno.obj kdfcf.obj kdfsv.obj kdfla.obj \
           kdfeof.obj

all: keyboard.sys

$(OBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

$(OBJS): keybmac.inc keybshar.inc

$(filter-out kdfnow.obj kdfeof.obj,$(OBJS)): $(ASMINC)/postequ.inc
kdfeof.obj: $(ASMINC)/copyrigh.inc

keyboard.sys: $(OBJS) keyboard.lnk $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @keyboard.lnk
	$(EXE2BIN) keyboard.exe keyboard.sys
	rm -f keyboard.exe

clean:
	rm -f $(OBJS) keyboard.exe keyboard.sys
