# MS-DOS 4.00 - RECOVER Makefile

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

CONVERT  = $(EMU2) $(SDKBIN)/convert.exe

OBJS     = recdisp.obj recinit.obj recproc.obj recover.obj
MSGS     = $(addprefix recover.,ctl cl1 cl2 cla)

ASM_INCS = pathmac.inc recchng.inc recdata.inc recequ.inc recmacro.inc recmsg.inc \
           recparse.inc recseg.inc \
           $(addprefix $(ASMINC)/,arena.inc bpb.inc buffer.inc copyrigh.inc cpmfcb.inc \
           curdir.inc dbcs.sw dirent.inc dosmac.inc dossym.inc dpb.inc error.inc exe.inc \
           filemode.inc find.inc intnat.inc mi.inc msgdcl.inc msgserv.asm mult.inc parse.asm \
           pdb.inc psdata.inc sf.inc syscall.inc sysmsg.inc sysvar.inc vector.inc \
           version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: recover.com

$(MSGS): recover.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' recover.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

recover.com: helptest.obj $(OBJS) recover.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe \
        $(SDKBIN)/convert.exe
	$(LINK) @recover.lnk
	$(CONVERT) recover.exe
	rm -f recover.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 recover.exe recover.com \
	      recover.map

HELP_TOPIC = RECOVER
HELP_SEG = code
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
