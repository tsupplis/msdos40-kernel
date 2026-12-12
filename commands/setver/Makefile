ROOT ?= $(CURDIR)/../..
SDKBIN ?= $(ROOT)/sdk/bin
MSGDIR ?= $(ROOT)/messages
COUNTRY = usa-ms
export EMU2_DRIVE_C ?= $(ROOT)

.PHONY: all clean
all: setver.com

$(MSGDIR)/$(COUNTRY).idx: $(MSGDIR)/$(COUNTRY).msg
	$(MAKE) -C $(MSGDIR)

setver.obj: setver.asm $(ROOT)/asminc/setver.inc $(ROOT)/common/showhelp.inc showhelp.cl1
	@echo | emu2 $(SDKBIN)/masm.exe -Mx -t -I'C:\common' -I'C:\asminc' 'setver.asm,setver.obj;'

setver.com: setver.obj
	emu2 $(SDKBIN)/link.exe 'setver;'
	emu2 $(SDKBIN)/exe2bin.exe setver.exe setver.com
	rm -f setver.exe

clean:
	rm -f setver.obj setver.exe setver.com setver.map showhelp.cl1

include $(ROOT)/common/showhelp.mk
