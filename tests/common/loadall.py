"""Inspect EMM386's final LOADALL operand on the test harness's QEMU 486."""
import struct
import subprocess
import time

from .guest import command

RAM = 8 * 1024 * 1024


def snapshot(boot, work):
    # The observer signals each #UD through the debug port. It halts at the
    # second fault with the exception frame and the operand still in place.
    status = work / "faults.bin"
    status.touch()
    args = command(boot, monitor="stdio", no_network=True, snapshot=True, memory=RAM >> 20)
    args += ["-debugcon", "file:faults.bin"]
    with (work / "monitor.log").open("wb") as log, subprocess.Popen(
            args, cwd=work, stdin=subprocess.PIPE, stdout=log) as guest:
        try:
            deadline = time.monotonic() + 30
            while guest.poll() is None and time.monotonic() < deadline:
                faults = status.read_bytes()
                if faults == b"VK":
                    guest.communicate(f"stop\ndump-guest-memory fault.elf 0 {RAM}\nquit\n".encode(), timeout=5)
                    if guest.returncode or not (work / "fault.elf").is_file():
                        raise RuntimeError("Cannot dump LOADALL guest state, see monitor.log")
                    return (work / "fault.elf").read_bytes()
                if faults == b"!":
                    raise RuntimeError("Cannot install the LOADALL test's #UD observer")
                if faults not in (b"", b"V"):
                    raise RuntimeError(f"Unexpected LOADALL #UD sequence: {faults!r}")
                time.sleep(0.02)
            reason = "30 s timeout" if guest.poll() is None else f"QEMU exit {guest.returncode}"
            raise RuntimeError(f"Missing virtual then ring-0 LOADALL faults ({reason}), "
                               f"observed {status.read_bytes()!r}")
        finally:
            if guest.poll() is None:
                guest.kill()


def unpack_snapshot(dump):
    # QEMU's x86 ELF CPU note records *loaded* segment bases and limits.
    # Reloading the descriptors from the guest GDT would miss stale TR/ES.
    if dump[:4] != b"\x7fELF" or dump[4:6] not in (b"\x01\x01", b"\x02\x01"):
        raise RuntimeError("Expected a little-endian ELF guest dump")
    if dump[4] == 2:
        table, stride, count = struct.unpack_from("<Q14xHH", dump, 32)
        header = "<I4xQ8xQQ"
    else:
        table, stride, count = struct.unpack_from("<I10xHH", dump, 28)
        header = "<II4xII"
    ram = bytearray(RAM)
    state = None
    for i in range(count):
        kind, start, addr, size = struct.unpack_from(header, dump, table + i * stride)
        end = start + size
        if end > len(dump):
            raise RuntimeError("Truncated LOADALL guest dump")
        if kind == 1 and addr + size <= RAM:  # PT_LOAD, physical memory
            ram[addr:addr+size] = dump[start:end]
        elif kind == 4:                      # PT_NOTE, 4-byte alignment
            while start < end:
                name, length = struct.unpack_from("<II", dump, start)
                start += 12
                desc = start + ((name + 3) & ~3)
                if desc + length > end:
                    raise RuntimeError("Truncated LOADALL guest note")
                if dump[start:start+name] == b"QEMU\0":
                    state = dump[desc:desc+length]
                start = desc + ((length + 3) & ~3)
    if not state or len(state) < 400 or struct.unpack_from("<II", state) != (1, len(state)):
        raise RuntimeError("Missing or unsupported QEMU x86 CPU state (expected version 1)")
    return state, ram


def check_operand(state, ram, fallback, cpu):
    # QEMUCPUState v1: version/size, 18 64-bit registers, ten segment
    # records (CS DS ES FS GS SS LDT TR GDT IDT), then the control registers.
    def segment(index):
        return struct.unpack_from("<II8xQ", state, 8 + 18 * 8 + index * 24)

    offset, sp = struct.unpack_from("<QQ", state, 8 + 5 * 8)  # EDI, ESP
    cr0, = struct.unpack_from("<Q", state, 8 + 18 * 8 + 10 * 24)
    _, _, stack = segment(5)
    _, _, gdt = segment(8)
    ip, cs, flags = struct.unpack_from("<III", ram, stack + (sp & 0xffff))
    if cs != 0x48 or flags & 0x20000:
        raise RuntimeError(f"Expected a ring-0 monitor fault, got CS={cs:#x}, EFLAGS={flags:#x}")
    # Monitor code and TSS backing are identity mapped.
    code = gdt + cs
    pc = int.from_bytes(ram[code+2:code+5], "little") + (ram[code+7] << 24) + ip
    if ram[pc:pc+2] != b"\x0f\x07":
        raise RuntimeError(f"Unexpected ring-0 invalid opcode at {pc:#x}")
    es, data_limit, base = segment(2)
    tr, tss_limit, tss_base = segment(7)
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
    expected_cr0 = (cr0 & (0x80000011 if cpu == 386 else ~0xe)) | 4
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
        subprocess.run(["nasm", "-f", "bin", *flags, root / "tests/common/loadall.asm", "-o", probe], check=True)
        subprocess.run(["mcopy", "-o", "-i", boot, config, batch, probe, "::"], check=True)
        state, ram = unpack_snapshot(snapshot(boot, work))
        check_operand(state, ram, fallback, cpu)
