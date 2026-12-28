# MS-DOS 4.00 - DEBUG Makefile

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

OBJS     = debug.obj debcom1.obj debcom2.obj debcom3.obj debasm.obj debuasm.obj \
           deberr.obj debconst.obj debmes.obj debems.obj debdata.obj
MSGS     = $(addprefix debug.,ctl cl1 cl2 cla clb clc cld)

ASM_INCS = debequ.asm sysver.inc \
           $(addprefix $(ASMINC)/,arena.inc bpb.inc buffer.inc copyrigh.inc cpmfcb.inc \
           curdir.inc dbcs.sw devsym.inc dirent.inc dosmac.inc dossym.inc dpb.inc dpl.asm \
           error.inc exe.inc filemode.inc find.inc intnat.inc mi.inc msgdcl.inc msgserv.asm \
           mult.inc pdb.inc sf.inc syscall.inc sysmsg.inc sysvar.inc vector.inc version.inc \
           versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: debug.com

$(MSGS): debug.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' debug.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

debug.com: helptest.obj $(OBJS) debug.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/convert.exe
	$(LINK) @debug.lnk
	$(CONVERT) debug.exe
	rm -f debug.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 debug.exe debug.com

HELP_TOPIC = DEBUG
HELP_SEG = CODE
HELP_FLAGS = -Dhelpalone
include $(ROOT)/common/helptest.mk
