# CP/M-86 programs on MS-DOS: builds cpm86.exe and cpmbdos.exe.
# The tests need the system floppy of ../media.

SUBDIRS = bdos cpm86 cpmbdos

.PHONY: all clean test test-build $(SUBDIRS) $(addprefix clean-,$(SUBDIRS))

all: $(SUBDIRS)

$(SUBDIRS):
	$(MAKE) -C $@

cpm86 cpmbdos: bdos

clean: $(addprefix clean-,$(SUBDIRS))
	rm -rf tests/work

$(addprefix clean-,$(SUBDIRS)): clean-%:
	$(MAKE) -C $* clean

test-build: all

test: test-build
	tests/run_tests
