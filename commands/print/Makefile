# MS-DOS 4.00 - PRINT Makefile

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

OBJS     = print_r.obj print_rm.obj print_t.obj print_tm.obj
MSGS     = $(addprefix print.,ctl cl1 cl2 cla clb clc cld)

ASM_INCS = pridefs.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc devsym.inc dpl.asm ea.inc error.inc find.inc \
           mi.inc msgserv.asm parse.asm pdb.inc psdata.inc syscall.inc sysmsg.inc sysvar.inc \
           version.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: print.com

$(MSGS): print.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' print.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

print.com: helptest.obj $(OBJS) print.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/convert.exe
	$(LINK) @print.lnk
	$(CONVERT) print.exe
	rm -f print.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 print.exe print.com print.map

HELP_TOPIC = PRINT
HELP_SEG = Code
include $(ROOT)/common/helptest.mk
