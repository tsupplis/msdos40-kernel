ROOT := $(abspath ..)
export EMU2_DRIVE_C := $(ROOT)
EMU2 ?= emu2
SDK := $(ROOT)/sdk/bin
# Keep one ordered list. GWDATA reserves the PSP and BIBOOT marks the end of data.
OBJS := $(shell tr -d '\r+' < gwbasic.lnk | sed -n 's/\.OBJ$$/.obj/p' | tr A-Z a-z)

.DELETE_ON_ERROR:
.PHONY: all clean check examples
EXAMPLES := examples/addone.bin examples/sumarr.bin
all: gwbasic.exe

gwbasic.exe: $(OBJS) gwbasic.lnk
	$(EMU2) $(SDK)/link.exe @gwbasic.lnk </dev/null

%.obj: %.asm oem.h bintrp.h ibmres.h gio86u msdosu
	$(EMU2) $(SDK)/masm.exe -t '$<,$@;' </dev/null

giocom.obj oemcom.obj: comdcb.h

math.obj: math1.asm math2.asm

examples: $(EXAMPLES)

examples/%.bin: examples/%.asm
	cd examples && $(EMU2) $(SDK)/masm.exe -t '$*.asm,$*.obj;' </dev/null
	cd examples && $(EMU2) $(SDK)/link.exe '$*;' </dev/null
	cd examples && $(EMU2) $(SDK)/exe2bin.exe $*.exe $*.bin </dev/null

check: gwbasic.exe examples
	../test/check_gwbasic
ifneq ($(wildcard gwbasic.ref),)
	../test/check_gwcompat
endif

clean:
	$(RM) $(EXAMPLES) $(EXAMPLES:.bin=.obj) $(EXAMPLES:.bin=.exe)
	$(RM) $(OBJS) gwbasic.exe gwbasic.map
