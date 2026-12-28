# MS-DOS 4.00 - NLSFUNC Makefile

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

OBJS     = nlsfunc.obj nlsparm.obj
MSGS     = $(addprefix nlsfunc.,ctl cl1 cl2 cla)

ASM_INCS = doesmac.inc funcdbcs.inc funcparm.inc msg2nls.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc devsym.inc doscntry.inc msgserv.asm mult.inc \
           parse.asm psdata.inc sf.inc struc.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: nlsfunc.exe

$(MSGS): nlsfunc.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' nlsfunc.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

nlsfunc.exe: helptest.obj $(OBJS) $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK) 'nlsfunc.obj+nlsparm.obj+helptest.obj,nlsfunc.exe;'

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 nlsfunc.exe

HELP_TOPIC = NLSFUNC
HELP_SEG = NLS_INIT_CODE
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
