# HIMEM.SYS
ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
MSGDIR   ?= $(ROOT)/messages
COUNTRY  ?= usa-ms
export EMU2_DRIVE_E = $(abspath $(MSGDIR))
export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  ?= $(EMU2) $(SDKBIN)/exe2bin.exe

NOSRVBLD ?= $(EMU2) $(SDKBIN)/nosrvbld.exe

.DELETE_ON_ERROR:
.PHONY: all clean
all: himem.sys

OBJS = himem.obj a20.obj hma.obj emb.obj move.obj init.obj

himem.cl1: himem.skl $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/nosrvbld.exe
	$(NOSRVBLD) himem.skl 'E:\$(COUNTRY).msg' > /dev/null

init.obj: himem.cl1

$(OBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t '$<,$@;' </dev/null

himem.sys: $(OBJS) $(SDKBIN)/link.exe $(SDKBIN)/exe2bin.exe
	$(LINK) 'himem+a20+hma+emb+move+init,himem.exe,nul;'
	$(EXE2BIN) himem.exe himem.sys

clean:
	rm -f $(OBJS) himem.cl1 himem.exe himem.sys
