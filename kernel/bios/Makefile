# MS-DOS 4.00 - BIOS (io.sys) Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages
KDOS     ?= $(ROOT)/kernel/dos

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
CL       ?= $(EMU2) $(SDKBIN)/cl.exe
EXE2BIN  ?= $(EMU2) $(SDKBIN)/exe2bin.exe
NOSRVBLD ?= $(EMU2) $(SDKBIN)/nosrvbld.exe

COUNTRY  ?= usa-ms

OBJS     = msbio1.obj mscon.obj msaux.obj mslpt.obj msclock.obj msdisk.obj \
           msbio2.obj mshard.obj msinit.obj sysinit1.obj sysconf.obj bootmenu.obj \
           sysinit2.obj fcbpack.obj fcbload.obj sysimes.obj
MSGS     = $(addprefix msbio.cl,1 2 3 4 5 6 7)
RELOC    = fcbpack.asm fcbsizes.inc fcbtable.inc

.DELETE_ON_ERROR:
.NOTPARALLEL:
.PHONY: all clean force check

all: io.sys msbio.map

# Make 3.81 checks multi-target pattern rules one output at a time. If any
# output is missing, regenerate its set before the first consumer assembles.
ifneq ($(wildcard $(RELOC)),$(RELOC))
$(RELOC): force
endif
ifneq ($(wildcard $(MSGS)),$(MSGS))
$(MSGS): force
endif

# Make must diagnose missing inputs even if every generated file exists.
# Keep prerequisites explicit and use pattern rules only to group writes.
$(MSGS): msbio.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/nosrvbld.exe
%.cl1 %.cl2 %.cl3 %.cl4 %.cl5 %.cl6 %.cl7:
	EMU2_DRIVE_D='$(abspath $(MSGDIR))' $(NOSRVBLD) $*.skl 'D:\$(COUNTRY).msg' > /dev/null

# Build the relocation generator with the bootstrap SDK. Its object name must
# differ from fcbpack.obj, which MASM builds from the generated assembly.
fcbgen.obj: fcbpack.c $(MAKEFILE_LIST) $(addprefix $(SDKINC)/,stdio.h stdlib.h string.h) \
            $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	EMU2_DRIVE_D='$(abspath $(SDKBIN))' EMU2_DRIVE_E='$(abspath $(SDKINC))' \
	  $(CL) -c -AS -Os -W3 -Fo$@ $< -- INCLUDE='E:\' PATH='D:\'

fcbpack.exe: fcbgen.obj $(SDKBIN)/link.exe $(SDKLIB)/slibce.lib
	EMU2_DRIVE_D='$(abspath $(SDKLIB))' $(LINK) 'fcbgen,fcbpack,nul,D:\slibce;'

# The kernel dispatcher links DOS before BIOS. D: exposes that exact pair.
$(RELOC): fcbpack.exe $(KDOS)/msdos.sys $(KDOS)/msdos.map gatechk.awk
%pack.asm %sizes.inc %table.inc:
	EMU2_DRIVE_D='$(abspath $(KDOS))' $(EMU2) $*pack.exe 'D:\msdos.sys' 'D:\msdos.map'
	awk -f gatechk.awk $(KDOS)/msdos.map fcbpack.asm || { rm -f $(RELOC); exit 1; }

$(OBJS) msload.obj: %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	EMU2_DRIVE_D='$(abspath $(ASMINC))' $(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

msload.obj: msload.inc msbio.cl1 $(ASMINC)/bootform.inc $(ASMINC)/versiona.inc
msbio1.obj msbio2.obj mscon.obj msaux.obj msclock.obj mslpt.obj msdisk.obj msinit.obj: msgroup.inc msmacro.inc
msbio1.obj mscon.obj msaux.obj: jumpmac.inc
msbio1.obj msbio2.obj msdisk.obj: pushpop.inc
msbio1.obj msdisk.obj msinit.obj: msdskpr.inc
msbio1.obj: msbdata.inc
msbio2.obj: msbio.cl2 ms96tpi.inc msvolid.inc
msbio2.obj mscon.obj mslpt.obj msdisk.obj msinit.obj sysimes.obj: msequ.inc $(ASMINC)/msbds.inc
msdisk.obj: msioctl.inc
msdisk.obj msinit.obj sysinit1.obj sysconf.obj: biostruc.inc
msinit.obj: msextrn.inc cmosequ.inc $(ASMINC)/cputype.inc readcloc.inc clocksub.inc
sysimes.obj: msmacro.inc msbio.cl3

SYSINIT = sysinit1.obj sysinit2.obj sysconf.obj
msbio1.obj msbio2.obj msdisk.obj mslpt.obj $(SYSINIT): $(ASMINC)/devsym.inc
msdisk.obj mslpt.obj $(SYSINIT): $(ASMINC)/ioctl.inc $(ASMINC)/bpb.inc
$(SYSINIT): devmark.inc $(addprefix $(ASMINC)/,smdossym.inc dosmac.inc versiona.inc \
            buffer.inc sysvar.inc vector.inc dirent.inc dpb.inc curdir.inc pdb.inc \
            exe.inc sf.inc arena.inc intnat.inc mi.inc syscall.inc doscntry.inc version.inc)
sysinit1.obj sysconf.obj: $(ASMINC)/smifssym.inc
sysinit1.obj: fcbsizes.inc defems.inc $(ASMINC)/cputype.inc msstack.inc stkinit.inc msbio.cl4 msbio.cl5
sysinit2.obj: msbio.cl7 $(ASMINC)/copyrigh.inc
sysconf.obj: psoption.inc $(ASMINC)/parse.asm $(ASMINC)/psdata.inc
fcbload.obj: fcbsizes.inc fcbtable.inc msbio.cl6 $(ASMINC)/gatebp.inc

msload.com: msload.obj $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) 'msload.obj,msload.exe,,,;'
	$(EXE2BIN) msload.exe msload.com
	rm -f msload.exe

# LINK writes the map read by the HMA probes in the same pass.
io.sys msbio.map: $(OBJS) msload.com locscr msbio.lnk $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @msbio.lnk
	$(EXE2BIN) msbio.exe msbio.bin < locscr
	cat msload.com msbio.bin > io.sys
	rm -f msbio.exe msbio.bin

# A rejected input must fail for the expected reason. Run in scratch space
# so even an erroneous successful run cannot replace the production sources.
WORK = tests/work
CHECK_FILES = $(addprefix $(WORK)/,bad.map short.sys bad.out short.out missing.asm missing.out $(RELOC))
check: io.sys
	mkdir -p $(WORK)
	awk -f gatechk.awk $(KDOS)/msdos.map fcbpack.asm
	awk '$$1 == "DW" && !removed { removed = 1; next } { print }' fcbpack.asm > $(WORK)/missing.asm
	! awk -f gatechk.awk $(KDOS)/msdos.map $(WORK)/missing.asm > $(WORK)/missing.out
	grep -F 'has 0 registrations' $(WORK)/missing.out
	sed '/ DOSEND /d' $(KDOS)/msdos.map > $(WORK)/bad.map
	dd if=$(KDOS)/msdos.sys of=$(WORK)/short.sys bs=1 count=1 2>/dev/null
	cd $(WORK) && ! EMU2_DRIVE_D='$(abspath $(KDOS))' $(EMU2) ../../fcbpack.exe 'D:\msdos.sys' bad.map > bad.out 2>&1
	grep -F 'missing DOSCODE or DOSEND segment' $(WORK)/bad.out
	cd $(WORK) && ! EMU2_DRIVE_D='$(abspath $(KDOS))' $(EMU2) ../../fcbpack.exe short.sys 'D:\msdos.map' > short.out 2>&1
	grep -F 'missing DOSEND data' $(WORK)/short.out
	rm -f $(CHECK_FILES)

clean:
	rm -f $(OBJS) $(MSGS) $(RELOC) fcbgen.obj fcbpack.exe msload.obj msload.exe \
	      msload.com msload.map msbio.exe msbio.bin msbio.map io.sys $(CHECK_FILES)
