# MS-DOS 4.00 - GRAPHICS Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  = $(EMU2) $(SDKBIN)/exe2bin.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = graphics.obj grint2fh.obj grpattrn.obj grctrl.obj grcpsd.obj grcolprt.obj \
           grbwprt.obj grinst.obj grparse.obj grparms.obj grload.obj grload2.obj grload3.obj
MSGS     = $(addprefix graphics.,ctl cl1 cl2 cla clb clc)

ASM_INCS = grbwprt.ext grcolprt.ext grcommon.asm grcpsd.ext grctrl.ext grctrl.str grinst.ext \
           grint2fh.ext grload.ext grload2.ext grload3.ext grmsg.equ grparms.ext grparse.ext \
           grpattrn.ext grpattrn.str grshar.str \
           $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           struc.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: graphics.com

$(MSGS): graphics.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' graphics.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

graphics.com: helptest.obj $(OBJS) graphics.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe \
        $(SDKBIN)/exe2bin.exe
	$(LINK) @graphics.lnk
	$(EXE2BIN) graphics.exe graphics.com
	rm -f graphics.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 graphics.exe graphics.com

HELP_TOPIC = GRAPHICS
HELP_SEG = CODE
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
