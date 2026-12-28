# MS-DOS 4.00 - XMA2EMS.SYS Makefile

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
NOSRVBLD ?= $(EMU2) $(SDKBIN)/nosrvbld.exe

COUNTRY  ?= usa-ms

.DELETE_ON_ERROR:
.PHONY: all clean

all: xma2ems.sys

xma2ems.cl1: xma2ems.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/nosrvbld.exe
	$(NOSRVBLD) xma2ems.skl 'E:\$(COUNTRY).msg' > /dev/null

xma2ems.obj: xma2ems.asm xma2ems.cl1 $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

xma2ems.obj: ems_us.msg emsinit.inc genioctl.inc i13hook.inc lim40.inc lim40b.inc parmpars.inc ps2_5060.inc romscan.inc xma1diag.inc xma2emsp.inc \
        $(addprefix $(ASMINC)/,msbds.inc parse.asm psdata.inc sysvar.inc version.inc)

xma2ems.sys: xma2ems.obj $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) 'xma2ems;'
	$(EXE2BIN) xma2ems.exe xma2ems.sys
	rm -f xma2ems.exe

clean:
	rm -f xma2ems.obj xma2ems.cl1 xma2ems.exe xma2ems.sys
