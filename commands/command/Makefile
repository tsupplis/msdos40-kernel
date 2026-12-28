# MS-DOS 4.00 - COMMAND.COM Makefile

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

OBJS     = command1.obj command2.obj rucode.obj rdata.obj init.obj iparse.obj \
           uinit.obj tcode.obj tbatch.obj tbatch2.obj tfor.obj tcmd1a.obj dirsort.obj tcmd1b.obj \
           tcmd2a.obj tcmd2b.obj tenv.obj tenv2.obj tmisc1.obj tmisc2.obj tpipe.obj \
           parse2.obj path1.obj path2.obj tucode.obj copy.obj copypr1.obj copypr2.obj \
           cparse.obj tparse.obj tprintf.obj tdata.obj tspc.obj

MSGS     = $(addprefix command.,ctl cl1 cl2 cl3 cl4 cla clb clc cld cle clf)

ASM_INCS = comequ.asm comseg.asm comsw.asm envdata.asm fordata.asm ifequ.asm resmsg.equ \
           tranmsg.asm \
           $(addprefix $(ASMINC)/,arena.inc bpb.inc buffer.inc copyrigh.inc cpmfcb.inc \
           curdir.inc dbcs.sw devsym.inc dirent.inc doscntry.inc dosmac.inc dossym.inc \
           dpb.inc ea.inc error.inc exe.inc filemode.inc find.inc helparg.inc intnat.inc \
           ioctl.inc mi.inc msgdcl.inc msgserv.asm mshalo.asm mult.inc parse.asm pdb.inc \
           psdata.inc setver.inc sf.inc syscall.inc sysmsg.inc sysvar.inc vector.inc \
           version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: command.com

$(MSGS): command.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' command.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ROOT)/common)' -I'$(call dospath,$(ASMINC))' \
	    '$<,$@;' </dev/null

command.com: $(OBJS) command.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @command.lnk
	$(EXE2BIN) command.exe command.com
	rm -f command.exe

clean:
	rm -f $(OBJS) $(MSGS) showhelp.skl showhelp.cl1 command.exe command.com command.map

include $(ROOT)/common/showhelp.mk
tmisc1.obj: showhelp.cl1 $(ASMINC)/appstat.inc
