# MS-DOS 4.00 - ANSI.SYS Makefile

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
BUILDMSG ?= $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

.DELETE_ON_ERROR:
.NOTPARALLEL:
.PHONY: all clean

OBJS     = ansi.obj ioctl.obj ansiinit.obj parser.obj
MSGS     = $(addprefix ansi.,ctl cl1 cl2 cla)

all: ansi.sys

$(MSGS): ansi.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) 'E:\$(COUNTRY)' ansi.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

$(OBJS): ansi.inc ansivid.inc \
        $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm mult.inc parse.asm psdata.inc struc.inc sysmsg.inc vector.inc versiona.inc)

ansi.sys: $(OBJS) ansi.lnk $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @ansi.lnk
	$(EXE2BIN) ansi.exe ansi.sys
	rm -f ansi.exe

clean:
	rm -f $(OBJS) $(MSGS) ansi.exe ansi.sys ansi.map
