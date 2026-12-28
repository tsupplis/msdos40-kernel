# MS-DOS 4.00 - EMM386.SYS (production driver only)
#
# The original makefile also had EMM386.COM and a debug EMM386D build (both
# commented out upstream); the debug one needs ..\deb386\buglib.lib which is
# not part of the released tree, so only the production driver is built.

ROOT     ?= $(CURDIR)/../../..
SDKBIN   ?= $(ROOT)/sdk/bin

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
CL       ?= $(EMU2) $(abspath $(SDKBIN))/cl.exe

# HIFLAG = -DNOHIMEM turns high memory allocation off (as upstream)
HIFLAG   = -DNOHIMEM
AFLAGS   = -Mx -t -DI386 -DNoBugMode $(HIFLAG)
EMMDIR   ?= ../emm
export EMU2_DRIVE_D = $(abspath $(EMMDIR))
AINC     = -I. -I.. -I'D:\'

.DELETE_ON_ERROR:
.NOTPARALLEL:
.PHONY: all clean

AOBJS    = memm386.obj elimfunc.obj emm.obj vcpi.obj emmmes.obj emminit.obj memmonf.obj \
           init.obj m_state.obj rom_srch.obj ppage.obj allocmem.obj umb.obj inittab.obj \
           shiphi.obj extpool.obj vdminit.obj i286.obj i386.obj tabdef.obj \
           trapdef.obj vmtrap.obj vminst.obj elimtrap.obj iotrap.obj a20trap.obj \
           oemproc.obj initepg.obj vminit.obj em286ll.obj em386ll.obj moveb.obj \
           maplin.obj retreal.obj rrtrap.obj errhndlr.obj ekbd.obj util.obj \
           initdeb.obj
OBJS     = $(AOBJS) mapdma.obj

INCS     = ascii_sm.equ disp.inc dma.inc driver.equ elim.inc emm386.inc instr386.inc \
           kbd.inc loadall.inc mach_id.inc memm_msg.inc pic_def.equ romstruc.equ \
           romxbios.equ $(EMMDIR)/emmdef.inc \
           ../vdmseg.inc ../vdmsel.inc ../page.inc ../desc.inc ../vm386.inc ../oemdep.inc

all: emm386.sys emm386.map

$(AOBJS): %.obj: %.asm $(INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) $(AFLAGS) $(AINC) '$<,$@;' </dev/null

init.obj memm386.obj: driver.str

# The driver uses only the tokenizer, never the COM utility's UI.
memmonf.obj: AFLAGS += -DTOKEN_ONLY

# Preserve the relative include in the original /Fc listing even with an
# external EMMDIR. Only the published header is visible beside this source.
mapdma.obj: mapdma.c $(EMMDIR)/emm.h Makefile $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	mkdir -p build/src build/emm
	cp $< build/src/
	cp $(EMMDIR)/emm.h build/emm/
	cd build/src && EMU2_DRIVE_E='$(abspath $(SDKBIN))' $(CL) /ASw /G2 /Oat /Gs /Ze /Zl /Fc /c /Fo$@ $< -- PATH='E:\'
	mv build/src/mapdma.cod build/src/$@ .
	rm -f build/src/mapdma.c build/emm/emm.h

# The EMS tests use the monitor addresses from the matching link map.
emm386.sys emm386.map: $(OBJS) $(EMMDIR)/emmlib.lib emm386.lnk $(SDKBIN)/link.exe
	$(LINK) /NOI @emm386.lnk
	rm -f emm386.sys
	mv emm386.exe emm386.sys

clean:
	rm -f $(OBJS) mapdma.cod emm386.sys emm386.exe emm386.map emm386.lst emm386.bak
	rm -f build/src/mapdma.c build/emm/emm.h build/src/mapdma.cod build/src/mapdma.obj
