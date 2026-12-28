# MS-DOS 4.00 - EXE2BIN Makefile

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

OBJS     = display.obj e2binit.obj
MSGS     = $(addprefix exe2bin.,ctl cl1 cl2 cla clb)

ASM_INCS = e2bequ.inc e2bmacro.inc e2bparse.inc e2btable.inc \
           $(addprefix $(ASMINC)/,arena.inc bpb.inc buffer.inc copyrigh.inc cpmfcb.inc \
           curdir.inc dbcs.sw dirent.inc dosmac.inc dossym.inc dpb.inc error.inc exe.inc \
           filemode.inc find.inc intnat.inc mi.inc msgserv.asm mult.inc parse.asm pdb.inc \
           psdata.inc sf.inc syscall.inc sysmsg.inc sysvar.inc vector.inc version.inc \
           versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: exe2bin.exe

$(MSGS): exe2bin.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' exe2bin.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

exe2bin.exe: helptest.obj $(OBJS) exe2bin.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK) @exe2bin.lnk

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 exe2bin.exe exe2bin.map

HELP_TOPIC = EXE2BIN
HELP_SEG = CODE
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
