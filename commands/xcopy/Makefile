# MS-DOS 4.00 - XCOPY Makefile

ROOT     ?= $(CURDIR)/../..
include $(ROOT)/sdk/paths.mk
ASMINC   ?= $(ROOT)/asminc
MSGDIR   ?= $(ROOT)/messages

export EMU2_DRIVE_C ?= $(ROOT)

EMU2     ?= emu2
MASM     = $(EMU2) $(SDKBIN)/masm.exe
LINK     = $(EMU2) $(SDKBIN)/link.exe
BUILDMSG = $(EMU2) $(SDKBIN)/buildmsg.exe

COUNTRY  ?= usa-ms

OBJS     = xcopy.obj xcopypar.obj xcpyinit.obj
MSGS     = $(addprefix xcopy.,ctl cl1 cl2 cla)

ASM_INCS = dos.equ xcopy.equ xinitmsg.equ xmainmsg.equ \
           $(addprefix $(ASMINC)/,copyrigh.inc helparg.inc msgdcl.inc msgserv.asm parse.asm \
           psdata.inc sysmsg.inc versiona.inc)

.NOTPARALLEL:
.DELETE_ON_ERROR:
.PHONY: all clean

all: xcopy.exe

$(MSGS): xcopy.skl $(MAKEFILE_LIST) $(MSGDIR)/$(COUNTRY).msg $(MSGDIR)/$(COUNTRY).idx $(SDKBIN)/buildmsg.exe
	$(BUILDMSG) '$(call dospath,$(MSGDIR))\$(COUNTRY)' xcopy.skl > /dev/null

$(OBJS): %.obj: %.asm $(MSGS) $(ASM_INCS) $(MAKEFILE_LIST) $(SDKBIN)/masm.exe
	$(MASM) -Mx -t -I. -I'$(call dospath,$(ROOT)/common)' -I'$(call dospath,$(ASMINC))' \
	    '$<,$@;' </dev/null

xcopy.exe: $(OBJS) xcopy.lnk $(MAKEFILE_LIST) $(SDKBIN)/link.exe
	$(LINK) @xcopy.lnk

clean:
	rm -f $(OBJS) $(MSGS) showhelp.skl showhelp.cl1 xcopy.exe

include $(ROOT)/common/showhelp.mk
xcopy.obj: showhelp.cl1
xcopy.obj: $(ROOT)/common/showhelp.inc
