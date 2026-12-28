# MS-DOS 4.00 - KEYB Makefile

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

OBJS     = keyb.obj parser.obj keybcmd.obj keybtbbl.obj commsubs.obj keybi2f.obj \
           keybi48.obj keybcpsd.obj keybi9.obj keybi9c.obj
MSGS     = $(addprefix keyb.,ctl cl1 cl2 cla)

ASM_INCS = commsubs.inc keybcmd.inc keybcpsd.inc keybdcl.inc keybequ.inc keybi2f.inc \
           keybi48.inc keybi9.inc keybi9c.inc keybmac.inc keybshar.inc keybsys.inc \
           keybtbbl.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc dseg.inc msgdcl.inc msgserv.asm parse.asm \
           postequ.inc psdata.inc struc.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: keyb.com

$(MSGS): keyb.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' keyb.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

keyb.com: helptest.obj $(OBJS) keyb.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @keyb.lnk
	$(EXE2BIN) keyb.exe keyb.com
	rm -f keyb.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 keyb.exe keyb.com

HELP_TOPIC = KEYB
HELP_SEG = CODE
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
