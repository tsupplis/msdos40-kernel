# MS-DOS 4.00 - EMMLIB.LIB (EMM functions library used by EMM386.SYS)

ROOT     ?= $(CURDIR)/../../..
include $(ROOT)/sdk/paths.mk

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
CL       ?= $(EMU2) $(SDKBIN)/cl.exe
LIB      ?= $(EMU2) $(SDKBIN)/lib.exe

# high memory allocation switched off, as in the original makefile
HIFLAG   = /DNOHIMEM
AFLAGS   = /Mx /t /DI386 /i.. $(HIFLAG)
CFLAGS   = /ASw /G2 /Oat /Gs /Ze /Zl /Fc /c

.DELETE_ON_ERROR:
.PHONY: all clean
.NOTPARALLEL:

COBJS    = emmfunct.obj emm40.obj
AOBJS    = emmp.obj emmsup.obj emmdisp.obj emmdata.obj emminc.obj
OBJS     = $(COBJS) $(AOBJS)

AINC     = ../vdmseg.inc ../vdmsel.inc emmdef.inc

all: emmlib.lib

$(COBJS): %.obj: %.c emm.h $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	EMU2_DRIVE_D='$(abspath $(SDKBIN))' $(CL) $(CFLAGS) /Fo$@ $< -- PATH='D:\'

$(AOBJS): %.obj: %.asm $(AINC) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) $(AFLAGS) '$<,$@;' </dev/null

emmdata.obj emmsup.obj emmp.obj emminc.obj: ../page.inc
emmsup.obj emmp.obj emminc.obj: ../desc.inc
emmp.obj: ../vm386.inc
emminc.obj: ../oemdep.inc

# the original librarian line adds emminc.obj to nothing (it is only assembled)
emmlib.lib: $(OBJS) $(SDKBIN)/lib.exe
	rm -f emmlib.lib emmlib.lbr
	printf 'emmlib.lib\r\ny\r\n+emmfunct.obj &\r\n+emm40.obj &\r\n+emmp.obj &\r\n+emmsup.obj &\r\n+emmdisp.obj &\r\n+emmdata.obj\r\nemmlib.lst;\r\n' > emmlib.lbr
	$(LIB) @emmlib.lbr > /dev/null
	rm -f emmlib.lbr

clean:
	rm -f $(OBJS) $(COBJS:.obj=.cod) emmlib.lib emmlib.lst emmlib.lbr emmlib.bak
