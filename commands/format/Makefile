# MS-DOS 4.00 - FORMAT Makefile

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
CONVERT  = $(EMU2) $(SDKBIN)/convert.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = display.obj forinit.obj forlabel.obj format.obj forproc.obj msfor.obj forexec.obj
MSGS     = $(addprefix format.,ctl cl1 cl2 cla clb clc)

ASM_INCS = filesize.inc forchng.inc forequ.inc formacro.inc formsg.inc forparse.inc \
           forswtch.inc \
           $(addprefix $(ASMINC)/,boot11.inc bootform.inc bpb.inc copyrigh.inc cpmfcb.inc \
           curdir.inc dirent.inc dosmac.inc dpb.inc error.inc ioctl.inc msgserv.asm \
           parse.asm pdb.inc psdata.inc syscall.inc sysmsg.inc sysvar.inc version.inc \
           versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: format.com

# The boot sector build publishes both boot.cl1 and boot.inc.
boot.cl1: $(BOOTDIR)/boot.cl1
	cp $< $@

$(MSGS): format.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' format.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. $(BOOTINC) -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

msfor.obj: BOOTINC = -I'D:\'
msfor.obj: boot.cl1 $(BOOTDIR)/boot.inc

format.com: helptest.obj $(OBJS) format.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe \
        $(SDKBIN)/convert.exe
	$(LINK) @format.lnk
	$(CONVERT) format.exe
	rm -f format.exe

clean:
	rm -f $(OBJS) boot.cl1 helptest.obj $(MSGS) showhelp.skl showhelp.cl1 format.exe format.com \
	      format.map

HELP_TOPIC = FORMAT
HELP_SEG = code
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
