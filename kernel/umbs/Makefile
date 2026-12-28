# UMBS.SYS
ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  ?= $(EMU2) $(SDKBIN)/exe2bin.exe

.DELETE_ON_ERROR:
.PHONY: all clean
all: umbs.sys

umbs.obj: umbs.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t '$<,$@;' </dev/null

umbs.sys: umbs.obj $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) 'umbs.obj,umbs.exe,nul;'
	$(EXE2BIN) umbs.exe umbs.sys

clean:
	rm -f umbs.obj umbs.exe umbs.sys
