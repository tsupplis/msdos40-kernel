# MS-DOS 4.00 - TREE Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  = $(EMU2) $(SDKBIN)/exe2bin.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = tree.obj treesysp.obj treesysm.obj treepar.obj
MSGS     = $(addprefix tree.,ctl cl1 cl2 cla)

ASM_INCS = treems.inc treequ.inc \
           $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msghan.inc msgserv.asm parse.asm \
           pathmac.inc psdata.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: tree.com

$(MSGS): tree.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' tree.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ASMINC))' '$<,$@;' </dev/null

tree.com: helptest.obj $(OBJS) tree.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @tree.lnk
	$(EXE2BIN) tree.exe tree.com
	rm -f tree.exe

clean:
	rm -f $(OBJS) helptest.obj $(MSGS) showhelp.skl showhelp.cl1 tree.exe tree.com

HELP_TOPIC = TREE
HELP_SEG = CSEG
HELP_CLASS = -Dnamedclass
include $(ROOT)/common/helptest.mk
