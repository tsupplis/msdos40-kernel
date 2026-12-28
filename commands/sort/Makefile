# MS-DOS 4.00 - SORT Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
EXEFIX   = $(EMU2) $(SDKBIN)/exefix.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = sort.obj sortmes.obj
MSGS     = $(addprefix sort.,ctl cl1 cl2 cla)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           syscall.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: sort.exe

$(MSGS): sort.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' sort.skl > /dev/null

sort.obj: sort.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' 'sort.asm,sort.obj;' </dev/null

sortmes.obj: sortmes.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' 'sortmes.asm,sortmes.obj;' </dev/null

sort.exe: helptest.obj $(OBJS) $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exefix.exe
	$(LINK) 'sort.obj+sortmes.obj+helptest.obj,sort.exe;'
	$(EXEFIX) sort.exe 1 1

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 sort.exe

HELP_TOPIC = SORT
HELP_SEG = CODE
include $(ROOT)/common/helptest.mk
