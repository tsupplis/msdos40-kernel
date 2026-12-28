ROOT ?= $(CURDIR)/../..
SDKBIN ?= $(ROOT)/sdk/bin
EMU2 ?= emu2
export EMU2_DRIVE_C ?= $(ROOT)

dospath = C:\$(subst /,\,$(patsubst $(abspath $(EMU2_DRIVE_C))/%,%,$(abspath $(1))))

.DELETE_ON_ERROR:
.PHONY: all clean
all: help.com

MSGDIR ?= $(ROOT)/messages
COUNTRY ?= usa-ms

help.cl1: help.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/nosrvbld.exe
	$(EMU2) $(SDKBIN)/nosrvbld.exe help.skl '$(call dospath,$(MSGDIR))\$(COUNTRY).msg' > /dev/null

help.obj: help.asm help.cl1 Makefile $(SDKBIN)/masm.exe
	$(EMU2) $(SDKBIN)/masm.exe -Mx -t 'help.asm,help.obj;' </dev/null

help.com: help.obj Makefile $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(EMU2) $(SDKBIN)/link.exe 'help;'
	$(EMU2) $(SDKBIN)/exe2bin.exe help.exe help.com
	rm -f help.exe

clean:
	rm -f help.obj help.cl1 help.exe help.com
