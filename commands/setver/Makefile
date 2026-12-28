ROOT ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC ?= $(ROOT)/asminc
MSGDIR ?= $(ROOT)/messages
COUNTRY ?= usa-ms
EMU2 ?= emu2
export EMU2_DRIVE_C ?= $(ROOT)

ASM_INCS = $(ASMINC)/setver.inc

.DELETE_ON_ERROR:
.PHONY: all clean
all: setver.com

setver.obj: setver.asm $(ROOT)/common/showhelp.inc showhelp.cl1 $(ASM_INCS) $(MAKEFILE_LIST) \
        $(SDKBIN)/masm.exe
	$(EMU2) $(SDKBIN)/masm.exe -Mx -t -I'$(call dospath,$(ROOT)/common)' -I'$(call dospath,$(ASMINC))' 'setver.asm,setver.obj;' </dev/null

setver.com: setver.obj $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(EMU2) $(SDKBIN)/link.exe 'setver;'
	$(EMU2) $(SDKBIN)/exe2bin.exe setver.exe setver.com
	rm -f setver.exe

clean:
	rm -f setver.obj showhelp.skl showhelp.cl1 setver.exe setver.com

include $(ROOT)/common/showhelp.mk
