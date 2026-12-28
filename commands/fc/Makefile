# MS-DOS 4.00 - FC Makefile

ROOT     ?= $(CURDIR)/../..
SDKBIN   ?= $(ROOT)/sdk/bin
SDKINC   ?= $(ROOT)/sdk/include
SDKLIB   ?= $(ROOT)/sdk/lib
INCLUDE  ?= $(ROOT)/include
ASMINC   ?= $(ROOT)/asminc
COMMON   ?= $(ROOT)/common

export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_D = $(abspath $(COMMON))
export EMU2_DRIVE_F = $(abspath $(SDKLIB))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
CL       = $(EMU2) $(SDKBIN)/cl.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe

ASM_OBJS = getl.obj itoupper.obj maxmin.obj move.obj string.obj xtab.obj messages.obj
C_OBJS   = fc.obj error.obj fgetl.obj ntoi.obj update.obj

ASM_INCS = $(addprefix $(ASMINC)/,cmacros.inc version.inc)
C_INCS   = fc.h tools.h ttypes.h \
           $(INCLUDE)/showhelp.h \
           $(addprefix $(SDKINC)/,ctype.h stdio.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: fc.exe

$(ASM_OBJS): %.obj: %.asm $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

$(C_OBJS): %.obj: %.c $(C_INCS) Makefile $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

fc.exe: helptest.obj $(C_OBJS) $(ASM_OBJS) $(COMMON)/kstring.obj fc.lnk \
        $(SDKLIB)/slibce.lib Makefile $(SDKBIN)/link.exe
	$(LINK) @fc.lnk -- LIB='F:\'

clean:
	rm -f $(ASM_OBJS) $(C_OBJS) helptest.obj showhelp.skl showhelp.cl1 fc.exe

HELP_TOPIC = FC
HELP_SEG = _TEXT
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
