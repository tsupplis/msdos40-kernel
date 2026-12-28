# MS-DOS 4.00 - DOS Kernel (msdos.sys) Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
COMMON   ?= $(ROOT)/common

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  ?= $(EMU2) $(SDKBIN)/exe2bin.exe

DOS_OBJS = msdisp.obj mscode.obj win386.obj time.obj getset.obj parse.obj misc.obj misc2.obj crit.obj \
           cpmio.obj cpmio2.obj fcbio.obj fcbio2.obj search.obj path.obj ioctl.obj delete.obj \
           rename.obj finfo.obj dup.obj create.obj open.obj dinfo.obj isearch.obj abort.obj \
           close.obj dircall.obj disk.obj disk2.obj disk3.obj dir.obj dir2.obj dev.obj \
           mknode.obj rom.obj fcb.obj msctrlc.obj fat.obj buf.obj proc.obj alloc.obj \
           srvcall.obj util.obj handle.obj macro.obj macro2.obj file.obj lock.obj share.obj \
           extattr.obj

COMMON_PREREQS = $(COMMON)/nibdos.obj $(COMMON)/const2.obj $(COMMON)/msdata.obj \
                 $(COMMON)/mstable.obj $(COMMON)/msdosme.obj

.DELETE_ON_ERROR:
.PHONY: all clean check

all: msdos.sys msdos.map

# The root builds common first. D: is the shared interface and link input.
export EMU2_DRIVE_D = $(abspath $(COMMON))
export EMU2_DRIVE_E = $(abspath $(ASMINC))

$(DOS_OBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe $(ASMINC)/dosseg.asm \
                    $(ASMINC)/dbcs.sw $(ASMINC)/version.inc
	$(MASM) -Mx -t -I. -I'E:\' -I'D:\' '$<,$@;' </dev/null

# Only modules expanding DosCodeEntry read the gateway BP contract.
$(filter-out crit.obj delete.obj dircall.obj disk3.obj dup.obj extattr.obj \
             msdisp.obj win386.obj,$(DOS_OBJS)): $(ASMINC)/gatebp.inc

# All but WIN386 include DOSSYM either directly or through an assembly wrapper.
$(filter-out win386.obj,$(DOS_OBJS)): \
          $(addprefix $(ASMINC)/,dossym.inc dosmac.inc versiona.inc bpb.inc buffer.inc \
          sysvar.inc vector.inc mult.inc dirent.inc dpb.inc curdir.inc cpmfcb.inc \
          find.inc pdb.inc exe.inc sf.inc arena.inc intnat.inc mi.inc filemode.inc \
          error.inc syscall.inc)
$(filter-out msdisp.obj win386.obj misc2.obj crit.obj dir.obj,$(DOS_OBJS)): $(ASMINC)/devsym.inc
close.obj crit.obj dinfo.obj fcbio.obj fcbio2.obj file.obj handle.obj misc.obj \
  misc2.obj msctrlc.obj util.obj: $(ASMINC)/bugtyp.asm
cpmio.obj fcb.obj getset.obj: $(ASMINC)/doscntry.inc
delete.obj dir.obj dir2.obj dircall.obj fcbio.obj file.obj finfo.obj isearch.obj \
  mknode.obj mscode.obj open.obj search.obj: $(ASMINC)/fastopen.inc
delete.obj disk.obj misc2.obj rom.obj: $(ASMINC)/fastseek.inc
delete.obj dircall.obj disk.obj finfo.obj isearch.obj misc2.obj mscode.obj \
  open.obj rom.obj search.obj: $(ASMINC)/fastxxxx.inc
extattr.obj file.obj handle.obj proc.obj rom.obj: $(ASMINC)/ea.inc
ioctl.obj: $(ASMINC)/ioctl.inc
ioctl.obj mscode.obj open.obj: $(ASMINC)/ifssym.inc
abort.obj close.obj delete.obj fcbio.obj file.obj lock.obj open.obj share.obj srvcall.obj: \
          $(ASMINC)/jshare.inc
lock.obj: $(ASMINC)/lock.inc
srvcall.obj: $(ASMINC)/dpl.asm
msdisp.obj mscode.obj msctrlc.obj: $(COMMON)/mssw.asm
cpmio.obj msctrlc.obj win386.obj: $(COMMON)/editsw.inc
msdisp.obj: disp.asm
mscode.obj: ms_code.asm $(ASMINC)/setver.inc
msctrlc.obj: ctrlc.asm
proc.obj: exec.asm
cpmio.obj: strin.asm kstrin.asm lineedit.asm

# Bind inputs explicitly so a missing input cannot silently disable the
# grouped recipe on GNU Make 3.81 when the old files still exist.
msdos.sys msdos.map: $(DOS_OBJS) $(COMMON_PREREQS) msdos.lnk $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
%.sys %.map:
	$(LINK) @$*.lnk
	$(EXE2BIN) $*.exe $*.sys
	rm -f $*.exe

WORK = tests/work
CHECK_FILES = $(addprefix $(WORK)/,frame.asm caller.asm frame.obj caller.obj frame.out caller.out)
check: msdos.sys
	@awk '{ sub(/;.*/, "") } tolower($$0) ~ /jshare[[:space:]]*\+[[:space:]]*[0-9]/ \
	  { print FILENAME ":" FNR ": use a named JShare offset:", $$0; bad=1 } \
	  END { exit bad }' *.asm
	@# Cross the BP boundary in both directions in disposable copies. An unrelated
	@# assembly failure must not count as a successful rejection.
	mkdir -p $(WORK)
	sed 's/DOS_Create,44,/DOS_Create,45,/' create.asm > $(WORK)/frame.asm
	sed 's/GetPath,45/GetPath,44/' dir2.asm > $(WORK)/caller.asm
	! $(MASM) -Mx -t -I. -I'E:\' -I'D:\' 'tests\work\frame.asm,tests\work\frame.obj;' > $(WORK)/frame.out 2>&1
	grep -F 'Gateway BP mismatch: DOS_Create requires frame BP' $(WORK)/frame.out
	! $(MASM) -Mx -t -I. -I'E:\' -I'D:\' 'tests\work\caller.asm,tests\work\caller.obj;' > $(WORK)/caller.out 2>&1
	grep -F 'Gateway BP mismatch: GetPath requires caller BP' $(WORK)/caller.out
	rm -f $(CHECK_FILES)

clean:
	rm -f $(CHECK_FILES)
	rm -f $(DOS_OBJS) msdos.sys msdos.exe msdos.map msdos.cl1 msdos.cl3
