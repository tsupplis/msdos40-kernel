# MS-DOS 4.00 - COUNTRY.SYS Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk

ASMINC   ?= $(ROOT)/asminc
export EMU2_DRIVE_D = $(abspath $(ASMINC))
export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe
EXE2BIN  ?= $(EMU2) $(SDKBIN)/exe2bin.exe

.DELETE_ON_ERROR:
.PHONY: all clean

all: country.sys

mkcntry.obj: mkcntry.asm $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'D:\' '$<,$@;' </dev/null

mkcntry.obj: mkcntry.inc \
        $(ASMINC)/copyrigh.inc

mkcntry.exe: mkcntry.obj $(SDKBIN)/link.exe
	$(LINK) 'mkcntry;'

# mkcntry.exe writes country.sys into the current directory
country.sys: mkcntry.exe
	$(EMU2) mkcntry.exe

clean:
	rm -f mkcntry.obj mkcntry.exe country.sys
