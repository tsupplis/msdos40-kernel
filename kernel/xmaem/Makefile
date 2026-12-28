# MS-DOS 4.00 - XMAEM.SYS Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
MSGDIR   ?= $(ROOT)/messages

ASMINC   ?= $(ROOT)/asminc
export EMU2_DRIVE_D = $(abspath $(ASMINC))
export EMU2_DRIVE_E = $(abspath $(MSGDIR))
export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  ?= $(EMU2) $(SDKBIN)/exe2bin.exe
NOSRVBLD ?= $(EMU2) $(SDKBIN)/nosrvbld.exe

COUNTRY  ?= usa-ms

.DELETE_ON_ERROR:
.PHONY: all clean

OBJS     = indeini.obj indeexc.obj indeemu.obj indexma.obj indedma.obj indei15.obj \
           indeidt.obj indegdt.obj indemsg.obj indepat.obj

all: xmaem.sys

xmaem.cl1: xmaem.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/nosrvbld.exe
	$(NOSRVBLD) xmaem.skl 'E:\$(COUNTRY).msg' > /dev/null

$(OBJS): %.obj: %.asm xmaem.cl1 $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

$(OBJS): indeacc.inc indedat.inc indedes.mac indeins.mac indemsus.inc indeovp.mac \
        $(ASMINC)/copyrigh.inc

# the link writes the finished driver directly (no exe2bin step)
xmaem.sys: $(OBJS) xmaem.lnk $(SDKBIN)/link.exe
	$(LINK) @xmaem.lnk

clean:
	rm -f $(OBJS) xmaem.cl1 xmaem.sys
