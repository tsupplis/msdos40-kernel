# MS-DOS 4.00 - FIND Makefile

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

OBJS     = find.obj findmes.obj
MSGS     = $(addprefix find.,ctl cl1 cl2 cla)

ASM_INCS = find.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           syscall.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: find.exe

$(MSGS): find.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' find.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

find.exe: helptest.obj $(OBJS) $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK) 'find.obj+findmes.obj+helptest.obj,find.exe;'

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 find.exe

HELP_TOPIC = FIND
HELP_SEG = code
include $(ROOT)/common/helptest.mk
