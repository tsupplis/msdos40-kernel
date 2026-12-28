# MS-DOS 4.00 - COMP Makefile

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

OBJS     = comp1.obj comppar.obj compp.obj compsm.obj comp2.obj
MSGS     = $(addprefix comp.,ctl cl1 cl2 cla)

ASM_INCS = compeq.inc compms.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msghan.inc msgserv.asm parse.asm \
           psdata.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: comp.com

$(MSGS): comp.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' comp.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

comp.com: helptest.obj $(OBJS) comp.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @comp.lnk
	$(EXE2BIN) comp.exe comp.com
	rm -f comp.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 comp.exe comp.com comp.map

HELP_TOPIC = COMP
HELP_SEG = CSEG
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
