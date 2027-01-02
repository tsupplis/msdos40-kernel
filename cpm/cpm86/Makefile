# CPM86.EXE. The objects of ../bdos must exist.
include ../build.mk

# The link order sets the segment order that the source relies on.
OBJS = cpm86.obj $(BDOS_OBJS)

all: cpm86.exe

cpm86.obj: cpm86.asm ../bdos/bdos.inc $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(ASSEMBLE_WITH_BDOS)

cpm86.exe: $(OBJS) $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK_OBJS)

clean:
	rm -f cpm86.obj cpm86.exe cpm86.map cpm86.lnk
