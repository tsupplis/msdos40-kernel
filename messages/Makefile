# MS-DOS 4.00 - Messages Makefile
#
# BUILDIDX updates the section offsets and revision in the catalog as it
# writes the index. BUILDMSG needs the matching pair.
ROOT     ?= $(CURDIR)/..
SDKBIN   ?= $(ROOT)/sdk/bin
SDKINC   ?= $(ROOT)/sdk/include
SDKLIB   ?= $(ROOT)/sdk/lib
export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
BUILDIDX = $(EMU2) $(abspath $(SDKBIN))/buildidx.exe
CL       = $(EMU2) $(SDKBIN)/cl.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe

COUNTRY  = usa-ms
CHKIDX   = $(EMU2) build/chkidx.exe
STAGED   = build/$(COUNTRY).msg build/$(COUNTRY).idx build/original build/indexed

.DELETE_ON_ERROR:
.PHONY: all check test clean

all: $(COUNTRY).idx build/chkidx.exe
	$(CHKIDX) $(COUNTRY).msg $(COUNTRY).idx

build:
	mkdir -p $@

build/chkidx.obj: chkidx.c Makefile $(addprefix $(SDKINC)/,stdio.h stdlib.h string.h) \
                  $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe) | build
	EMU2_DRIVE_D='$(abspath $(SDKBIN))' EMU2_DRIVE_E='$(abspath $(SDKINC))' \
	  $(CL) -c -AS -Os -W3 -Fo$@ $< -- INCLUDE='E:\' PATH='D:\'

build/chkidx.exe: build/chkidx.obj $(SDKBIN)/link.exe $(SDKLIB)/slibce.lib
	EMU2_DRIVE_D='$(abspath $(SDKLIB))' $(LINK) 'build\chkidx.obj,build\chkidx.exe,NUL,D:\slibce;'

$(COUNTRY).idx: $(COUNTRY).msg Makefile $(SDKBIN)/buildidx.exe | build
	rm -f build/$(COUNTRY).idx
	cp $(COUNTRY).msg build/
	cd build && $(BUILDIDX) $(COUNTRY).msg
	@# Keep the revision stable on a clean rebuild. Publish both generated
	@# files when BUILDIDX has repaired any section headers.
	tail -n +2 $(COUNTRY).msg > build/original
	tail -n +2 build/$(COUNTRY).msg > build/indexed
	if cmp -s build/original build/indexed; then \
		(head -n 1 $(COUNTRY).msg && tail -n +2 build/$(COUNTRY).idx) > $@; \
	else \
		cp build/$(COUNTRY).msg $(COUNTRY).msg && cp build/$(COUNTRY).idx $@; \
	fi
	rm -f $(STAGED)

# The bad header agrees with its index but points one byte past its position.
check: all
	mkdir -p tests/work
	printf '0001\r\nCOMMON   0007 0000\r\n' > tests/work/bad.msg
	@if $(CHKIDX) 'tests\work\bad.msg' 'tests\work\bad.msg' 2>tests/work/bad.log; then \
		echo "Accepted incorrect catalog offset"; exit 1; fi
	grep -Fq 'incorrect offset' tests/work/bad.log
	rm -f tests/work/bad.msg tests/work/bad.log

test: all
	./tests/test_host_msgidx $(COUNTRY).msg $(COUNTRY).idx

clean:
	rm -f $(COUNTRY).idx build/chkidx.obj build/chkidx.exe $(STAGED) \
	      tests/work/bad.msg tests/work/bad.log
