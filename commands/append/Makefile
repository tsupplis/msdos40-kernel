# MS-DOS 4.00 - APPEND Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = append.obj
MSGS     = $(addprefix append.,ctl cl1 cl2 cla clb)

ASM_INCS = appendp.inc sysmac.lib \
           $(addprefix $(ASMINC)/,appstat.inc copyrigh.inc msgdcl.inc msgserv.asm parse.asm pdb.inc \
           psdata.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: append.exe

$(MSGS): append.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' append.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

append.exe: helptest.obj $(OBJS) $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK) 'append.obj+helptest.obj,append.exe;'

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 append.exe

HELP_TOPIC = APPEND
HELP_SEG = cseg
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
