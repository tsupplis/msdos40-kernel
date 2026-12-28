# MS-DOS 4.00 - RAMDRIVE.SYS Makefile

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

OBJS     = ramdrive.obj messages.obj

all: ramdrive.sys

$(OBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

$(OBJS): ab_macro.inc above.inc devsym.inc dirent.inc emm.inc loadall.inc mi.inc syscall.inc

ramdrive.sys: $(OBJS) ramdrive.lnk $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @ramdrive.lnk
	$(EXE2BIN) ramdrive.exe ramdrive.sys
	rm -f ramdrive.exe

clean:
	rm -f $(OBJS) ramdrive.exe ramdrive.sys ramdrive.map
