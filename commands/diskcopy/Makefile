# MS-DOS 4.00 - DISKCOPY Makefile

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

OBJS     = diskcopy.obj dcopysm.obj dcopyp.obj dcopypar.obj copyinit.obj
MSGS     = $(addprefix diskcopy.,ctl cl1 cl2 cla)

ASM_INCS = dcopyms.inc dcpymacr.inc diskcopy.equ \
           $(addprefix $(ASMINC)/,bootform.inc copyrigh.inc msghan.inc msgserv.asm parse.asm \
           pathmac.inc psdata.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: diskcopy.com

$(MSGS): diskcopy.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' diskcopy.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

diskcopy.com: helptest.obj $(OBJS) diskcopy.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe \
        $(SDKBIN)/exe2bin.exe
	$(LINK) @diskcopy.lnk
	$(EXE2BIN) diskcopy.exe diskcopy.com
	rm -f diskcopy.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 diskcopy.exe diskcopy.com

HELP_TOPIC = DISKCOPY
HELP_SEG = CSEG
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
