# MS-DOS 4.00 - DRIVER.SYS Makefile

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

MSGS     = $(addprefix driver.,ctl cl1 cl2 cla)

all: driver.sys

$(MSGS): driver.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) 'E:\$(COUNTRY)' driver.skl > /dev/null

driver.obj: driver.asm $(MSGS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

driver.obj: $(addprefix $(ASMINC)/,copyrigh.inc msbds.inc msgserv.asm parse.asm psdata.inc sysmsg.inc versiona.inc)

driver.sys: driver.obj driver.lnk $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) @driver.lnk
	$(EXE2BIN) driver.exe driver.sys
	rm -f driver.exe

clean:
	rm -f driver.obj $(MSGS) driver.exe driver.sys
