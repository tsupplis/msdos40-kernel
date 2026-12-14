ROOT ?= $(CURDIR)/../..
SDKBIN ?= $(ROOT)/sdk/bin
export EMU2_DRIVE_C ?= $(ROOT)

.PHONY: all clean
all: confview.exe

confview.obj: confview.c
	emu2 $(SDKBIN)/cl.exe -c -AS -Os -W3 confview.c -- INCLUDE='C:\sdk\include' PATH='C:\sdk\bin'

probe.obj: probe.asm
	@echo | emu2 $(SDKBIN)/masm.exe -Mx -t 'probe.asm,probe.obj;'

confview.exe: confview.obj probe.obj
	emu2 $(SDKBIN)/link.exe 'confview+probe,confview,nul,/STACK:4096;' -- LIB='C:\sdk\lib'

clean:
	rm -f confview.obj probe.obj confview.exe confview.map
