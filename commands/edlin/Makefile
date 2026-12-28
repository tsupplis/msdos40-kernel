# MS-DOS 4.00 - EDLIN Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
CONVERT  = $(EMU2) $(SDKBIN)/convert.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = edlin.obj edlcmd1.obj edlcmd2.obj edlmes.obj edlparse.obj
MSGS     = $(addprefix edlin.,ctl cl1 cl2 cla clb clc)

ASM_INCS = edlequ.asm edlstdsw.inc \
           $(addprefix $(ASMINC)/,arena.inc bpb.inc buffer.inc copyrigh.inc cpmfcb.inc \
           curdir.inc dbcs.sw dirent.inc dosmac.inc dossym.inc dpb.inc error.inc exe.inc \
           filemode.inc find.inc intnat.inc mi.inc msgdcl.inc msgserv.asm mult.inc parse.asm \
           pdb.inc psdata.inc sf.inc syscall.inc sysmsg.inc sysvar.inc vector.inc \
           version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: edlin.com

$(MSGS): edlin.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' edlin.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

edlin.com: helptest.obj $(OBJS) edlin.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/convert.exe
	$(LINK) @edlin.lnk
	$(CONVERT) edlin.exe
	rm -f edlin.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 edlin.exe edlin.com

HELP_TOPIC = EDLIN
HELP_SEG = CODE
include $(ROOT)/common/helptest.mk
