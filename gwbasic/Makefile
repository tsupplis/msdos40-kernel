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

$(OBJS): %.obj: %.asm oem.h bintrp.h ibmres.h gio86u msdosu $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(EMU2) $(SDKBIN)/masm.exe -t '$<,$@;' </dev/null

giocom.obj oemcom.obj: comdcb.h

math.obj: math1.asm math2.asm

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
