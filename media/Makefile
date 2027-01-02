.DELETE_ON_ERROR:
ROOT ?= $(CURDIR)/..
MFORMAT ?= mformat

# Volume label "MSDOS.401": DOS keeps the dot in a label, mtools cannot write that
# form, so the 11 bytes are patched in place. Two copies exist: the root directory
# label entry and the boot sector field (offset 43).
# The label entry must come AFTER the system files: the boot sector requires IO.SYS
# and MSDOS.SYS to be the first two root directory entries, so it lands in slot 2
# (root directory = sector 19 on a 1.44M floppy, 32-byte entries).
LABEL      = MSDOS.401
ROOT_SECTOR = 19
LABEL_BOOT = 43

BOOTSEC = $(ROOT)/boot/bootsec.bin
IO_SYS  = $(ROOT)/kernel/bios/io.sys
MSDOS   = $(ROOT)/kernel/dos/msdos.sys
COMMAND = $(ROOT)/commands/command/command.com

# External commands (everything under commands/ except command.com and select).
# Preserve disk order and use only the declared format of each deliverable.
CMDS = append.exe assign.com attrib.exe backup.com chkdsk.com comp.com confview.exe \
       debug.com diskcomp.com diskcopy.com edlin.com exe2bin.exe fastopen.exe fc.exe \
       fdisk.exe find.exe format.com graftabl.com graphics.com help.com join.exe \
       keyb.com label.com deltree.exe move.exe loadfix.com mem.exe mode.com more.com \
       nlsfunc.exe print.com recover.com replace.exe restore.com setver.com share.exe \
       sort.exe subst.exe sys.com tree.com xcopy.exe
CMD_FILES = $(ROOT)/edit/edit.exe $(foreach c,$(CMDS),$(ROOT)/commands/$(basename $(c))/$(c))

# Rest of the cpy.bat list.
SELECT_FILES = $(addprefix $(ROOT)/commands/select/,select.exe select.com select.dat select.prt select.hlp)
EXTRA_FILES  = $(ROOT)/commands/graphics/graphics.pro $(SELECT_FILES) \
               $(ROOT)/kernel/ansi/ansi.sys \
               $(ROOT)/kernel/country/country.sys \
               $(ROOT)/kernel/display/display.sys \
               $(ROOT)/kernel/display/ega/ega.cpi \
               $(ROOT)/kernel/display/lcd/lcd.cpi \
               $(ROOT)/kernel/keyboard/keyboard.sys \
               $(ROOT)/kernel/printer/printer.sys \
               $(ROOT)/kernel/printer/4201/4201.cpi \
               $(ROOT)/kernel/printer/4208/4208.cpi \
               $(ROOT)/kernel/printer/5202/5202.cpi \
               $(ROOT)/kernel/smartdrv/smartdrv.sys \
               $(ROOT)/kernel/ramdrive/ramdrive.sys \
               $(ROOT)/kernel/driver/driver.sys \
               $(ROOT)/kernel/memm/memm/emm386.sys \
               $(ROOT)/kernel/himem/himem.sys \
               $(ROOT)/kernel/umbs/umbs.sys

FULL_FILES = $(ROOT)/gwbasic/gwbasic.exe
CPM_FILES  = $(ROOT)/cpm/cpm86/cpm86.exe $(ROOT)/cpm/cpmbdos/cpmbdos.exe

include $(ROOT)/sdk/paths.mk
DEV_BIN = $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe cl.err c1.err c23.err \
          masm.exe link.exe lib.exe nmake.exe tools.ini) \
          $(ROOT)/commands/debug/debug.com $(ROOT)/commands/exe2bin/exe2bin.exe $(ROOT)/edit/edit.exe $(FULL_FILES)
DEV_LIB = $(addprefix $(SDKLIB)/,slibce.lib slibfp.lib em.lib)
# A missing SDK header must fail the build, even with an existing image.
DEV_HEADERS = $(addprefix $(SDKINC)/,assert.h bios.h conio.h ctype.h direct.h \
              dos.h errno.h fcntl.h float.h graph.h io.h limits.h malloc.h math.h \
              memory.h process.h search.h setjmp.h share.h signal.h stdarg.h stddef.h \
              stdio.h stdlib.h string.h time.h varargs.h sys/locking.h sys/stat.h \
              sys/timeb.h sys/types.h sys/utime.h)
DEV_EXAMPLES = $(addprefix $(SDK)/examples/,c/Makefile c/hello.c asm/Makefile asm/hello.asm)

# The four 360 KB file groups also define the two 720 KB volumes.
byname = $(foreach name,$(1),$(filter %/$(name).com %/$(name).exe,$(CMD_FILES)))
SYS1 = $(call byname,edit assign attrib backup chkdsk debug diskcomp diskcopy)
SYS2 = $(call byname,comp edlin exe2bin fastopen fc fdisk find format graftabl graphics help join keyb label deltree move loadfix mem mode more nlsfunc print recover)
EXTRA3 = $(SELECT_FILES) $(filter %/graphics.pro %/ansi.sys %/country.sys %/display.sys,$(EXTRA_FILES))
SYS3 = $(filter-out $(SYS1) $(SYS2) $(call byname,append confview),$(CMD_FILES)) $(EXTRA3)
SYS4 = $(call byname,append confview) $(filter-out $(EXTRA3),$(EXTRA_FILES)) $(FULL_FILES) $(CPM_FILES)

BIN1 = $(filter %/cl.exe %/c1.exe %/c2.exe,$(DEV_BIN))
BIN2 = $(filter %/c3.exe %/cl.err %/c1.err %/c23.err %/masm.exe %/link.exe,$(DEV_BIN))
BIN3 = $(filter-out $(BIN1) $(BIN2),$(DEV_BIN))

SIZES = 1440 720-1 720-2 360-1 360-2 360-3 360-4
SYSTEM = $(addprefix msdos40-,$(addsuffix .img,$(SIZES)))
DEVELOPER = $(addprefix msdos40_dev-,$(addsuffix .img,$(SIZES)))
IMAGES = $(SYSTEM) $(DEVELOPER)
LICENSE_FILES = $(ROOT)/LICENSE.md $(ROOT)/kernel/himem/LICENSE.md $(ROOT)/edit/LICENSE.md \
                $(ROOT)/cpm/LICENSE.md
# Both editions carry the license notices as DOS text on their first disk.
copy_licenses = mcopy -t -i $@.tmp $(ROOT)/LICENSE.md ::MSDOS.LIC; \
                mcopy -t -i $@.tmp $(ROOT)/kernel/himem/LICENSE.md ::HIMEM.LIC; \
                mcopy -t -i $@.tmp $(ROOT)/edit/LICENSE.md ::EDIT.LIC; \
                mcopy -t -i $@.tmp $(ROOT)/cpm/LICENSE.md ::CPM86.LIC

.PHONY: all clean check dist force-images

all: $(IMAGES)

BINARY_ZIPS = ../gwbasic.zip ../edit.zip ../cpm86.zip
DIST_ZIPS = ../disks.zip $(BINARY_ZIPS)

dist: $(DIST_ZIPS)

../gwbasic.zip: $(ROOT)/gwbasic/gwbasic.exe $(ROOT)/gwbasic/LICENSE.md
../edit.zip: $(ROOT)/edit/edit.exe $(ROOT)/edit/LICENSE.md
../cpm86.zip: $(CPM_FILES) $(ROOT)/cpm/LICENSE.md
$(BINARY_ZIPS): Makefile
	zip -qj - $(filter-out Makefile,$^) > $@.tmp
	mv $@.tmp $@

# A mounted floppy may have been written since the build. Package fresh media.
ifneq ($(filter dist,$(MAKECMDGOALS)),)
$(IMAGES) ../disks.zip: force-images
endif

../disks.zip: $(IMAGES) Makefile
	zip -q - $(IMAGES) > $@.tmp
	mv $@.tmp $@

# Bind each target to its own inputs and geometry.
define volume
$(1): FILES := $(3)
$(1): SIZE := $(2)
$(1): $(3) $(MAKEFILE_LIST)
endef

$(eval $(call volume,msdos40-1440.img,1440,$(CMD_FILES) $(EXTRA_FILES) $(FULL_FILES) $(CPM_FILES)))
$(eval $(call volume,msdos40-720-1.img,720,$(SYS1) $(SYS2)))
$(eval $(call volume,msdos40-720-2.img,720,$(SYS3) $(SYS4)))
$(foreach n,1 2 3 4,$(eval $(call volume,msdos40-360-$(n).img,360,$(SYS$(n)))))

FIRST = msdos40-1440.img msdos40-720-1.img msdos40-360-1.img
$(FIRST): BOOT := yes
$(FIRST): $(BOOTSEC) $(IO_SYS) $(MSDOS) $(COMMAND) config.sys autoexec.bat $(LICENSE_FILES) $(ROOT)/doshelp/doshelp.hlp
msdos40-720-1.img: ROOT_SECTOR := 7
msdos40-360-1.img: ROOT_SECTOR := 5

$(SYSTEM):
	rm -f $@.tmp
	$(MFORMAT) -f $(SIZE) -C $(if $(BOOT),-B $(BOOTSEC)) -i $@.tmp ::
	@if test "$(BOOT)" = yes; then set -e; \
	  mcopy -i $@.tmp $(IO_SYS) ::IO.SYS; mattrib -i $@.tmp +s +h +r ::IO.SYS; \
	  mcopy -i $@.tmp $(MSDOS) ::MSDOS.SYS; mattrib -i $@.tmp +s +h +r ::MSDOS.SYS; \
	  for slot in 0 1; do dd if=/dev/zero of=$@.tmp bs=1 seek=$$(($(ROOT_SECTOR)*512 + slot*32 + 12)) count=10 conv=notrunc 2>/dev/null; done; \
	  mlabel -i $@.tmp ::LABEL; \
	  printf '%-11s' '$(LABEL)' | dd of=$@.tmp bs=1 seek=$$(($(ROOT_SECTOR)*512 + 64)) conv=notrunc 2>/dev/null; \
	  printf '%-11s' '$(LABEL)' | dd of=$@.tmp bs=1 seek=$(LABEL_BOOT) conv=notrunc 2>/dev/null; \
	  mcopy -i $@.tmp $(COMMAND) ::COMMAND.COM; \
	  $(copy_licenses); \
	  mcopy -t -i $@.tmp $(ROOT)/doshelp/doshelp.hlp ::DOSHELP.HLP; \
	  for f in config.sys autoexec.bat; do tr -d '\r' < $$f > $@.txt; mcopy -t -i $@.tmp $@.txt ::$$(echo $$f | tr a-z A-Z); done; \
	fi
	@set -e; for f in $(FILES); do \
	  n=$$(basename "$$f" | tr a-z A-Z); \
	  case $$n in GRAPHICS.PRO|SELECT.PRT) awk '{ sub(/\r$$/,""); printf "%s\r\n", $$0 }' "$$f" > $@.txt; f=$@.txt;; esac; \
	  mcopy -i $@.tmp "$$f" ::$$n; \
	done
	rm -f $@.txt
	mv $@.tmp $@

clean:
	rm -f $(IMAGES) $(DIST_ZIPS) $(addsuffix .tmp,$(IMAGES) $(DIST_ZIPS)) $(addsuffix .txt,$(SYSTEM))

DEV4 = $(DEV_LIB) $(DEV_HEADERS) $(DEV_EXAMPLES)
$(eval $(call volume,msdos40_dev-1440.img,1440,$(DEV_BIN) $(DEV4)))
$(eval $(call volume,msdos40_dev-720-1.img,720,$(BIN1) $(BIN2)))
$(eval $(call volume,msdos40_dev-720-2.img,720,$(BIN3) $(DEV4)))
$(foreach n,1 2 3,$(eval $(call volume,msdos40_dev-360-$(n).img,360,$(BIN$(n)))))
$(eval $(call volume,msdos40_dev-360-4.img,360,$(DEV4)))

DEV_FIRST = msdos40_dev-1440.img msdos40_dev-720-1.img msdos40_dev-360-1.img
$(DEV_FIRST): SETUP := yes
$(DEV_FIRST): $(LICENSE_FILES) $(SDK)/env.bat

$(DEVELOPER):
	rm -f $@.tmp
	$(MFORMAT) -C -f $(SIZE) -v MSDOS40DEV -i $@.tmp ::
	@if test "$(SETUP)" = yes; then set -e; \
	  $(copy_licenses); \
	  mcopy -t -i $@.tmp $(SDK)/env.bat ::ENV.BAT; \
	fi
	@set -e; dirs=" "; for f in $(FILES); do \
	  case $$f in */examples/c/*) dir=EXAMPLES/C;; */examples/asm/*) dir=EXAMPLES/ASM;; \
	    $(SDKINC)/sys/*) dir=INCLUDE/SYS;; $(SDKINC)/*) dir=INCLUDE;; \
	    $(SDKLIB)/*) dir=LIB;; *) dir=BIN;; esac; \
	  for path in "$${dir%%/*}" "$$dir"; do case "$$dirs" in *" $$path "*) ;; \
	    *) mmd -i $@.tmp ::$$path; dirs="$$dirs$$path ";; esac; done; \
	  n=$$(basename "$$f" | tr a-z A-Z); mcopy -i $@.tmp "$$f" ::$$dir/$$n; \
	done
	mv $@.tmp $@

# Test inputs are independent of the lists and transformations used above.
IMAGE_CHECKS = $(addprefix check-,$(IMAGES))
.PHONY: $(IMAGE_CHECKS)
check: $(IMAGE_CHECKS)

$(IMAGE_CHECKS): check-%: % tests/files.txt
	@echo "Checking $<"
	@set -e; mkdir -p tests/work; work=$$(mktemp -d tests/work/check.XXXXXX); \
	trap 'rm -rf "$$work"' EXIT; \
	case $< in msdos40_dev-*) edition=dev;; *) edition=sys;; esac; \
	case $< in \
	  *-1440.img)  size=1440; groups=1234;; \
	  *-720-1.img) size=720; groups=12;; \
	  *-720-2.img) size=720; groups=34;; \
	  *-360-*.img) size=360; groups=$(lastword $(subst -, ,$(basename $<)));; \
	esac; \
	test "$$(wc -c < $<)" -eq $$((size * 1024)) || { echo "$< has the wrong size"; exit 1; }; \
	awk -v ed=$$edition -v groups=$$groups \
	  '$$1 == ed && index(groups, $$2) { print $$3, $$4, $$5 }' tests/files.txt > "$$work/files"; \
	mdir -b -s -a -i $< :: > "$$work/listing"; \
	awk 'NR == FNR { expected["::/" $$1] = 1; next } \
	     /\/$$/ { next } \
	     !($$0 in expected) { print "$< unexpected:", $$0; bad=1 } \
	     { delete expected[$$0] } \
	     END { for (file in expected) { print "$< missing:", file; bad=1 } exit bad }' \
	  "$$work/files" "$$work/listing"; \
	while read -r name file format; do \
	  case $$file in \
	    media/*) src=$${file#media/};; \
	    sdk/bin/*) src=$(SDKBIN)/$${file#sdk/bin/};; \
	    sdk/include/*) src=$(SDKINC)/$${file#sdk/include/};; \
	    sdk/lib/*) src=$(SDKLIB)/$${file#sdk/lib/};; \
	    sdk/*) src=$(SDK)/$${file#sdk/};; *) src=$(ROOT)/$$file;; \
	  esac; \
	  if test -n "$$format"; then \
	    awk '{ sub(/\r$$/,""); print $$0 "\r" }' "$$src" > "$$work/text"; \
	    if test "$$format" = DOS; then printf '\032' >> "$$work/text"; fi; \
	    src=$$work/text; \
	  fi; \
	  mcopy -i $< "::$$name" - > "$$work/actual"; \
	  cmp "$$src" "$$work/actual" || { echo "$< $$name differs from $$file"; exit 1; }; \
	done < "$$work/files"

# mformat rewrites the BPB and serial number. Compare the jump, OEM ID, boot
# code and signature, both labels, and the first two protected root entries.
check:
	@set -e; work=$$(mktemp -d tests/work/boot.XXXXXX); trap 'rm -rf "$$work"' EXIT; \
	{ dd if=$(BOOTSEC) bs=1 count=11; printf '%-11s' MSDOS.401; dd if=$(BOOTSEC) bs=1 skip=54; \
	  for name in 'IO      SYS' 'MSDOS   SYS'; do \
	    printf '%s\047' "$$name"; dd if=/dev/zero bs=10 count=1; \
	  done; printf '%-11s\010' MSDOS.401; } > "$$work/expected" 2>/dev/null; \
	for disk in msdos40-1440.img:19 msdos40-720-1.img:7 msdos40-360-1.img:5; do \
	  image=$${disk%:*}; root=$$(($${disk#*:} * 512)); \
	  { dd if=$$image bs=1 count=11; dd if=$$image bs=1 skip=43 count=469; \
	    for slot in 0 1; do dd if=$$image bs=1 skip=$$((root + slot * 32)) count=22; done; \
	    dd if=$$image bs=1 skip=$$((root + 64)) count=12; } > "$$work/actual" 2>/dev/null; \
	  cmp "$$work/expected" "$$work/actual" || { echo "$$image boot sector or root entries differ"; exit 1; }; \
	done
