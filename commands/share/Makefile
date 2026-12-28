# MS-DOS 4.00 - SHARE Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
COMMON   ?= $(ROOT)/common
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_D = $(abspath $(COMMON))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = gshare.obj gshare2.obj sharesr.obj sharelnk.obj
COMMON_PREREQS = $(COMMON)/nibdos.obj $(COMMON)/const2.obj $(COMMON)/msdata.obj $(COMMON)/msdosme.obj
MSGS     = $(addprefix share.,ctl cl1 cl2 cla)

ASM_INCS = sharehdr.inc \
           $(addprefix $(ASMINC)/,arena.inc bpb.inc buffer.inc bugtyp.asm copyrigh.inc \
           cpmfcb.inc curdir.inc dbcs.sw devsym.inc dirent.inc dosmac.inc dosseg.asm \
           dossym.inc dpb.inc dpl.asm error.inc exe.inc filemode.inc find.inc intnat.inc \
           mft.inc mi.inc msgdcl.inc msgserv.asm mult.inc parse.asm pdb.inc psdata.inc \
           sf.inc syscall.inc sysmsg.inc sysvar.inc vector.inc version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: share.exe

$(MSGS): share.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' share.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

gshare2.obj: $(ASMINC)/jshare.inc

share.exe: helptest.obj $(OBJS) share.lnk $(COMMON_PREREQS) $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK) @share.lnk

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 share.exe share.map

HELP_TOPIC = SHARE
HELP_SEG = Share
HELP_CLASS = -Dshareclass
include $(ROOT)/common/helptest.mk
