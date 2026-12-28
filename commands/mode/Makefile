# MS-DOS 4.00 - MODE Makefile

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

OBJS     = main.obj scrntab.obj modescrn.obj rescode.obj modecom.obj modeprin.obj \
           modevid.obj modeleng.obj modeecho.obj modecp.obj display.obj typamat.obj \
           invoke.obj parshell.obj modepars.obj modemes.obj
MSGS     = $(addprefix mode.,ctl cl1 cl2 cla clb)

ASM_INCS = common.stc modecpeq.inc modecpms.inc modecpro.inc modedefs.inc modequat.inc \
           modesubs.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           struc.inc sysmsg.inc version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: mode.com

$(MSGS): mode.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' mode.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

mode.com: helptest.obj $(OBJS) mode.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @mode.lnk
	$(EXE2BIN) mode.exe mode.com
	rm -f mode.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 mode.exe mode.com mode.map

HELP_TOPIC = MODE
HELP_SEG = PRINTF_CODE
include $(ROOT)/common/helptest.mk
