# MASM's near call works for both COM and EXE layouts when the launcher
# contributes to the same code segment as the command's entry routine.
ASMINC ?= $(ROOT)/asminc
MSGDIR ?= $(ROOT)/messages
include $(ROOT)/common/showhelp.mk

helptest.obj: $(ROOT)/common/helptest.asm $(ROOT)/common/showhelp.inc \
              $(ASMINC)/helparg.inc showhelp.cl1 $(SDKBIN)/masm.exe \
              Makefile $(ROOT)/common/helptest.mk
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ROOT)/common)' -I'$(call dospath,$(ASMINC))' \
	    -Dhelpcmd=$(HELP_TOPIC) -Dhelpseg=$(HELP_SEG) $(HELP_CLASS) $(HELP_FLAGS) \
	    '$(call dospath,$(ROOT)/common)\helptest.asm,helptest.obj;' </dev/null
