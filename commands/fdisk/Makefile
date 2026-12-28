# MS-DOS 4.00 - FDISK Makefile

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
EXE2BIN  = $(EMU2) $(SDKBIN)/exe2bin.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe
NOSRVBLD = $(EMU2) $(SDKBIN)/nosrvbld.exe
MENUBLD  = $(EMU2) $(SDKBIN)/menubld.exe
DBOF     = $(EMU2) $(SDKBIN)/dbof.exe

COUNTRY  ?= usa-ms

C_OBJS   = main.obj mainmenu.obj d_menus.obj c_menus.obj fdisk.obj display.obj input.obj \
           tdisplay.obj vdisplay.obj space.obj partinfo.obj video.obj makepart.obj \
           int13.obj diskout.obj messages.obj fdparse.obj convert.obj global.obj fdiskm.obj
ASM_OBJS = reboot.obj bootrec.obj fdboot.obj _parse.obj _msgret.obj
MSGS     = $(addprefix fdisk.,ctl cl1 cl2 cla clb)

ASM_INCS = $(addprefix $(ASMINC)/,copyrigh.inc msgserv.asm parse.asm psdata.inc sysmsg.inc \
           versiona.inc)
C_INCS   = dos.h doscall.h extern.h fdisk.h fdiskmsg.h msgret.h parse.h subtype.h \
           $(addprefix $(INCLUDE)/,showhelp.h version.h) \
           $(addprefix $(SDKINC)/,ctype.h memory.h process.h signal.h stdio.h stdlib.h \
           string.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: fdisk.exe

# --- generated sources ------------------------------------------------------
# menubld turns fdisk.msg + the country message file into the C menu tables
fdiskm.c: fdisk.msg $(MSGDIR)/$(COUNTRY).msg $(SDKBIN)/menubld.exe
	$(MENUBLD) fdisk.msg '$(call dospath,$(MSGDIR))\$(COUNTRY).msg'

fdisk5.cl1: fdisk5.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/nosrvbld.exe
	$(NOSRVBLD) fdisk5.skl '$(call dospath,$(MSGDIR))\$(COUNTRY).msg' > /dev/null

$(MSGS): fdisk.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' fdisk.skl > /dev/null

# --- boot record stub: fdboot.asm -> fdboot.bin -> fdboot.inc (via dbof) -----
fdboot.obj: fdboot.asm fdisk5.cl1 $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

fdboot.bin: fdboot.obj Makefile $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) 'fdboot;'
	$(EXE2BIN) fdboot.exe fdboot.bin
	rm -f fdboot.exe

fdboot.inc: fdboot.bin Makefile $(SDKBIN)/dbof.exe
	$(DBOF) fdboot.bin fdboot.inc 600 200

# --- objects ----------------------------------------------------------------
reboot.obj _parse.obj _msgret.obj: %.obj: %.asm $(MSGS) $(ASM_INCS) Makefile \
        $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

bootrec.obj: bootrec.asm fdboot.inc $(ASM_INCS) Makefile $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

$(C_OBJS): %.obj: %.c fdiskm.c $(C_INCS) Makefile \
        $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

fdisk.exe: helptest.obj $(C_OBJS) $(ASM_OBJS) fdisk.lnk $(MAPPER)/mapper.lib \
        $(SDKLIB)/slibce.lib $(SDKLIB)/comsubs.lib Makefile $(SDKBIN)/link.exe
	$(LINK) @fdisk.lnk -- LIB='F:\'

clean:
	rm -f $(ASM_OBJS) $(C_OBJS) fdboot.exe fdboot.bin fdboot.inc fdiskm.c fdisk5.cl1 \
	      helptest.obj $(MSGS) showhelp.skl showhelp.cl1 fdisk.exe fdisk.map

HELP_TOPIC = FDISK
HELP_SEG = _TEXT
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
