# MS-DOS 4.00 - MOVE Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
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

ASM_OBJS = _msgret.obj
MSGS     = $(addprefix move.,ctl cl1 cl2 cla)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm sysmsg.inc \
           versiona.inc)
C_INCS   = $(addprefix $(INCLUDE)/,msgret.h showhelp.h) \
           $(addprefix $(SDKINC)/,direct.h dos.h fcntl.h io.h stddef.h stdlib.h string.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: move.exe

$(MSGS): move.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' move.skl > /dev/null

$(ASM_OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

move.obj: move.c $(MSGS) $(C_INCS) $(MAKEFILE_LIST) \
        $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- $(SDK_C_ENV)

move.exe: showhelp.obj move.obj $(ASM_OBJS) move.lnk $(SDKLIB)/slibce.lib \
        $(SDKLIB)/comsubs.lib $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK) @move.lnk -- LIB='F:\'

clean:
	rm -f $(ASM_OBJS) move.obj showhelp.obj $(MSGS) showhelp.skl showhelp.cl1 move.exe

include $(ROOT)/common/showhelp.mk

showhelp.obj: $(ROOT)/common/showhelp.asm $(ROOT)/common/showhelp.inc showhelp.cl1 $(MAKEFILE_LIST) \
        $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ROOT)/common)' \
	    '$(call dospath,$(ROOT)/common)\showhelp.asm,showhelp.obj;' </dev/null
