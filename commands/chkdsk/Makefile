# MS-DOS 4.00 - CHKDSK Makefile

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

OBJS     = chkdsk1.obj chkdsk2.obj chkproc.obj chkproc2.obj chkprmt.obj chkdisk.obj \
           chkfat.obj chkinit.obj chkdisp.obj
MSGS     = $(addprefix chkdsk.,ctl cl1 cl2 cla clb clc cld)

ASM_INCS = chkchng.inc chkdata.inc chkequ.inc chkmacro.inc chkmsg.inc chkparse.inc \
           chkseg.inc pathmac.inc \
           $(addprefix $(ASMINC)/,arena.inc bpb.inc buffer.inc copyrigh.inc cpmfcb.inc \
           curdir.inc dbcs.sw dirent.inc dosmac.inc dossym.inc dpb.inc error.inc exe.inc \
           filemode.inc find.inc intnat.inc ioctl.inc mi.inc msgdcl.inc msgserv.asm mult.inc \
           parse.asm pdb.inc psdata.inc sf.inc syscall.inc sysmsg.inc sysvar.inc vector.inc \
           version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: chkdsk.com

$(MSGS): chkdsk.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' chkdsk.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

chkdsk.com: helptest.obj $(OBJS) chkdsk.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe \
        $(SDKBIN)/convert.exe
	$(LINK) @chkdsk.lnk
	$(CONVERT) chkdsk.exe
	rm -f chkdsk.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 chkdsk.exe chkdsk.com \
	      chkdsk.map

HELP_TOPIC = CHKDSK
HELP_SEG = CODE
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
