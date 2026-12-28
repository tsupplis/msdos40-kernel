# MS-DOS 4.00 - BACKUP Makefile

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

ASM_OBJS = _parse.obj _msgret.obj
MSGS     = $(addprefix backup.,ctl cl1 cl2 cla)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc \
           sysmsg.inc version.inc versiona.inc)
C_INCS   = backpars.h backup.h \
           $(addprefix $(INCLUDE)/,doscalls.h showhelp.h version.h) \
           $(addprefix $(SDKINC)/,direct.h dos.h malloc.h process.h stdlib.h string.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: backup.com

$(MSGS): backup.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' backup.skl > /dev/null

$(ASM_OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

# backup is compiled without optimisation (-Od), as in the original build
backup.obj: backup.c $(MSGS) $(C_INCS) Makefile \
        $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Od -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

backup.com: helptest.obj backup.obj $(ASM_OBJS) $(MAPPER)/mapper.lib \
        $(SDKLIB)/slibce.lib $(SDKLIB)/comsubs.lib Makefile $(SDKBIN)/link.exe \
        $(SDKBIN)/convert.exe
	$(LINK) '/NOE backup+_parse+_msgret+helptest.obj,backup,nul,E:\mapper+F:\comsubs+F:\slibce;' -- LIB='F:\'
	$(CONVERT) backup.exe backup.com
	rm -f backup.exe

clean:
	rm -f $(ASM_OBJS) backup.obj helptest.obj $(MSGS) showhelp.skl showhelp.cl1 backup.exe \
	      backup.com

HELP_TOPIC = BACKUP
HELP_SEG = _TEXT
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
