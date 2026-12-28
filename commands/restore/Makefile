# MS-DOS 4.00 - RESTORE Makefile

ROOT     ?= $(CURDIR)/../..
SDKBIN   ?= $(ROOT)/sdk/bin
SDKINC   ?= $(ROOT)/sdk/include
SDKLIB   ?= $(ROOT)/sdk/lib
INCLUDE  ?= $(ROOT)/include
ASMINC   ?= $(ROOT)/asminc
MAPPER   ?= $(ROOT)/mapper
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_E = $(abspath $(MAPPER))
export EMU2_DRIVE_F = $(abspath $(SDKLIB))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
CL       = $(EMU2) $(SDKBIN)/cl.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
CONVERT  = $(EMU2) $(SDKBIN)/convert.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

C_OBJS   = restore.obj restpars.obj rtt1.obj rtt3.obj rtdo.obj rtdo1.obj rtold.obj \
           rtold1.obj rtnew.obj rtnew1.obj rtfile.obj rtfile1.obj
ASM_OBJS = _parse.obj _msgret.obj
MSGS     = $(addprefix restore.,ctl cl1 cl2 cla)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           sysmsg.inc versiona.inc)
C_INCS   = direct.h restpars.h rt.h rt1.h rt2.h \
           $(addprefix $(INCLUDE)/,comsub.h doscalls.h error.h showhelp.h) \
           $(addprefix $(SDKINC)/,ctype.h dos.h io.h process.h stdio.h string.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: restore.com

$(MSGS): restore.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' restore.skl > /dev/null

$(ASM_OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

$(C_OBJS): %.obj: %.c $(C_INCS) Makefile $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

restore.com: helptest.obj $(C_OBJS) $(ASM_OBJS) restore.lnk $(MAPPER)/mapper.lib \
        $(SDKLIB)/slibce.lib $(SDKLIB)/comsubs.lib Makefile $(SDKBIN)/link.exe \
        $(SDKBIN)/convert.exe
	$(LINK) @restore.lnk -- LIB='F:\'
	$(CONVERT) restore.exe restore.com
	rm -f restore.exe

clean:
	rm -f $(ASM_OBJS) $(C_OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 restore.exe \
	      restore.com restore.map

HELP_TOPIC = RESTORE
HELP_SEG = _TEXT
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
