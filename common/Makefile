# MS-DOS 4.00 - Common Compilation Units Makefile

ROOT     ?= $(CURDIR)/..
include $(ROOT)/sdk/paths.mk
INCLUDE  ?= $(ROOT)/include
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages
COUNTRY  ?= usa-ms

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
CL       ?= $(EMU2) $(SDKBIN)/cl.exe

NOSRVBLD ?= $(EMU2) $(SDKBIN)/nosrvbld.exe
AFLAGS   = -Mx -t -I. -I'D:\'
CFLAGS   = -c -AS -Os -Zp -I. -I'D:\'
CENV     = -- INCLUDE='E:\' PATH='F:\'

ASM_OBJS = const2.obj msdata.obj msdosme.obj mstable.obj nibdos.obj
C_OBJS   = cds.obj dpb.obj errtst.obj kstring.obj string.obj sysvar.obj

OBJS     = $(ASM_OBJS) $(C_OBJS)

.DELETE_ON_ERROR:
.PHONY: all clean

all: $(OBJS)

# DOS and SHARE link these public objects. Only MSDOSME consumes the two
# message classes. One NOSRVBLD invocation produces both on GNU Make 3.81.
msdos.cl1 msdos.cl3: msdos.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/nosrvbld.exe
%.cl1 %.cl3:
	EMU2_DRIVE_D='$(abspath $(MSGDIR))' $(NOSRVBLD) $*.skl 'D:\$(COUNTRY).msg' > /dev/null

$(ASM_OBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	EMU2_DRIVE_D='$(abspath $(ASMINC))' $(MASM) $(AFLAGS) '$<,$@;' </dev/null

$(C_OBJS): %.obj: %.c $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	EMU2_DRIVE_D='$(abspath $(INCLUDE))' EMU2_DRIVE_E='$(abspath $(SDKINC))' \
	  EMU2_DRIVE_F='$(abspath $(SDKBIN))' $(CL) $(CFLAGS) -Fo$@ $< $(CENV)

$(filter-out dpb.obj,$(C_OBJS)): $(SDKINC)/dos.h
cds.obj errtst.obj sysvar.obj: $(INCLUDE)/jointype.h
errtst.obj: $(INCLUDE)/types.h $(INCLUDE)/comsub.h $(INCLUDE)/dpb.h
sysvar.obj: $(INCLUDE)/types.h $(INCLUDE)/sysvar.h
cds.obj dpb.obj: $(addprefix $(INCLUDE)/,types.h sysvar.h cds.h dpb.h)
dpb.obj: $(ASMINC)/dpb.inc
kstring.obj string.obj: $(INCLUDE)/internat.h
string.obj: $(INCLUDE)/types.h

$(ASM_OBJS): $(ASMINC)/version.inc $(ASMINC)/dosseg.asm
$(filter-out const2.obj,$(ASM_OBJS)): mssw.asm
$(filter-out msdata.obj,$(ASM_OBJS)): $(ASMINC)/dbcs.sw \
          $(addprefix $(ASMINC)/,dossym.inc dosmac.inc versiona.inc bpb.inc buffer.inc \
          sysvar.inc vector.inc mult.inc dirent.inc dpb.inc curdir.inc cpmfcb.inc \
          find.inc pdb.inc exe.inc sf.inc arena.inc intnat.inc mi.inc filemode.inc \
          error.inc syscall.inc)

nibdos.obj msdata.obj: $(ASMINC)/jshare.inc
nibdos.obj: msconst.asm $(ASMINC)/mshead.asm $(ASMINC)/bugtyp.asm $(ASMINC)/devsym.inc
const2.obj: $(ASMINC)/devsym.inc
msdata.obj: msinit.asm $(addprefix $(ASMINC)/,ms_data.asm dosmac.inc devsym.inc \
            vector.inc buffer.inc dirent.inc dpb.inc curdir.inc find.inc pdb.inc \
            sf.inc arena.inc mi.inc sysvar.inc doscntry.inc fastopen.inc)
msdosme.obj: editsw.inc dosmes.asm msdos.cl1 msdos.cl3 \
             $(addprefix $(ASMINC)/,doscntry.inc divmes.asm yesno.asm)
mstable.obj: ms_table.asm $(addprefix $(ASMINC)/,ea.inc fastopen.inc copyrigh.inc)

clean:
	rm -f $(OBJS) msdos.cl1 msdos.cl3

# CL 5.1 shares scratch filenames under emu2.
.NOTPARALLEL:
