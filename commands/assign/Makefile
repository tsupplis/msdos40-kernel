# MS-DOS 4.00 - ASSIGN Makefile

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

OBJS     = assgmain.obj assgparm.obj
MSGS     = $(addprefix assign.,ctl cl1 cl2 cla)

ASM_INCS = assgmsg.inc assgparm.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc curdir.inc msgdcl.inc msgserv.asm mult.inc \
           parse.asm pdb.inc psdata.inc sysmsg.inc sysvar.inc version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: assign.com

$(MSGS): assign.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' assign.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

assign.com: helptest.obj $(OBJS) $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) 'assgmain.obj+assgparm.obj+helptest.obj,assign.exe;'
	$(EXE2BIN) assign.exe assign.com
	rm -f assign.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 assign.exe assign.com

HELP_TOPIC = ASSIGN
HELP_SEG = code
include $(ROOT)/common/helptest.mk
