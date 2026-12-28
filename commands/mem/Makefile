# MS-DOS 4.00 - MEM Makefile

ROOT     ?= $(CURDIR)/../..
SDKBIN   ?= $(ROOT)/sdk/bin
SDKINC   ?= $(ROOT)/sdk/include
SDKLIB   ?= $(ROOT)/sdk/lib
INCLUDE  ?= $(ROOT)/include
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_F = $(abspath $(SDKLIB))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
CL       = $(EMU2) $(SDKBIN)/cl.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

ASM_OBJS = _parse.obj _msgret.obj xms.obj
MSGS     = $(addprefix mem.,ctl cl1 cl2 cla clb)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           sysmsg.inc versiona.inc)
C_INCS   = msgdef.h parse.h \
           $(INCLUDE)/showhelp.h \
           $(addprefix $(SDKINC)/,conio.h ctype.h dos.h stdio.h stdlib.h string.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: mem.exe

$(MSGS): mem.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' mem.skl > /dev/null

$(ASM_OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

mem.obj: mem.c $(MSGS) $(C_INCS) Makefile \
        $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

mem.exe: helptest.obj mem.obj $(ASM_OBJS) $(SDKLIB)/slibce.lib $(SDKLIB)/mem.lib \
        Makefile $(SDKBIN)/link.exe
	$(LINK) 'mem+_msgret+_parse+xms+helptest.obj,mem,nul,F:\mem+F:\slibce;' -- LIB='F:\'

clean:
	rm -f $(ASM_OBJS) mem.obj helptest.obj $(MSGS) showhelp.skl showhelp.cl1 mem.exe

HELP_TOPIC = MEM
HELP_SEG = _TEXT
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
