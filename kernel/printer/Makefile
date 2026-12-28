# MS-DOS 4.00 - PRINTER.SYS Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
MSGDIR   ?= $(ROOT)/messages

ASMINC   ?= $(ROOT)/asminc
export EMU2_DRIVE_D = $(abspath $(ASMINC))
export EMU2_DRIVE_E = $(abspath $(MSGDIR))
export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  ?= $(EMU2) $(SDKBIN)/exe2bin.exe
BUILDMSG ?= $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

.DELETE_ON_ERROR:
.NOTPARALLEL:
.PHONY: all clean

OBJS     = cpspm10.obj cpsfont3.obj prtint2f.obj cpspi07.obj parser.obj
MSGS     = $(addprefix printer.,ctl cl1 cl2 cla)

# 4201.cpi and 4208.cpi are prebuilt binaries shipped in the source tree
all: printer.sys 5202.cpi

$(MSGS): printer.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) 'E:\$(COUNTRY)' printer.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

$(OBJS): cpspequ.inc \
        $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc struc.inc sysmsg.inc versiona.inc)

printer.sys: $(OBJS) printer.lnk zero.dat $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @printer.lnk
	$(EXE2BIN) printer.exe printer.sys < zero.dat
	rm -f printer.exe

.PHONY: FORCE
5202/5202.cpi: FORCE
	$(MAKE) -C $(@D) $(@F)

5202.cpi: 5202/5202.cpi
	cp $< $@

clean:
	rm -f $(OBJS) $(MSGS) printer.exe printer.sys printer.map 5202.cpi
	$(MAKE) -C 5202 clean
