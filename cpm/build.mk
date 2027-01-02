# Tools and the BDOS objects, for the Makefiles of bdos, cpm86 and cpmbdos.
ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     ?= $(EMU2) $(SDKBIN)/masm.exe
LINK     ?= $(EMU2) $(SDKBIN)/link.exe

# In dependency order: a module uses only modules to its right.
BDOS_MODULES = entry file disk loader memory system console screen
BDOS_OBJS    = $(BDOS_MODULES:%=../bdos/%.obj)

.DELETE_ON_ERROR:
.PHONY: all clean

define ASSEMBLE_WITH_BDOS
$(MASM) -Mx -t -I'$(call dospath,$(ROOT)/cpm/bdos)' '$<,$@;' </dev/null
endef

# The list of objects is too long for a DOS command line.
define LINK_OBJS
printf '%s+\r\n' $(OBJS) | tr / '\\' | sed '$$s/+//' >$(@:.exe=.lnk)
printf '%s\r\n' '$@' '$(@:.exe=.map);' >>$(@:.exe=.lnk)
$(LINK) /NOI /CP:1 '@$(@:.exe=.lnk)' </dev/null
endef
