"""Inspect EMM386's final LOADALL operand on the test harness's QEMU 486."""
import re
import struct
import subprocess
import time


def loadall_fault(trace, guest):
    # QEMU logs the saved registers before delivering #UD. Consume the log
    # incrementally so a busy guest cannot overwrite the observation.
    pending = ""
    deadline = time.monotonic() + 30
    with trace.open() as stream:
        while guest.poll() is None and time.monotonic() < deadline:
            chunk = stream.read(256 * 1024)
            if not chunk:
                time.sleep(0.02)
                continue
            pending += chunk
            start = pending.find("v=06 e=0000 i=0 cpl=0 ")
            if start < 0:
                pending = pending[-80:]
                continue
            pending = pending[start:]
            end = re.search(r"^CR0=[0-9a-f]+ ", pending, re.M)
            if end:
                return pending[:end.end()]
    raise RuntimeError("EMM386 did not reach its ring-0 LOADALL on the QEMU 486")


def check_operand(registers, ram, fallback, cpu):
    def reg(name):
        return int(re.search(rf"\b{name}=([0-9a-f]+)", registers)[1], 16)

    def segment(name):
        fields = re.search(rf"^{name}\s*=([0-9a-f]+) ([0-9a-f]+) ([0-9a-f]+)", registers, re.M)
        return tuple(int(field, 16) for field in fields.groups())

    pc = reg("pc")  # EMM386 code and its TSS backing are identity mapped.
    if ram[pc:pc+2] != b"\x0f\x07":
        raise RuntimeError(f"Unexpected ring-0 invalid opcode at {pc:#x}")
    es, base, data_limit = segment("ES")
    tr, tss_base, tss_limit = segment("TR")
    offset = reg("EDI")
    if es != 0x30 or tr != 0x28 or base != tss_base:
        raise RuntimeError("LOADALL operand does not use the monitor's TSS data alias")
    bitmap = struct.unpack_from("<H", ram, base + 0x66)[0]
    if tss_limit != bitmap + 8192 or ram[base + tss_limit] != 0xff:
        raise RuntimeError("Hardware TSS limit must end at the I/O bitmap terminator")
    address = base + offset
    if offset <= tss_limit or address % 4 or offset + 511 > data_limit:
        raise RuntimeError("The aligned 512-byte LOADALL operand must fit beyond the hardware TSS")
    low, high = (0, 0x100000) if fallback else (0x110000, len(ram))
    if not low <= address <= high - 512:
        raise RuntimeError(f"Unexpected LOADALL backing address {address:#x} (fallback={fallback})")
    expected_cr0 = (reg("CR0") & (0x80000011 if cpu == 386 else ~0xe)) | 4
    expected = (expected_cr0, 0x23203, 0x1234, 0x5678)
    observed = struct.unpack_from("<4I", ram, address)
    if observed != expected:
        raise RuntimeError(f"{cpu} LOADALL CR0/EFLAGS/EIP/EDI: got {tuple(map(hex, observed))}, "
                           f"expected {tuple(map(hex, expected))}")
    print(f"PASS {cpu} LOADALL register image at {address:#x}, TSS limits OK")


def check_loadall(root, folder, boot, drivers, fallback):
    config = folder / "config.sys"
    config.write_bytes("\r\n".join([*drivers, "device=emm386.sys", ""]).encode())
    batch = folder / "autoexec.bat"
    batch.write_bytes(b"@echo off\r\nloadall\r\n")
    for cpu in (286, 386):
        work = folder / str(cpu)
        work.mkdir()
        probe = work / "loadall.com"
        flags = ["-DINPUT286"] if cpu == 286 else []
        subprocess.run(["nasm", "-f", "bin", *flags, root / "test/loadall.asm", "-o", probe], check=True)
        subprocess.run(["mcopy", "-o", "-i", boot, config, batch, probe, "::"], check=True)
        trace = work / "cpu.log"
        trace.touch()
        args = ["qemu-system-i386", "-machine", "pc,accel=tcg", "-cpu", "486", "-m", "8",
                "-display", "none", "-serial", "none", "-monitor", "stdio", "-nic", "none",
                "-snapshot", "-boot", "a", "-no-reboot", "-d", "int", "-D", str(trace),
                "-drive", f"file={boot},if=floppy,format=raw"]
        with subprocess.Popen(args, cwd=work, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL) as guest:
            try:
                registers = loadall_fault(trace, guest)
                guest.communicate(b'stop\npmemsave 0 0x800000 "ram.bin"\nquit\n', timeout=5)
            finally:
                if guest.poll() is None:
                    guest.kill()
        check_operand(registers, (work / "ram.bin").read_bytes(), fallback, cpu)
