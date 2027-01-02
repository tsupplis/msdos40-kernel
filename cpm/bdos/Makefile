# BDOS objects, linked into CPM86 and CPMBDOS
include ../build.mk

all: $(BDOS_OBJS)

$(BDOS_OBJS): ../bdos/%.obj: %.asm bdos.inc $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t '$<,$*.obj;' </dev/null

clean:
	rm -f *.obj
