# MS-DOS 4.00 - GRAFTABL Makefile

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

OBJS     = grtab.obj grtabp.obj grtabsm.obj grtabpar.obj grtabhan.obj grtabus.obj \
           grtabno.obj grtabpo.obj grtabcf.obj grtabml.obj
MSGS     = $(addprefix graftabl.,ctl cl1 cl2 cla)

ASM_INCS = grtabms.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msghan.inc msgserv.asm parse.asm \
           pathmac.inc psdata.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: graftabl.com

$(MSGS): graftabl.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' graftabl.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

graftabl.com: helptest.obj $(OBJS) graftabl.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe \
        $(SDKBIN)/exe2bin.exe
	$(LINK) @graftabl.lnk
	$(EXE2BIN) graftabl.exe graftabl.com
	rm -f graftabl.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 graftabl.exe graftabl.com

HELP_TOPIC = GRAFTABL
HELP_SEG = CSEG
include $(ROOT)/common/helptest.mk
