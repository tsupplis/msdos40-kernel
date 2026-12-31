ROOT ?= $(abspath ..)
export EMU2_DRIVE_C ?= $(ROOT)
EMU2 ?= emu2
include $(ROOT)/sdk/paths.mk
# Keep one ordered list. GWDATA reserves the PSP and BIBOOT marks the end of data.
OBJS := $(shell tr -d '\r+' < gwbasic.lnk | sed -n 's/\.OBJ$$/.obj/p' | tr A-Z a-z)

.DELETE_ON_ERROR:
.PHONY: all clean test test-build examples
EXAMPLES := examples/addone.bin examples/sumarr.bin
all: gwbasic.exe

gwbasic.exe: $(OBJS) gwbasic.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(EMU2) $(SDKBIN)/link.exe @gwbasic.lnk </dev/null

$(OBJS): %.obj: %.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(EMU2) $(SDKBIN)/masm.exe -t '$<,$@;' </dev/null

# BINTRP.H, IBMRES.H and MATH1.ASM also include OEM.H.
$(filter-out coords.obj dosenv.obj dosshell.obj oemcom.obj,$(OBJS)): oem.h
gwdata.obj gweval.obj gwlist.obj gwmain.obj: bintrp.h
ibmres.obj: ibmres.h
giocom.obj oemcom.obj: comdcb.h
math.obj: math1.asm math87.asm math2.asm

gwdata.obj dskcom.obj fiveo.obj gio86.obj giocom.obj giocon.obj giodsk.obj \
  giokyb.obj giolpt.obj gioscn.obj giotbl.obj gweval.obj gwlist.obj gwmain.obj \
  itsa86.obj biboot.obj: gio86u msdosu
gwram.obj scndrv.obj scnedt.obj: gio86u

examples: $(EXAMPLES)

$(EXAMPLES): examples/%.bin: examples/%.asm $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,masm.exe link.exe exe2bin.exe)
	cd examples && $(EMU2) $(abspath $(SDKBIN))/masm.exe -t '$*.asm,$*.obj;' </dev/null
	cd examples && $(EMU2) $(abspath $(SDKBIN))/link.exe '$*;' </dev/null
	cd examples && $(EMU2) $(abspath $(SDKBIN))/exe2bin.exe $*.exe $*.bin </dev/null

test-build: gwbasic.exe examples

test: test-build
	./tests/test_emu2_gwbasic
ifneq ($(wildcard gwbasic.ref),)
	./tests/test_emu2_gwcompat
endif

clean:
	$(RM) $(EXAMPLES) $(EXAMPLES:.bin=.obj) $(EXAMPLES:.bin=.exe)
	$(RM) $(OBJS) gwbasic.exe gwbasic.map
