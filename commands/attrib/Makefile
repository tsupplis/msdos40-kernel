# MS-DOS 4.00 - ATTRIB Makefile

ROOT     ?= $(CURDIR)/../..
SDKBIN   ?= $(ROOT)/sdk/bin
SDKINC   ?= $(ROOT)/sdk/include
SDKLIB   ?= $(ROOT)/sdk/lib
ASMINC   ?= $(ROOT)/asminc
INCLUDE  ?= $(ROOT)/include
COMMON   ?= $(ROOT)/common
MAPPER   ?= $(ROOT)/mapper
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_F = $(abspath $(SDKLIB))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
CL       = $(EMU2) $(SDKBIN)/cl.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

ASM_OBJS = attriba.obj _parse.obj _msgret.obj
MSGS     = $(addprefix attrib.,ctl cl1 cl2 cla clb)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           sysmsg.inc versiona.inc)
C_INCS   = attrib.h msgret.h parse.h \
           $(addprefix $(SDKINC)/,dos.h io.h stdio.h string.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: attrib.exe

$(MSGS): attrib.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' attrib.skl > /dev/null

$(ASM_OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

attrib.obj: attrib.c $(MSGS) $(C_INCS) Makefile \
        $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

attrib.exe: helptest.obj attrib.obj $(ASM_OBJS) attrib.lnk $(SDKLIB)/slibce.lib \
        Makefile $(SDKBIN)/link.exe
	$(LINK) @attrib.lnk -- LIB='F:\'

clean:
	rm -f $(ASM_OBJS) attrib.obj helptest.obj $(MSGS) showhelp.skl showhelp.cl1 attrib.exe

HELP_TOPIC = ATTRIB
HELP_SEG = _text
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
