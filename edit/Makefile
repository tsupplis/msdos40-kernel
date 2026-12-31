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
TEST_OBJS = tests/work/testfile.obj tests/work/testplat.obj tests/work/testsave.obj
FAULT_OBJS = tests/work/edcore.obj tests/work/docfile.obj tests/work/fsave.obj
TEST_EXES = tests/work/testfile.exe tests/work/testsave.exe
BENCH = tests/work/bench.exe
BENCH_OBJ = tests/work/bench.obj
OLD_TEST_FILES = testfile.obj testfile.exe testsave.obj testsave.exe

.DELETE_ON_ERROR:
.PHONY: all clean test test-build bench
all: edit.exe

$(OBJS): %.obj: %.c $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe)
	$(CL) $(CFLAGS) -Fo$@ $< -- PATH='D:\'

tests/work:
	mkdir -p $@

$(TEST_OBJS) $(BENCH_OBJ): tests/work/%.obj: tests/%.c $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe) | tests/work
	$(CL) $(CFLAGS) -I. '-Fotests\work\$*.obj' 'tests\$*.c' -- PATH='D:\'

# Substitute only the calls under test. Keep CL's DOS command line below 128 bytes.
tests/work/edcore.obj: FAULTS = -Dmalloc=t_alloc -Drealloc=tgrow
tests/work/docfile.obj: FAULTS = -Dfread=tread -Drealloc=tgrow -Dfclose=tcls -Dfwrite=twr
tests/work/fsave.obj: FAULTS = -Drename=faulty_rename
$(FAULT_OBJS): tests/work/%.obj: %.c $(MAKEFILE_LIST) $(addprefix $(SDKBIN)/,cl.exe c1.exe c2.exe c3.exe) | tests/work
	cd tests/work && $(CL) $(CFLAGS) $(FAULTS) '..\..\$*.c' -- PATH='D:\'

edit.exe: $(OBJS) $(MAKEFILE_LIST)
	$(LINK) '/STACK:8192 edit+edcore+edview+edcmd+docfile+screen+fsave,edit,NUL,F:\clibce;'

edcore.obj edview.obj edcmd.obj edit.obj docfile.obj tests/work/edcore.obj tests/work/docfile.obj tests/work/testfile.obj $(BENCH_OBJ): edcore.h
edview.obj edcmd.obj tests/work/testfile.obj: edview.h
edcmd.obj edit.obj tests/work/testfile.obj: edcmd.h
docfile.obj edcmd.obj edit.obj tests/work/docfile.obj tests/work/testfile.obj $(BENCH_OBJ): docfile.h
edview.obj edcmd.obj edit.obj tests/work/testfile.obj: screen.h
edcore.obj edview.obj edcmd.obj docfile.obj tests/work/edcore.obj tests/work/docfile.obj: profile.h
docfile.obj tests/work/docfile.obj: fsave.h
tests/work/testfile.obj tests/work/testplat.obj: tests/testplat.h
screen.obj: screen.h
fsave.obj tests/work/fsave.obj tests/work/testsave.obj: fsave.h

$(OBJS) $(TEST_OBJS) $(FAULT_OBJS) $(BENCH_OBJ): $(SDKINC)/string.h
$(filter-out screen.obj,$(OBJS)) $(TEST_OBJS) $(FAULT_OBJS) $(BENCH_OBJ): $(SDKINC)/stdio.h
edit.obj edcore.obj docfile.obj fsave.obj $(TEST_OBJS) $(FAULT_OBJS): $(SDKINC)/stdlib.h
docfile.obj fsave.obj tests/work/docfile.obj tests/work/fsave.obj: $(SDKINC)/errno.h
edit.obj fsave.obj tests/work/fsave.obj: $(SDKINC)/io.h
tests/work/testsave.obj: $(SDKINC)/io.h
edit.obj: $(addprefix $(SDKINC)/,process.h dos.h signal.h)
fsave.obj tests/work/fsave.obj: $(addprefix $(SDKINC)/,fcntl.h sys/types.h sys/stat.h)
fsave.obj screen.obj tests/work/fsave.obj: $(SDKINC)/dos.h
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
tests/work/testfile.exe: tests/work/testfile.obj tests/work/testplat.obj tests/work/edcore.obj tests/work/docfile.obj edview.obj edcmd.obj screen.obj fsave.obj $(MAKEFILE_LIST)
	cd tests/work && $(LINK) '/STACK:8192 testfile+testplat+edcore+docfile+..\..\edview+..\..\edcmd+..\..\screen+..\..\fsave,testfile,NUL,F:\clibce;'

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
