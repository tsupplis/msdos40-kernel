"""Declare each regression job and its inputs once, in scheduling order."""
from functools import lru_cache
import hashlib
import os
from pathlib import Path
import shutil
import sys


root = Path(__file__).resolve().parents[2]
media = {}
for line in (root / "media/tests/files.txt").read_text().splitlines():
    if line.startswith("sys "):
        _, _, name, source, *_ = line.split()
        media[name] = source

command_boot = "IO.SYS MSDOS.SYS COMMAND.COM MODE.COM"
boot = command_boot + " CONFIG.SYS AUTOEXEC.BAT"
memory = "HIMEM.SYS UMBS.SYS SMARTDRV.SYS RAMDRIVE.SYS"
memdisk = "memdisk.py cacheio.asm ramio.asm xmshold.asm"
assembler = "hmaprobe.py sdk/bin/masm.exe sdk/bin/link.exe"
hma = assembler + " hmaio.asm kernel/dos/msdos.map kernel/bios/msbio.map"
himem = "pce/pcehimem.sys"
basic = "gwbasic.py gwlang.bas gwprog.txt"
audit = "gwaudit.py gwcases.txt gwaudit.jsonl gwbasic/EQUIVALENCE.md gwbasic/gwbasic.ref"
jobs = {}
command_files = {}


def add(name, programs="", fixtures="", tools=""):
    """DOS filenames, test files and host tools. None means the whole floppy."""
    if name in jobs:
        raise SystemExit(f"Duplicate test {name}")
    jobs[name] = programs, fixtures, tools


def command(name, programs="", fixtures="", tools=""):
    """The same DOS file list drives both scratch image creation and hashing."""
    command_files[name] = programs
    add("test_pce_" + name, programs, "run_pce " + fixtures, "mattrib " + tools)


add("test_emu2_cmdhelp")
add("test_emu2_exe2bin", "EXE2BIN.EXE")
add("test_emu2_comp", "COMP.COM")
add("test_emu2_sort", "SORT.EXE")

# Put long PCE jobs first. Reference-only jobs are filtered at selection time.
add("test_pce_gwaudit.quick", "GWBASIC.EXE",
    audit + " run_pce gwchild.asm gwdev.asm gwdmath.bas gwnested.bas gwcts.bas",
    "mdir mmd mtype nasm")
add("test_pce_gwaudit.editor", "GWBASIC.EXE",
    audit + " gweditpce.py console.py gwnested.bas gwdev.asm", "mdir mformat mmd mtype nasm")
for mode in ("ramdrive", "refusal", "cache"):
    add("test_pce_memdisk." + mode, memory, memdisk + " result.asm", "mformat mtype nasm")
for mode, programs in (("blocks", "UMBS.SYS"), ("discovery", "UMBS.SYS"),
                       ("legacy", ""), ("layout", "FIND.EXE")):
    add("test_pce_himem_at." + mode, "HIMEM.SYS " + programs,
        hma + " xmsemb.asm xmsdisc.asm result.asm xmshma.asm xmsmove.asm xmsa20.asm",
        "emu2 mtype nasm")
add("test_pce_install", None, "console.py selren.asm xmshma.asm result.asm", "mdir mformat mtype nasm")
add("test_pce_debug", "DEBUG.COM", "dbgtail.asm dbgrderr.asm", "mattrib mdir mformat mmd mtype nasm")
add("test_pce_editsafe", "EDIT.EXE", "console.py", "mdir mformat mtype")
add("test_pce_screenedit", "EDIT.EXE", "console.py", "mattrib mdir mformat mtype")
add("test_pce_gwbasic.ega", "GWBASIC.EXE", "run_pce gwvideo.bas", "mtype")
add("test_pce_gwbasic.vga", "GWBASIC.EXE SHARE.EXE",
    "run_pce gwvideo.bas gwpath.bas gwcom.bas gwfile.bas " + basic, "mtype mattrib nasm")

command("attrib", "ATTRIB.EXE")
command("comp", "COMP.COM")
add("test_pce_dir_mem", None, "run_pce " + himem, "mattrib mmd mtype")
command("direxist", tools="mmd")
command("fdisk", "FDISK.EXE", "fdwrfail.asm commands/fdisk/fdboot.bin", "nasm pce-img")
command("format", "FORMAT.COM", "fatseed.asm fatfail.asm", "nasm")
command("loadfix", "LOADFIX.COM", "lfprobe.asm " + himem, "nasm")
command("restore", "RESTORE.COM BACKUP.COM ATTRIB.EXE FORMAT.COM", tools="mtype")
add("test_pce_rtc", "", "y2krtc.asm " + assembler, "emu2")
command("switches", "DISKCOPY.COM FIND.EXE", "vfytrack.asm", "nasm")
command("xcopycmd", "XCOPY.EXE", tools="mdir mtype")
command("y2k", "XCOPY.EXE BACKUP.COM RESTORE.COM FORMAT.COM COUNTRY.SYS", tools="mtype")
command("chkdsk", "CHKDSK.COM RECOVER.COM", "fatseed.asm fatfail.asm", "mdir mtype nasm pce-img")
command("command", "", "cmdio.asm copyio.asm", "mdir mmd mtype nasm")
command("setver", "SETVER.COM", "verquery.asm " + himem, "mtype nasm")
command("xcopy", "XCOPY.EXE GWBASIC.EXE", "xcpfault.asm", "mdir mmd mtype nasm")
command("keyb", "KEYB.COM KEYBOARD.SYS", "keybhand.asm", "mtype nasm")
command("nlsfunc", "NLSFUNC.EXE COUNTRY.SYS",
    "kernel/country/mkcntry.exe nlsowner.asm nlsquery.asm nlsset.asm xcpfault.asm", "mtype nasm")
command("replace", "REPLACE.EXE APPEND.EXE", "kernel/country/mkcntry.exe xcpfault.asm repcrit.asm",
        "mdir mmd mtype nasm")
add("test_pce_harddisks.fastopen", "FASTOPEN.EXE MEM.EXE", "run_pce " + himem, "mtype pce-img")
add("test_pce_himem", "HIMEM.SYS EMM386.SYS",
    "run_pce hmaprobe.py xmsdisc.asm hmaowner.asm " + himem, "mtype nasm")
add("test_pce_bootmenu", "", "console.py " + himem, "mdel mmd mtype")
add("test_pce_placement", "", "run_pce tblplace.asm " + himem, "nasm")
for mode, programs, probes in (
        ("high", "", "procabrt.asm"), ("near", "", ""), ("far", "RAMDRIVE.SYS", ""),
        ("umb", "", ""), ("upperfallback", "UMBS.SYS", ""), ("fragmented", "UMBS.SYS", "")):
    add("test_pce_hma." + mode, "SHARE.EXE " + programs,
        f"run_pce hmasvc.asm lockio.asm umbcheck.asm {himem} {hma} {probes}", "emu2 mtype nasm")
add("test_pce_dir32.near", "MEM.EXE SHARE.EXE", "run_pce " + hma, "emu2 mtype pce-img")
add("test_pce_dir32.high", "MEM.EXE SHARE.EXE", f"run_pce {hma} file32.py file32.asm {himem}",
    "emu2 mtype pce-img nasm")
for mode, probe in (("high", himem), ("near", "fatwrite.asm")):
    add("test_pce_fat16." + mode, "FC.EXE MOVE.EXE", f"run_pce fatcount.asm {hma} {probe}",
        "emu2 mdir mtype nasm pce-img")
for mode, programs, tools in (
        ("one", "MEM.EXE", ""), ("two", "", ""), ("four", "", ""), ("gap", "", ""),
        ("extended", "", ""), ("logical", "MEM.EXE", ""), ("limit", "", "mdir"),
        ("chains", "", ""), ("primaries", "", ""), ("mixed", "", ""),
        ("format", "FORMAT.COM", "mdir"), ("fdisk", "FDISK.EXE", "")):
    add("test_pce_harddisks." + mode, programs, "run_pce", "mtype pce-img " + tools)
for mode in ("low", "high"):
    add("test_pce_ifs." + mode, "SHARE.EXE", "run_pce kernel/dos/msdos.map ifsprobe.asm " + himem,
        "mtype nasm")
add("test_pce_edit.high", "", f"console.py editbuf.asm win386.asm {hma} {himem}", "emu2 mtype nasm")
add("test_pce_gwaudit.share", "GWBASIC.EXE SHARE.EXE", audit + " run_pce", "mdir mmd mtype")
add("test_pce_gwega", "GWBASIC.EXE", "run_pce gwbasic/gwbasic.ref gw64k.bas gwvga.bas", "mtype")
add("test_pce_gwnpx", "GWBASIC.EXE", "run_pce gwbasic.py gwmbf.py gwdarith.bas gwdmath.bas", "mtype")


def batch(case, programs="", fixtures="", tools=""):
    add("test_pce_batch_" + case, programs, "run_pce " + fixtures, tools)


batch("c_backup", None)
batch("c_batch")
batch("c_confvw", "CONFVIEW.EXE FIND.EXE")
batch("c_debug", "DEBUG.COM")
batch("c_deltree", "DELTREE.EXE SUBST.EXE")
batch("c_files", None)
batch("c_format", "FORMAT.COM FIND.EXE CHKDSK.COM SYS.COM FC.EXE")
batch("c_keyb", "KEYB.COM KEYBOARD.SYS")
batch("c_misc", "FDISK.EXE GRAPHICS.COM GRAPHICS.PRO MEM.EXE")
batch("c_move", "MOVE.EXE DELTREE.EXE ATTRIB.EXE FIND.EXE DOSHELP.HLP HELP.COM")
batch("c_pceems", "MEM.EXE FIND.EXE", himem + " pce/pceemm.sys")
batch("c_sysinf", "MEM.EXE GRAFTABL.COM")
batch("c_win386", "", "win386.asm", "nasm")
batch("d_ansi", "ANSI.SYS MEM.EXE", "ansicurs.asm", "nasm")
batch("d_countr", "COUNTRY.SYS")
batch("d_disply", "DISPLAY.SYS EGA.CPI")
batch("d_driver", "DRIVER.SYS MEM.EXE FIND.EXE", "drvparms.asm", "nasm")
batch("d_printr", "PRINTER.SYS 4201.CPI PRINT.COM SELECT.EXE")
batch("d_ramdrv", "RAMDRIVE.SYS CHKDSK.COM FC.EXE")


add("test_qemu_debug", "HIMEM.SYS EMM386.SYS DEBUG.COM", "", "mformat")
add("test_qemu_himem", "HIMEM.SYS", "xmsemb.asm", "mtype nasm")
add("test_qemu_memdisk", memory + " EMM386.SYS", memdisk + " ramfail.asm ramframe.asm", "mformat mtype nasm")
add("test_qemu_confview", "HIMEM.SYS CONFVIEW.EXE", "cvprobe.asm", "mtype nasm")


def ems(mode, fixtures="", programs="", tools=""):
    drivers = "EMM386.SYS" if mode == "noxms" else "EMM386.SYS HIMEM.SYS"
    add("test_qemu_ems." + mode, drivers + " " + programs,
        "kernel/dos/msdos.map emshandl.asm emsread.asm " + fixtures, "mformat mtype nasm " + tools)


held = "xmshold.asm emsheld.asm"
high = "xmshold.asm hmaowner.asm emsumb.asm"
monitor = "kernel/memm/memm/emm386.map"
ems("active")
ems("low")
ems("held", held)
ems("noxms")
ems("rollback", held)
ems("limcopyfail", held)
ems("ptfallback", f"{held} {monitor}")
ems("umb", "emsumb.asm")
ems("umbhigh", high)
ems("umbnone")
ems("umbprior", programs="UMBS.SYS")
ems("noems", "xmshold.asm emsumb.asm", "MEM.EXE")
ems("noemshigh", high)
ems("ramhma", f"{high} {hma}", tools="emu2")
ems("noemshma", f"{high} {hma}", tools="emu2")
ems("ramrange", "emsrange.asm")
ems("noemsrange", "emsrange.asm")
ems("raminclude", "emsumb.asm")
ems("emsonlyrange")
ems("framex")
ems("lim40", "lim40.asm")
ems("memems", "memems.asm", "MEM.EXE")
ems("exestack", "lim40.asm", "MEM.EXE", "mren")
ems("vcpi", "vcpi.asm")
ems("vcpiram", "emsumb.asm vcpi.asm")
ems("novcpi", "vcpi.asm")
ems("loadall", "loadall.py loadall.asm")
ems("llfallback", f"{held} loadall.py loadall.asm {monitor}")
for mode in ("winems", "winram", "winnoems", "winpartial"):
    ems(mode, "emswin.asm")
ems("gemcopyfail", held)


def variants(script):
    """Scheduled modes for a multi-case script, excluding manual diagnostics."""
    prefix = script + "."
    return [name[len(prefix):] for name in jobs if name.startswith(prefix)]


def files(*patterns):
    for pattern in patterns:
        yield from sorted(p for p in Path().glob(pattern) if p.is_file())


def fixture(path):
    return path if "/" in path else "tests/common/" + path


def inputs(job):
    yield sys.executable
    yield "tests/common/work.py"
    if job == "cpm":
        yield from files("cpm/*/*.exe", "cpm/build.mk", "cpm/Makefile", "cpm/bdos/*.asm", "cpm/bdos/bdos.inc",
                         "cpm/cpm86/*.asm", "cpm/cpmbdos/*.asm",
                         "cpm/tests/*", "cpm/tests/expected/*", "cpm/tests/programs/*", "cpm/tests/programs/dos/*",
                         "rom/*.rom")
        yield from ("media/msdos40-1440.img", "tests/common/console.py", "tests/common/pcecfg.py",
                    "tests/common/msdos-high.cfg")
        yield tool(os.environ.get("PCE_HEADLESS") or "pce-ibmpc")
        yield from map(tool, "emu2 nasm mcopy mformat".split())
        return
    if job in ("edit", "gwbasic"):
        yield tool(os.environ.get("EMU2") or "emu2")
        yield f"{job}/Makefile"
        yield f"{job}/{job}.exe"
        yield from files(f"{job}/tests/*", f"{job}/tests/work/*.exe")
        if job == "gwbasic":
            yield from files("gwbasic/examples/*.bin", "gwbasic/examples/*.bas", "gwbasic/gwbasic.ref")
            yield from map(fixture, basic.split())
            yield from map(fixture, "gwpath.bas gwmbf.py gwdarith.bas".split())
        return

    programs, fixtures, tools = jobs[job]
    script = job.partition(".")[0]
    yield "tests/run_tests"
    if script.startswith("test_pce_batch_"):
        case = script.removeprefix("test_pce_batch_")
        yield f"tests/cases/{case}.bat"
        yield from files(f"tests/cases/{case}.cfg")
    else:
        yield f"tests/{script}"
    if job.startswith("test_emu2_"):
        yield "tests/common/dos.py"
        if job == "test_emu2_cmdhelp":
            yield tool("emu2")
            yield from files("commands/*/*.com", "commands/*/*.exe")
            yield from ("edit/edit.exe", "doshelp/doshelp.hlp", "commands/command/tdata.asm")
        else:
            yield tool(os.environ.get("EMU2") or "emu2")
            yield media[programs]
        return

    if programs is None:
        yield "media/msdos40-1440.img"
    else:
        yield "boot/bootsec.bin"
        base = command_boot if script.removeprefix("test_pce_") in command_files else boot
        for program in (base + " " + programs).split():
            yield media[program]
    if job.startswith("test_pce_"):
        yield tool(os.environ.get("PCE_HEADLESS") or "pce-ibmpc")
        yield from ("tests/common/pcecfg.py", "tests/common/msdos-high.cfg")
        yield from files("rom/*.rom")
        if "run_pce" in fixtures.split():
            tools += " mformat"
    else:
        yield tool("qemu-system-i386")
        yield "tests/common/guest.py"
    yield from map(fixture, fixtures.split())
    for name in ("mcopy " + tools).split():
        yield tool(name)


def tool(name):
    path = shutil.which(name)
    if not path:
        raise SystemExit(f"Missing test tool: {name}")
    return path


@lru_cache(None)
def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).digest()


def key(job, paths):
    # External disks and custom guest settings bypass the verified input set.
    if job.startswith(("cpm", "test_pce_", "test_qemu_")) and os.environ.get("IMG"):
        return "-"
    if job.startswith("test_pce_") and any(os.environ.get(name) for name in
            ("PCE_VIDEO", "PCE_TEST_CONFIG", "PCE_TEST_FLOPPY_B", "PCE_TEST_HD", "PCE_TEST_BOOT_READONLY", "SECS")):
        return "-"
    result = hashlib.sha256(job.encode())
    for path in sorted(paths):
        result.update(os.fsencode(path) + b"\0" + digest(path))
    value = result.hexdigest()
    stamp = Path("tests/work/passed") / Path(job).name
    if os.environ.get("FORCE") != "1" and stamp.is_file() and stamp.read_bytes() == (value + "\n").encode():
        return "reuse"
    return value


def select(suites):
    """Check all declarations, even those skipped without the GW-BASIC reference."""
    sources = set()
    probes = set()
    selected = []
    for job, (_, fixtures, _) in jobs.items():
        script = job.partition(".")[0]
        if script.startswith("test_pce_batch_"):
            source = Path("tests/cases", script.removeprefix("test_pce_batch_") + ".bat")
        else:
            source = Path("tests", script)
            if not os.access(source, os.X_OK):
                raise SystemExit(f"{job}: missing or nonexecutable test {source}")
        if not source.is_file():
            raise SystemExit(f"{job}: missing test {source}")
        sources.add(source)
        probes.update(Path(fixture(f)) for f in fixtures.split() if f.endswith(".asm"))
        if "gwbasic/gwbasic.ref" in fixtures.split() and not Path("gwbasic/gwbasic.ref").exists():
            continue
        if job.split("_", 2)[1] in suites:
            selected.append(job)
    # This script runs a single manually selected audit case.
    sources.add(Path("tests/test_pce_gwprobe"))
    for path in files("tests/test_*", "tests/cases/*.bat", "tests/common/*.asm"):
        if path not in sources and path not in probes:
            raise SystemExit(f"{path}: missing registration in tests/common/inputs.py")
    for suite in suites:
        if not any(job.startswith(f"test_{suite}_") for job in selected):
            raise SystemExit(f"Empty test suite: {suite}")
    return selected


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Regression requires Python assertions enabled")
    args = sys.argv[1:]
    if args and args[0] in ("--list", "--plan"):
        selected = select(args[1:])
        if args[0] == "--list":
            print(*selected, sep="\n")
            sys.exit(0)
    else:
        selected = args
    for job in selected:
        try:
            print(job, key(job, set(map(str, inputs(job)))))
        except (KeyError, OSError) as exc:
            raise SystemExit(f"{job}: {exc}") from exc
