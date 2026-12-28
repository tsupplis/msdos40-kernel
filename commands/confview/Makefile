ROOT ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
EMU2 ?= emu2
export EMU2_DRIVE_C ?= $(ROOT)
export EMU2_DRIVE_F = $(abspath $(SDKLIB))

C_INCS   = $(addprefix $(SDKINC)/,conio.h dos.h stdio.h stdlib.h string.h)

.DELETE_ON_ERROR:
.PHONY: all clean
all: confview.exe

confview.obj: confview.c $(C_INCS) $(MAKEFILE_LIST) \
        $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(EMU2) $(SDKBIN)/cl.exe -c -AS -Os -W3 confview.c \
	    -- $(SDK_C_ENV)

probe.obj: probe.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(EMU2) $(SDKBIN)/masm.exe -Mx -t 'probe.asm,probe.obj;' </dev/null

confview.exe: confview.obj probe.obj $(SDKLIB)/slibce.lib $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(EMU2) $(SDKBIN)/link.exe 'confview+probe,confview,nul,F:\slibce /STACK:4096;' -- LIB='F:\'

clean:
	rm -f confview.obj probe.obj confview.exe confview.map
