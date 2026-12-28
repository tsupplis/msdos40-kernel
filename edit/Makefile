ROOT ?= $(CURDIR)/..
include $(ROOT)/sdk/paths.mk
export EMU2_DRIVE_D = $(abspath $(SDKBIN))
export EMU2_DRIVE_E = $(abspath $(SDKINC))
export EMU2_DRIVE_F = $(abspath $(SDKLIB))
export EMU2_DRIVE_C ?= $(ROOT)

EMU2 ?= emu2
CL = $(EMU2) $(SDKBIN)/cl.exe
LINK = $(EMU2) $(SDKBIN)/link.exe
CFLAGS = -c -AC -Os -W3 -I'E:\'

OBJS = edit.obj edcore.obj edview.obj edcmd.obj docfile.obj screen.obj fsave.obj
TEST_OBJS = tests/work/testfile.obj tests/work/testsave.obj
FAULT_OBJS = tests/work/edcore.obj tests/work/docfile.obj tests/work/fsave.obj
TEST_EXES = $(TEST_OBJS:.obj=.exe)
BENCH = tests/work/bench.exe
BENCH_OBJ = tests/work/bench.obj
OLD_TEST_FILES = $(notdir $(TEST_OBJS) $(TEST_EXES))

.DELETE_ON_ERROR:
.PHONY: all clean test test-build bench
all: edit.exe

$(OBJS): %.obj: %.c $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) $(CFLAGS) -Fo$@ $< -- PATH='D:\'

tests/work:
	mkdir -p $@

$(TEST_OBJS) $(BENCH_OBJ): tests/work/%.obj: tests/%.c $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe) | tests/work
	$(CL) $(CFLAGS) -I. '-Fotests\work\$*.obj' 'tests\$*.c' -- PATH='D:\'

# Substitute only the calls under test. Using fgetc for READ_BYTE gives the
# injected reader its stdio prototype. Keep CL's DOS command line below 128 bytes.
tests/work/edcore.obj: FAULTS = -Dmalloc=t_alloc -Drealloc=t_grow
tests/work/docfile.obj: FAULTS = -DREAD_BYTE=fgetc -Dfgetc=t_get -Drealloc=t_grow -Dfclose=t_close -Dfwrite=t_write
tests/work/fsave.obj: FAULTS = -Drename=faulty_rename
$(FAULT_OBJS): tests/work/%.obj: %.c $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe) | tests/work
	cd tests/work && $(CL) $(CFLAGS) $(FAULTS) '..\..\$*.c' -- PATH='D:\'

edit.exe: $(OBJS) $(MAKEFILE_LIST)
	$(LINK) '/STACK:8192 edit+edcore+edview+edcmd+docfile+screen+fsave,edit,NUL,F:\clibce;'

edit.obj edcore.obj edview.obj edcmd.obj tests/work/edcore.obj tests/work/testfile.obj: editor.h screen.h fsave.h
$(BENCH_OBJ): editor.h fsave.h
edcore.obj edview.obj edcmd.obj tests/work/edcore.obj: profile.h
docfile.obj tests/work/docfile.obj: editor.h fsave.h
screen.obj: screen.h
fsave.obj tests/work/fsave.obj tests/work/testsave.obj: fsave.h

$(OBJS) $(TEST_OBJS) $(FAULT_OBJS) $(BENCH_OBJ): $(SDKINC)/string.h
$(filter-out screen.obj,$(OBJS)) $(TEST_OBJS) $(FAULT_OBJS) $(BENCH_OBJ): $(SDKINC)/stdio.h
edit.obj edcore.obj docfile.obj fsave.obj $(TEST_OBJS) $(FAULT_OBJS): $(SDKINC)/stdlib.h
edit.obj docfile.obj fsave.obj tests/work/docfile.obj tests/work/fsave.obj: $(SDKINC)/errno.h $(SDKINC)/io.h
$(TEST_OBJS): $(SDKINC)/io.h
edit.obj: $(SDKINC)/process.h
fsave.obj tests/work/fsave.obj: $(addprefix $(SDKINC)/,fcntl.h sys/types.h sys/stat.h)
fsave.obj screen.obj tests/work/fsave.obj tests/work/testfile.obj: $(SDKINC)/dos.h
screen.obj: $(SDKINC)/bios.h
edit.exe $(TEST_EXES) $(BENCH): $(SDKBIN)/link.exe $(SDKLIB)/clibce.lib

# testfile injects allocation and stream failures. testsave exercises rename rollback.
test-build: edit.exe $(TEST_EXES) $(BENCH)
ifneq ($(wildcard $(OLD_TEST_FILES)),)
	$(RM) $(OLD_TEST_FILES)
endif

test: test-build
	python3 tests/test_emu2_file.py
	python3 tests/test_emu2_save.py

# Link the command loop without DOS startup. A direct call back into edit.obj
# would introduce a cycle and must fail here as an unresolved external.
tests/work/testfile.exe: tests/work/testfile.obj tests/work/edcore.obj tests/work/docfile.obj edview.obj edcmd.obj screen.obj fsave.obj $(MAKEFILE_LIST)
	cd tests/work && $(LINK) '/STACK:8192 testfile+edcore+docfile+..\..\edview+..\..\edcmd+..\..\screen+..\..\fsave,testfile,NUL,F:\clibce;'

tests/work/testsave.exe: tests/work/testsave.obj tests/work/fsave.obj
	$(LINK) 'tests\work\testsave+tests\work\fsave,tests\work\testsave,NUL,F:\clibce;'

# Link the production engine without commands or a view during test-build.
# Only the explicit bench target measures elapsed time.
$(BENCH): $(BENCH_OBJ) edcore.obj docfile.obj fsave.obj $(MAKEFILE_LIST)
	$(LINK) '/STACK:8192 tests\work\bench+edcore+docfile+fsave,tests\work\bench,NUL,F:\clibce;'

bench: $(BENCH)
	EMU2="$(EMU2)" python3 tests/bench.py $(BENCH)

clean:
	rm -f $(OBJS) $(TEST_OBJS) $(FAULT_OBJS) $(TEST_EXES) $(BENCH_OBJ) $(BENCH) edit.exe
	$(RM) $(OLD_TEST_FILES)
.NOTPARALLEL:
