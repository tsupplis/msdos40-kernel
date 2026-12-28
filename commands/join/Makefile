# MS-DOS 4.00 - JOIN Makefile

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
export EMU2_DRIVE_D = $(abspath $(COMMON))
export EMU2_DRIVE_E = $(abspath $(MAPPER))
export EMU2_DRIVE_F = $(abspath $(SDKLIB))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
CL       = $(EMU2) $(SDKBIN)/cl.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = join.obj _msgret.obj _parse.obj
MSGS     = $(addprefix join.,ctl cl1 cl2 cla)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           sysmsg.inc versiona.inc)
C_INCS   = joinpars.h \
           $(addprefix $(INCLUDE)/,cds.h error.h jointype.h showhelp.h sysvar.h) \
           $(addprefix $(SDKINC)/,ctype.h dos.h stdio.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: join.exe

$(MSGS): join.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' join.skl > /dev/null

_msgret.obj _parse.obj: %.obj: %.asm $(MSGS) $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

join.obj: join.c $(MSGS) $(C_INCS) Makefile \
        $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

join.exe: helptest.obj $(OBJS) join.lnk $(COMMON)/errtst.obj $(COMMON)/sysvar.obj \
        $(COMMON)/cds.obj $(COMMON)/dpb.obj $(MAPPER)/mapper.lib $(SDKLIB)/slibce.lib \
        $(SDKLIB)/comsubs.lib Makefile $(SDKBIN)/link.exe
	$(LINK) @join.lnk -- LIB='F:\'

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 join.exe

HELP_TOPIC = JOIN
HELP_SEG = _TEXT
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
