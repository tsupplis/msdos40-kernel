# MS-DOS 4.00 - FASTOPEN Makefile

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

OBJS     = fastopen.obj fastseek.obj fastinit.obj fastp.obj fastsm.obj
MSGS     = $(addprefix fastopen.,ctl cl1 cl2 cla)

ASM_INCS = fastsegs.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc dirent.inc dosmac.inc fastopen.inc \
           filemode.inc msgdcl.inc msgserv.asm mult.inc parse.asm psdata.inc syscall.inc \
           sysmsg.inc vector.inc version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: fastopen.exe

$(MSGS): fastopen.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' fastopen.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

fastopen.exe: helptest.obj $(OBJS) fastopen.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK) @fastopen.lnk

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 fastopen.exe fastopen.map

HELP_TOPIC = FASTOPEN
HELP_SEG = CSEG_INIT
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
