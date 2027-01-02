# MS-DOS 4.00 Rebuild - top-level dispatcher
#
# This file only orders and dispatches; every directory owns its own Makefile.
#   make              build everything that has been ported
#   make <dir>        build one top-level directory (e.g. make kernel)
#   make clean        clean every directory
#   make dist         package system and developer floppies, GWBASIC, EDIT and CPM86
#   make check        verify the build, tools, generators and disks without Python
#   make test         run fast host and emu2 smoke tests
#   make regression   verify the build and run changed functional tests
#   make run          build and boot the floppy image in PCE

ROOT ?= $(CURDIR)
include sdk/paths.mk

SUBDIRS = messages boot common mapper kernel commands edit gwbasic cpm media

.PHONY: all clean foundation run msdos dist check check-build check-tools tools-check $(SUBDIRS)
.PHONY: test regression

all: $(SUBDIRS)

foundation: messages boot common mapper

$(SUBDIRS):
	$(MAKE) -C $@

# Ordering between directories (also correct under make -j)
boot common: messages
kernel:   messages common
commands: messages boot common mapper
media:    boot kernel commands edit gwbasic cpm

# clean: one clean-<dir> target per directory
CLEAN_SUBDIRS = $(addprefix clean-,$(SUBDIRS) sdk)
.PHONY: $(CLEAN_SUBDIRS)

clean: $(CLEAN_SUBDIRS)

$(CLEAN_SUBDIRS): clean-%:
	$(MAKE) -C $* clean

# Package fresh distribution images.
dist: boot kernel commands edit gwbasic cpm
	$(MAKE) -C media dist

# Only dispatchers may descend into other components. Check both the source
# of the rules and the expanded production recipes, including packaging.
LEAVES = sdk/paths.mk boot/Makefile common/Makefile common/*.mk mapper/Makefile messages/Makefile \
         edit/Makefile gwbasic/Makefile media/Makefile cpm/build.mk cpm/*/Makefile commands/*/Makefile \
         $(filter-out kernel/display/Makefile kernel/printer/Makefile kernel/memm/Makefile,\
           $(wildcard kernel/*/Makefile kernel/*/*/Makefile))

check-build: all
	@awk '/^[[:space:]]*#/ { next } \
	    /[$$][(]MAKE[)]|[[:space:]](g?make)[[:space:]]+-C/ || \
	    (FILENAME == "common/Makefile" && /kernel\/dos/) || \
	    (FILENAME == "kernel/memm/emm/Makefile" && /\.\.\/memm\//) \
	    { print FILENAME ":" FNR ": invalid component dependency", $$0; bad=1 } \
	    END { exit bad }' $(LEAVES)
	@# A prerequisite need not appear in a recipe. Include the files Make
	@# visits for production goals, excluding unrelated test and clean rules.
	@plan=$$(LC_ALL=C $(MAKE) -Bn --debug=v all dist 2>&1) || { echo "$$plan"; exit 1; }; \
	printf '%s\n' "$$plan" | awk '/Circular .* dropped|(^|[ \/])python[0-9.]* |\.py([^[:alnum:]_]|$$)|(^|[^[:alnum:]_.-])tests?\// \
	    { print "Invalid production dependency:", $$0; exit 1 }'
	@# Each output must be current, then go stale with just the indicated input.
	@set -e; for probe in \
	    "boot $(CURDIR)/asminc/version.inc msboot.obj" \
	    "common msdos.cl3 msdosme.obj" \
	    "common $(CURDIR)/asminc/jshare.inc nibdos.obj" \
	    "common $(CURDIR)/asminc/jshare.inc msdata.obj" \
	    "mapper kbd.inc kbdgstat.obj" \
	    "kernel/dos $(CURDIR)/asminc/dossym.inc alloc.obj" \
	    "kernel/dos $(CURDIR)/asminc/gatebp.inc create.obj" \
	    "kernel/dos $(CURDIR)/asminc/jshare.inc lock.obj" \
	    "kernel/bios $(CURDIR)/asminc/gatebp.inc fcbload.obj" \
	    "kernel/bios gatechk.awk fcbpack.asm" \
	    "kernel/bios stkinit.inc sysinit1.obj" \
	    "kernel/memm/emm ../page.inc emmp.obj" \
	    "kernel/memm/memm romstruc.equ rom_srch.obj" \
	    "kernel/memm/memm ../emm/emmdef.inc initepg.obj" \
	    "commands/append $(CURDIR)/asminc/appstat.inc append.obj" \
	    "commands/command $(CURDIR)/asminc/appstat.inc tmisc1.obj" \
	    "commands/share $(CURDIR)/asminc/jshare.inc gshare2.obj" \
	    "commands/command comequ.asm command1.obj" \
	    "commands/append $(CURDIR)/sdk/paths.mk append.cl1" \
	    "commands/help $(CURDIR)/sdk/paths.mk help.cl1" \
	    "gwbasic $(SDKBIN)/masm.exe math.obj" \
	    "gwbasic ibmres.h ibmres.obj" \
	    "gwbasic oem.h math.obj" \
	    "cpm/bdos bdos.inc ../bdos/file.obj" \
	    "cpm/cpm86 ../bdos/bdos.inc cpm86.obj" \
	    "cpm/cpm86 ../bdos/file.obj cpm86.exe" \
	    "cpm/cpmbdos ../bdos/file.obj cpmbdos.exe" \
	    "commands/sys $(CURDIR)/boot/boot.inc sys1.obj" \
	    "commands/format $(CURDIR)/boot/boot.inc msfor.obj" \
	    "commands/backup $(SDKLIB)/comsubs.lib backup.com"; do \
	  set -- $$probe; \
	  $(MAKE) -q -C "$$1" ROOT="$(CURDIR)" "$$3" || { echo "Stale output $$1/$$3"; exit 1; }; \
	  status=0; $(MAKE) -q -C "$$1" ROOT="$(CURDIR)" -W "$$2" "$$3" || status=$$?; \
	  test "$$status" = 1 || { echo "Missing dependency $$1/$$3 on $$2"; exit 1; }; \
	done
	@$(MAKE) -q -C kernel/memm/memm -W romstruc.equ init.obj || { \
	  echo "kernel/memm/memm/init.obj should be current after a change to romstruc.equ"; exit 1; }
	@$(MAKE) -q -C gwbasic -W ibmres.h math.obj || { \
	  echo "gwbasic/math.obj should be current after a change to ibmres.h"; exit 1; }
	@plan=$$($(MAKE) -Bn -C boot ASMINC="$(CURDIR)/asminc" all clean) || exit 1; \
	printf '%s\n' "$$plan" | awk '/asminc\/boot\.inc/ { print "boot.inc belongs in boot/:", $$0; exit 1 }'
	@# An implicit rule can disappear if its input is absent. Existing
	@# outputs must still report the missing path. Never remove real inputs.
	@set -e; for probe in "kernel/dos msdos.sys COMMON" "kernel/bios fcbsizes.inc KDOS" \
	    "common msdos.cl1 MSGDIR" "mapper kbdgstat.obj SDKBIN" \
	    "gwbasic math.obj SDKBIN" "kernel/himem a20.obj SDKBIN" \
	    "commands/sys sys1.obj BOOTDIR" "commands/format msfor.obj BOOTDIR"; do \
	  set -- $$probe; status=0; \
	  log=$$($(MAKE) -q -C "$$1" "$$3"=missing-input "$$2" 2>&1) || status=$$?; \
	  case "$$status:$$log" in 2:*missing-input/*) ;; \
	    *) echo "$$1/$$2 did not reject missing $$3 inputs: $$log"; exit 1;; \
	  esac; \
	done

check: check-build check-tools
	$(MAKE) -C messages check
	$(MAKE) -C kernel/dos check
	$(MAKE) -C kernel/bios check
	$(MAKE) -C media check

check-tools:
	$(MAKE) -C sdk check

# Preserve the old spelling for existing callers.
tools-check: check-tools

test:
	$(MAKE) -C messages test
	$(MAKE) -C commands sort comp exe2bin
	./tests/test_emu2_sort
	./tests/test_emu2_comp
	./tests/test_emu2_exe2bin

# The component owns the test recipes and builds its fixtures before hashing.
# Record success only after the complete component test target returns.
define component_test
	$(MAKE) -C $(1) test-build
	@set -e; stamp=tests/work/passed/$(1); mkdir -p tests/work/passed; \
	row=$$(python3 tests/common/inputs.py $(1)); key=$${row#* }; \
	if test "$$key" = reuse; then \
	  echo "[runner] REUSE $(1)"; \
	else \
	  rm -f "$$stamp"; $(MAKE) -C $(1) test; \
	  if test "$$key" != -; then echo "$$key" > "$$stamp"; fi; \
	fi
endef

regression: check
	$(MAKE) -C messages test
	$(call component_test,edit)
	$(call component_test,gwbasic)
	$(call component_test,cpm)
	TEST_REUSE=1 ./tests/run_tests --all --qemu

run msdos: all
	./msdos

# cl.exe (C 5.1) under emu2 shares temp files: concurrent compiles fail with C1042
.NOTPARALLEL:
