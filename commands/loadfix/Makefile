ROOT ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
MSGDIR ?= $(ROOT)/messages
COUNTRY ?= usa-ms
EMU2 ?= emu2
export EMU2_DRIVE_C ?= $(ROOT)

.DELETE_ON_ERROR:
.PHONY: all clean
all: loadfix.com

loadfix.cl1: loadfix.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx \
        $(SDKBIN)/nosrvbld.exe
	$(EMU2) $(SDKBIN)/nosrvbld.exe loadfix.skl '$(call dospath,$(MSGDIR))\$(COUNTRY).msg' > /dev/null

loadfix.obj: loadfix.asm loadfix.cl1 $(ROOT)/common/showhelp.inc showhelp.cl1 $(MAKEFILE_LIST) \
        $(SDKBIN)/masm.exe
	$(EMU2) $(SDKBIN)/masm.exe -Mx -t -I'$(call dospath,$(ROOT)/common)' 'loadfix.asm,loadfix.obj;' </dev/null

loadfix.com: loadfix.obj $(MAKEFILE_LIST) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(EMU2) $(SDKBIN)/link.exe 'loadfix;'
	$(EMU2) $(SDKBIN)/exe2bin.exe loadfix.exe loadfix.com
	rm -f loadfix.exe

clean:
	rm -f loadfix.obj loadfix.cl1 showhelp.skl showhelp.cl1 loadfix.exe loadfix.com

include $(ROOT)/common/showhelp.mk
