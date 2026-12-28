# MS-DOS 4.00 - SELECT Makefile
#
# Outputs: select.exe  select.com  select.dat  select.hlp

ROOT     ?= $(CURDIR)/../..
SDKBIN   ?= $(ROOT)/sdk/bin
SDKINC   ?= $(ROOT)/sdk/include
SDKLIB   ?= $(ROOT)/sdk/lib
ASMINC   ?= $(ROOT)/asminc
INCLUDE  ?= $(ROOT)/include
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_F = $(abspath $(SDKLIB))

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
CL       = $(EMU2) $(SDKBIN)/cl.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
LIB      = $(EMU2) $(SDKBIN)/lib.exe
EXE2BIN  = $(EMU2) $(SDKBIN)/exe2bin.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe
COMPRESS = $(EMU2) $(SDKBIN)/compress.com
ASC2HLP  = $(EMU2) $(SDKBIN)/asc2hlp.exe

COUNTRY  ?= usa-ms
MSGS     = $(addprefix select.,ctl cl1 cl2 cla clb)

# --- select.exe ---------------------------------------------------------------
ASM_OBJS = select0.obj select1.obj select2.obj select2a.obj select3.obj select4.obj \
           select5.obj select5a.obj select6.obj select7.obj select8.obj select9.obj \
           routines.obj routine2.obj gen_coms.obj intvec.obj ckdisp.obj scn_parm.obj \
           prn_def.obj var.obj caservic.obj input.obj initmem.obj mparse.obj \
           mod_copy.obj s_disply.obj bridge.obj asm2c.obj
C_OBJS   = get_stat.obj global.obj int13.obj
# services.lib members (each is an independent object in the library)
SVC_OBJS = selquit.obj selchild.obj services.obj get_help.obj selserv.obj

ASM_INCS = casextrn.inc castruc.inc data.mac dos.equ dosfiles.inc ext.inc mac_equ.inc \
           macros.inc macros2.inc macros3.inc macros4.inc macros5.inc macros6.inc \
           macros7.inc macros8.inc pan-list.inc panel.mac pcequate.inc rout_ext.inc \
           sel-pan.inc sel_file.inc select.inc varstruc.inc xcopy.equ xmainmsg.equ \
           $(addprefix $(ASMINC)/,casrn.inc casvar.inc copyrigh.inc msgdcl.inc msgserv.asm \
           parse.asm psdata.inc struc.inc sysmsg.inc versiona.inc)
C_INCS   = extern.h get_stat.h \
           $(addprefix $(SDKINC)/,dos.h stdio.h stdlib.h string.h)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: select.exe select.com select.dat select.hlp

$(MSGS): select.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' select.skl > /dev/null

$(ASM_OBJS) $(SVC_OBJS) sstub.obj: %.obj: %.asm $(MSGS) $(ASM_INCS) Makefile \
        $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

$(C_OBJS): %.obj: %.c $(C_INCS) Makefile $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) -c -AS -Os -Zp -I. -I'$(call dospath,$(INCLUDE))' -Fo$@ $< \
	    -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'

services.lib: $(SVC_OBJS) Makefile $(SDKBIN)/lib.exe
	rm -f services.lib services.bak services.lst services.lbr
	@printf "services.lib\r\ny\r\n" > services.lbr
	@for obj in $(SVC_OBJS); do \
		if [ "$$obj" = "selserv.obj" ]; then \
			printf "+$$obj\r\n" >> services.lbr; \
		else \
			printf "+$$obj &\r\n" >> services.lbr; \
		fi \
	done
	@printf "services.lst;\r\n" >> services.lbr
	$(LIB) @services.lbr
	rm -f services.lbr

# /NOE: symbols defined in the sources supersede library routines
select.exe: helptest.obj $(ASM_OBJS) $(C_OBJS) services.lib select.lnk \
        $(SDKLIB)/slibce.lib $(SDKLIB)/cassfar.lib Makefile $(SDKBIN)/link.exe
	$(LINK) /NOE @select.lnk -- LIB='F:\'

# --- select.com (stub) --------------------------------------------------------
select.com: sstub.obj helptest.obj Makefile $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) 'sstub+helptest,sstub;'
	$(EXE2BIN) sstub.exe select.com
	rm -f sstub.exe

# --- select.dat (panel data, compressed) --------------------------------------
panel.inf: usa.inf
	cp usa.inf panel.inf

panels.obj colors.obj scroll.obj sel-pan.obj: %.obj: %.asm panel.inf $(ASM_INCS) Makefile \
        $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

sel-pan.exe: sel-pan.obj panels.obj colors.obj scroll.obj sel-pan.lnk \
        $(SDKLIB)/cassfar.lib Makefile $(SDKBIN)/link.exe
	$(LINK) @sel-pan.lnk -- LIB='F:\'

# compress.com takes no arguments: it reads sel-pan.dat and writes select.dat
select.dat: sel-pan.exe $(SDKBIN)/compress.com $(SDKBIN)/exe2bin.exe
	$(EXE2BIN) sel-pan.exe sel-pan.dat
	$(COMPRESS) < /dev/null

# --- select.hlp ---------------------------------------------------------------
select.hlp: usa.txt $(SDKBIN)/asc2hlp.exe
	rm -f select.hlp
	$(ASC2HLP) usa.txt select.hlp > /dev/null

clean:
	rm -f $(ASM_OBJS) $(C_OBJS) $(SVC_OBJS) sstub.obj panels.obj colors.obj scroll.obj \
	      sel-pan.obj services.lib services.lbr services.bak services.lst sstub.exe sel-pan.exe \
	      sel-pan.map sel-pan.dat select.dat select.hlp panel.inf helptest.obj $(MSGS) \
	      showhelp.skl showhelp.cl1 select.exe select.com select.map

HELP_TOPIC = SELECT
HELP_SEG = CODE
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
