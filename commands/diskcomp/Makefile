# MS-DOS 4.00 - DISKCOMP Makefile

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

OBJS     = diskcomp.obj dcompsm.obj dcompp.obj dcomppar.obj compinit.obj
MSGS     = $(addprefix diskcomp.,ctl cl1 cl2 cla)

ASM_INCS = dcmpmacr.inc dcompms.inc diskcomp.equ \
           $(addprefix $(ASMINC)/,bootform.inc copyrigh.inc msgdcl.inc msghan.inc \
           msgserv.asm parse.asm pathmac.inc psdata.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: diskcomp.com

$(MSGS): diskcomp.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' diskcomp.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

diskcomp.com: helptest.obj $(OBJS) diskcomp.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe \
        $(SDKBIN)/exe2bin.exe
	$(LINK) @diskcomp.lnk
	$(EXE2BIN) diskcomp.exe diskcomp.com
	rm -f diskcomp.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 diskcomp.exe diskcomp.com

HELP_TOPIC = DISKCOMP
HELP_SEG = CSEG
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
