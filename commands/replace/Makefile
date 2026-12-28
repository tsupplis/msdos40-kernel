# MS-DOS 4.00 - REPLACE Makefile

ROOT     ?= $(CURDIR)/../..
SDKBIN   ?= $(ROOT)/sdk/bin
SDKINC   ?= $(ROOT)/sdk/include
SDKLIB   ?= $(ROOT)/sdk/lib
INCLUDE  ?= $(ROOT)/include
ASMINC   ?= $(ROOT)/asminc
COMMON   ?= $(ROOT)/common
MAPPER   ?= $(ROOT)/mapper
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_E = $(abspath $(MAPPER))
export EMU2_DRIVE_F = $(abspath $(SDKLIB))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
CL       = $(EMU2) $(SDKBIN)/cl.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

ASM_OBJS = _replace.obj _parse.obj _msgret.obj
MSGS     = $(addprefix replace.,ctl cl1 cl2 cla)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           sysmsg.inc versiona.inc)
C_INCS   = replacep.h \
           $(addprefix $(INCLUDE)/,comsub.h showhelp.h) \
           $(addprefix $(SDKINC)/,dos.h stdio.h string.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: replace.exe

$(MSGS): replace.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' replace.skl > /dev/null

$(ASM_OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

replace.obj: replace.c $(MSGS) $(C_INCS) Makefile \
        $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

replace.exe: helptest.obj replace.obj $(ASM_OBJS) replace.lnk $(MAPPER)/mapper.lib \
        $(SDKLIB)/slibce.lib $(SDKLIB)/comsubs.lib Makefile $(SDKBIN)/link.exe
	$(LINK) @replace.lnk -- LIB='F:\'

clean:
	rm -f $(ASM_OBJS) replace.obj helptest.obj $(MSGS) showhelp.skl showhelp.cl1 replace.exe

HELP_TOPIC = REPLACE
HELP_SEG = _TEXT
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
