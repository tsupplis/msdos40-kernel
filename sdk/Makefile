# MS-DOS 4.00 - vintage toolchain smoke tests (run under emu2)

ROOT     ?= $(CURDIR)/..
EMU2     ?= emu2
SDKBIN   ?= $(ROOT)/sdk/bin
SDKINC   ?= $(ROOT)/sdk/include
export EMU2_DRIVE_C ?= $(ROOT)

# Resolve host tool paths before entering the scratch directory. CL also
# needs the corresponding DOS paths to find its headers and compiler passes.
BIN      = $(abspath $(SDKBIN))
dospath  = C:\$(subst /,\,$(patsubst $(abspath $(EMU2_DRIVE_C))/%,%,$(abspath $(1))))
MASM     = $(EMU2) $(BIN)/masm.exe
LINK     = $(EMU2) $(BIN)/link.exe
LIB      = $(EMU2) $(BIN)/lib.exe
CL       = $(EMU2) $(BIN)/cl.exe
EXE2BIN  = $(EMU2) $(BIN)/exe2bin.exe
BUILDIDX = $(EMU2) $(BIN)/buildidx.exe
BUILDMSG = $(EMU2) $(BIN)/buildmsg.exe
NOSRVBLD = $(EMU2) $(BIN)/nosrvbld.exe
CONVERT  = $(EMU2) $(BIN)/convert.exe
DBOF     = $(EMU2) $(BIN)/dbof.exe
EXEFIX   = $(EMU2) $(BIN)/exefix.exe
EXEMOD   = $(EMU2) $(BIN)/exemod.exe
EXEPACK  = $(EMU2) $(BIN)/exepack.exe
ASC2HLP  = $(EMU2) $(BIN)/asc2hlp.exe
COMPRESS = $(EMU2) $(BIN)/compress.com

# BUILDIDX rewrites the catalog, NOSRVBLD writes beside the skeleton, and
# COMPRESS always opens SEL-PAN.DAT and SELECT.DAT in its working directory.
WORK     = build/tools
AT       = cd $(WORK) &&
INPUTS   = $(ROOT)/messages/usa-ms.msg $(ROOT)/boot/boot.skl \
           $(ROOT)/commands/command/command.skl $(ROOT)/commands/select/usa.txt
OUTPUTS  = chk.asm chk.c chk.obj chkc.obj chk.exe chk.com chk.lib chk.inc \
           chkconv.exe chkconv.com chkfix.exe chkpack.exe chk.hlp \
           usa-ms.idx boot.cl1 command.ctl $(addprefix command.cl,1 2 3 4 a b c d e f) \
           sel-pan.dat select.dat
SCRATCH  = $(addprefix $(WORK)/,$(notdir $(INPUTS)) $(OUTPUTS))

.PHONY: check tools-check clean

check: $(INPUTS)
	mkdir -p $(WORK)
	@rm -f $(SCRATCH)
	cp $(INPUTS) $(WORK)/
	$(AT) printf "_TEXT segment byte public 'CODE'\r\nassume cs:_TEXT, ds:_TEXT\r\norg 100h\r\nstart:\r\n mov ax, 4c00h\r\n int 21h\r\n_TEXT ends\r\nend start\r\n" > chk.asm
	$(AT) printf "#include <stdio.h>\r\nint main(void) { printf(\"OK\"); return 0; }\r\n" > chk.c
	$(AT) echo "Testing MASM..." && $(MASM) -Mx -t 'chk.asm,chk.obj;'
	$(AT) echo "Testing LINK..." && $(LINK) 'chk.obj,chk.exe;'
	$(AT) echo "Testing EXE2BIN..." && $(EXE2BIN) chk.exe chk.com
	$(AT) echo "Testing CL (C compiler)..." && $(CL) -c -AS -Os -Zp -Fochkc.obj chk.c -- INCLUDE='$(call dospath,$(SDKINC))' PATH='$(call dospath,$(SDKBIN))'
	$(AT) echo "Testing LIB..." && $(LIB) 'chk.lib +chk.obj;'
	$(AT) echo "Testing BUILDIDX..." && $(BUILDIDX) usa-ms.msg
	$(AT) echo "Testing NOSRVBLD..." && $(NOSRVBLD) boot.skl usa-ms.msg > /dev/null
	$(AT) echo "Testing BUILDMSG..." && $(BUILDMSG) usa-ms command.skl > /dev/null
	$(AT) echo "Testing DBOF..." && $(DBOF) chk.com chk.inc 0 5
	$(AT) echo "Testing CONVERT..." && cp chk.exe chkconv.exe && $(CONVERT) chkconv.exe
	$(AT) echo "Testing EXEMOD..." && $(EXEMOD) chk.exe > /dev/null
	$(AT) echo "Testing EXEFIX..." && cp chk.exe chkfix.exe && $(EXEFIX) chkfix.exe 1 1
	$(AT) echo "Testing EXEPACK..." && $(EXEPACK) chk.exe chkpack.exe
	$(AT) echo "Testing ASC2HLP..." && $(ASC2HLP) usa.txt chk.hlp > /dev/null
	$(AT) echo "Testing COMPRESS..." && printf "ABCDEF" > sel-pan.dat && $(COMPRESS) < /dev/null
	@for file in $(addprefix $(WORK)/,$(OUTPUTS)); do \
		test -s "$$file" || { echo "Missing or empty tool output $$file"; exit 1; }; \
	done
	$(AT) cmp sel-pan.dat select.dat
	@rm -f $(SCRATCH)
	@echo "=== All 15 vintage tools verified successfully under emu2 ==="

tools-check: check

clean:
	rm -f $(SCRATCH)
