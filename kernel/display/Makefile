# MS-DOS 4.00 - DISPLAY.SYS Makefile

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

OBJS     = display.obj init.obj parser.obj
MSGS     = $(addprefix display.,ctl cl1 cl2 cla)

all: display.sys ega.cpi lcd.cpi

$(MSGS): display.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) 'E:\$(COUNTRY)' display.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

$(OBJS): cps-func.inc def-equ.inc f-parser.inc int10com.inc int2fcom.inc macros.inc tables.inc write.inc \
        $(addprefix $(ASMINC)/,copyrigh.inc msgdcl.inc msgserv.asm parse.asm psdata.inc struc.inc sysmsg.inc versiona.inc)

display.sys: $(OBJS) display.lnk zero.dat $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @display.lnk
	$(EXE2BIN) display.exe display.sys < zero.dat
	rm -f display.exe

# Let each font build check its sources before comparing the two CPI timestamps.
.PHONY: FORCE
ega/ega.cpi lcd/lcd.cpi: FORCE
	$(MAKE) -C $(@D) $(@F)

ega.cpi: ega/ega.cpi
lcd.cpi: lcd/lcd.cpi
ega.cpi lcd.cpi:
	cp $< $@

clean:
	rm -f $(OBJS) $(MSGS) display.exe display.sys ega.cpi lcd.cpi
	$(MAKE) -C ega clean
	$(MAKE) -C lcd clean
