# MS-DOS 4.00 - SYS Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages
BOOTDIR  ?= $(ROOT)/boot

export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_D = $(abspath $(BOOTDIR))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  = $(EMU2) $(SDKBIN)/exe2bin.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = sys1.obj sys2.obj syssr.obj
MSGS     = $(addprefix sys.,ctl cl1 cl2 cla clb clc cld)

ASM_INCS = syshdr.inc \
           $(addprefix $(ASMINC)/,arena.inc bootform.inc bpb.inc buffer.inc copyrigh.inc \
           cpmfcb.inc curdir.inc dbcs.sw dirent.inc dosmac.inc dossym.inc dpb.inc error.inc \
           exe.inc filemode.inc find.inc intnat.inc ioctl.inc mi.inc msgdcl.inc msgserv.asm \
           mult.inc parse.asm pathmac.inc pdb.inc psdata.inc sf.inc syscall.inc sysmsg.inc \
           sysvar.inc vector.inc version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: sys.com

$(MSGS): sys.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' sys.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. $(BOOTINC) -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

sys1.obj: BOOTINC = -I'D:\'
sys1.obj: $(BOOTDIR)/boot.inc

# SYSSR must be the final CODE contribution. SYS rounds its Data_Space
# label up to a paragraph to locate DATA at startup.
sys.com: helptest.obj $(OBJS) sys.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @sys.lnk
	$(EXE2BIN) sys.exe sys.com
	rm -f sys.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 sys.exe sys.com sys.map

HELP_TOPIC = SYS
HELP_SEG = CODE
include $(ROOT)/common/helptest.mk
