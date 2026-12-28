# MS-DOS 4.00 - EMM386.SYS (production driver only)
#
# The original makefile also had EMM386.COM and a debug EMM386D build (both
# commented out upstream); the debug one needs ..\deb386\buglib.lib which is
# not part of the released tree, so only the production driver is built.

ROOT     ?= $(CURDIR)/../../..
include $(ROOT)/sdk/paths.mk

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

all: emm386.sys emm386.map

$(AOBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) $(AFLAGS) $(AINC) '$<,$@;' </dev/null

# Production assembly inputs. TOKEN_ONLY excludes the UI in memmonf.asm.
$(filter-out memmonf.obj,$(AOBJS)): ../vdmseg.inc
emm.obj vcpi.obj init.obj inittab.obj vdminit.obj i286.obj i386.obj tabdef.obj \
  trapdef.obj vmtrap.obj vminst.obj elimtrap.obj iotrap.obj a20trap.obj oemproc.obj \
  initepg.obj vminit.obj em286ll.obj em386ll.obj moveb.obj maplin.obj retreal.obj \
  rrtrap.obj errhndlr.obj util.obj initdeb.obj: ../vdmsel.inc
vcpi.obj init.obj inittab.obj shiphi.obj vdminit.obj i286.obj i386.obj tabdef.obj \
  trapdef.obj vminst.obj elimtrap.obj oemproc.obj initepg.obj vminit.obj em286ll.obj \
  em386ll.obj moveb.obj rrtrap.obj util.obj: ../desc.inc
vcpi.obj umb.obj inittab.obj shiphi.obj vdminit.obj i386.obj tabdef.obj trapdef.obj \
  elimtrap.obj oemproc.obj initepg.obj: ../page.inc
emm.obj vcpi.obj trapdef.obj vmtrap.obj vminst.obj elimtrap.obj em286ll.obj em386ll.obj \
  moveb.obj rrtrap.obj errhndlr.obj: ../vm386.inc
emm.obj inittab.obj trapdef.obj vmtrap.obj vminst.obj elimtrap.obj em286ll.obj \
  em386ll.obj moveb.obj maplin.obj retreal.obj util.obj: ../oemdep.inc
vcpi.obj inittab.obj vdminit.obj trapdef.obj vmtrap.obj vminst.obj elimtrap.obj \
  oemproc.obj initepg.obj em286ll.obj em386ll.obj moveb.obj maplin.obj retreal.obj \
  rrtrap.obj util.obj: instr386.inc
elimfunc.obj emm.obj vcpi.obj emminit.obj init.obj ppage.obj allocmem.obj umb.obj \
  vdminit.obj: emm386.inc
emm.obj vcpi.obj emminit.obj rom_srch.obj ppage.obj allocmem.obj umb.obj elimtrap.obj \
  initepg.obj: $(EMMDIR)/emmdef.inc
tabdef.obj vminst.obj em286ll.obj em386ll.obj: loadall.inc
memm386.obj elimfunc.obj init.obj: driver.equ
memm386.obj init.obj: driver.str
emmmes.obj memmonf.obj init.obj: ascii_sm.equ
trapdef.obj elimtrap.obj vminit.obj: elim.inc
errhndlr.obj ekbd.obj: kbd.inc
elimtrap.obj: mach_id.inc
vmtrap.obj: pic_def.equ
rom_srch.obj: romstruc.equ
oemproc.obj: romxbios.equ

# The driver uses only the tokenizer, never the COM utility's UI.
memmonf.obj: AFLAGS += -DTOKEN_ONLY

# Preserve the relative include in the original /Fc listing even with an
# external EMMDIR. Only the published header is visible beside this source.
mapdma.obj: mapdma.c $(EMMDIR)/emm.h $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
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
