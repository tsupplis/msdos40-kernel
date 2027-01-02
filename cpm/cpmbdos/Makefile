# CPMBDOS.EXE. The objects of ../bdos must exist.
include ../build.mk

# The link order sets the segment order that the source relies on.
OBJS = $(BDOS_OBJS) cpmbdos.obj

all: cpmbdos.exe

cpmbdos.obj: cpmbdos.asm ../bdos/bdos.inc $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(ASSEMBLE_WITH_BDOS)

cpmbdos.exe: $(OBJS) $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK_OBJS)

clean:
	rm -f cpmbdos.obj cpmbdos.exe cpmbdos.map cpmbdos.lnk
