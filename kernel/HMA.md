# DOS kernel HMA standard

**Progress — 43 whole modules relocatable in DOSCODE.** PROC, ALLOC, CLOSE, BUF, DINFO, CREATE, ROM, MKNODE, FINFO, DUP, DISK, DISK2, DISK3, EXTATTR, FILE, ISEARCH, CPMIO, CPMIO2, ABORT, SEARCH, RENAME, OPEN, FAT, DIR, DIR2, DIRCALL, FCB, FCBIO, FCBIO2, MACRO2, GETSET, PARSE, TIME, DEV, PATH, HANDLE, IOCTL, MACRO, DELETE, LOCK, SHARE, UTIL and SRVCALL. MISC, MISC2, MSCODE and MSCTRLC are partially relocatable.

Count the assembly input that produces the object file. Track included sources under their owning module. The inventory lists the affected service sources since v1.2.0. Update the progress line and inventory together after verification.

## Rules for every module

| Area | Convention |
|---|---|
| Ownership | Keep each service and its implementation in its owning assembly module. Put shared declarations in includes. Assemble and link executable routines from source modules. Use 8.3 filenames for DOS build inputs. |
| Placement | Follow the DOS 6.22 code/data split. Use a shared public code segment named `DOSCODE` for converted routines and keep resident data below A20. LINK establishes internal offsets. SYSINIT tries the HMA when HIGH is requested, then a contiguous upper memory block when UMB is requested, then conventional memory. It preserves offsets and binds external entry pointers. |
| Naming | Keep the established public name and spelling, including DOS service names such as `$OPEN`. Refer to an internal routine by its operation, e.g. `PackName`. Use the same symbol in every placement. Retire its `HMA_` alias, numeric selector and placement vector when the last dependent caller is converted. Name a necessary resident entry for the interface it serves. |
| Internal calls | Within the same linked code segment, use the project's near procedure, call and return conventions across file boundaries. Declare external symbols with the correct distance. A tail jump is valid only when the callee accepts the caller's stack frame and return convention. |
| Data access | Treat CS as the executing code segment. State how DS, ES or SS reaches each resident object. Use SS for kernel data only on paths whose ABI guarantees a DOS stack. Preserve caller-supplied far pointers, including device packets and buffers. |
| Entry and return | Preserve the existing ABI at each public entry: register inputs and outputs, preserved registers, flags (especially carry), stack ownership and return distance. Near calls return near, far calls return far, and interrupt entries follow their documented interrupt-return path. Document exceptions such as consuming a caller's return address. |
| External calls and A20 | Keep resident entry code for interfaces that can execute while A20 is off. Give interrupts, SHARE, redirectors, FASTOPEN and device callbacks an explicit A20 and stack contract. Account for re-entry, error exits and callbacks that abandon a frame. Keep A20 and placement decisions out of service bodies. |
| Build | Use MASM symbols and LINK fixups for internal calls. Each converted group must build without instruction-byte rewriting or a packer selector for those calls. Remove obsolete entries and generated data as their consumers disappear. |

## Conversion procedure

1. Record the existing service name, callers, callees, and ABI. Include indirect and error exits. For EXEC, trace the caller’s BP frame, relocation-table reads, and carry on seek/read failure. Run the behavioral baseline before editing.
2. Decide each call from its endpoints. If both ends move together in `DOSCODE`, declare the callee `NEAR` and use its ordinary name. If an interrupt, driver, or caller outside that segment can enter the service, identify the resident entry and its A20, register, and stack contracts first.
3. Keep the routine in its owning module. Use its existing operation name in every placement (for example, `RelocateExe`). Preserve an established exported name such as `$EXEC`. Use `Ptr` for a new stored pointer when that distinction is needed; reserve `Entry` for an actual entry point. Follow existing public spellings. A numbered selector or an `HMA_` prefix is never the name of a new internal call.
4. Check every segment assumption. Record which register addresses kernel data and which far pointers belong to the caller. Trace success, error, and nonlocal returns back to their original stack frames.
5. Assemble the modules and let LINK resolve their references. Boot places the linked range and rebinds its external entries. Remove the superseded selector, alias, vector and packer entry after their final caller is gone.
6. Inspect the map and the linked call target. Test the same binary in HMA, UMB and conventional memory, review the diff, and run regression. Advance the progress count only when the acceptance checks below pass.

## PROC module

MASM assembles `proc.asm` and its included `exec.asm` into one object. In MISC, `DosCodeModules` has one word pointing to PROC's `ProcEntries`. PROC owns the seven vector/target pairs and their public gateways. Both lists end with a zero word. LINK places the functional code in shared `DOSCODE`; startup selects its placement once.

| Boundary | Contract |
|---|---|
| Entry | INT 21h/4Bh uses the resident `$Exec` gateway to enter `LoadProgram`. Process termination uses `Reset_Version` to enter `ResetExecVersion`. Wait, keep, exit, abort and MSCTRLC's critical-error abort enter the other five gateways on the DOS stack. |
| Internal calls | The EXEC routines and their private seek helper are in `DOSCODE`. LINK resolves normal near calls for allocation bookkeeping, file reads, MZ relocation and version handling. The seek adapter also belongs to this segment. |
| Resident services | `CallResident` calls the boot-bound callback with the resident service offset in the next word. The callback preserves inputs and service results, including carry. In the HMA it releases A20 before calling out and reacquires it on a normal return. |
| Data | The EXEC frame is addressed through BP. DOS tables and version counters remain below A20. DS and ES can point into the caller's or child's address space. |
| Child launch | `StartChild` in `proc.asm` takes the child entry in DS:SI, stack in AX:DI, PSP in DX and initial AX in BX. It changes SS:SP in resident code after the callback has released A20 and transfers directly to the child. |
| Legacy TSR | `Stay_resident` receives INT 27h on the caller's stack and converts DX from bytes to paragraphs before transferring to the DOS dispatcher. |
| Termination | Keep and exit branch directly to `FinishProcess`. The final callback enters resident `reset_environment` in MSCTRLC, which restores the parent stack and returns to its termination address. |
| Boot | The linked `DOSCODE` bytes come from `MSDOS.SYS`. SYSINIT copies them into temporary conventional workspace before DOS initialization reuses that part of the loaded kernel. Boot places the code and reclaims the workspace. A UMB allocation is permanent and uses the far gateway with the body at offset 100h. At build time `fcbpack.exe` reads the MSDOS.SYS link map and module entry lists to emit the conventional vectors, far dispatch table and placement constants for IO.SYS. SYSINIT uses them for temporary boot placement and final binding. All placements execute the same linked bytes. |

`tests/test_pce_hma` runs the same kernel in HMA, UMB and both conventional layouts. It also boots with an HMA request and a UMB-only provider, and with fragmented UMBs that force conventional fallback. It checks EXEC load-and-run, load-only, overlay relocation and errors. It verifies child status after INT 20h, INT 27h and INT 21h functions 00h, 31h and 4Ch. The high layout alone boots again with an unformatted scratch floppy. A child requests Abort in its INT 24h handler and the parent must receive 0200h.

## ALLOC module

`AllocEntries` binds the resident names `arena_free_process`, `$ALLOC`, `$SETBLOCK`, `$DEALLOC` and `$AllocOper` to their implementations in `DOSCODE`. The arena walk, coalescing, fit selection and UMB link management stay in ALLOC. Arena headers remain in the memory blocks they describe.

PROC calls `AllocateBlock`, `ResizeBlock` and `ExecLargest` directly. The last routine has no resident caller or gateway. Critical-section hooks and system-call return routines use the resident callback. The private INT 21h/58FEh request used by MEM reports HMA residency through MISC's linked `QueryDosResidency` routine.

`tests/test_pce_hma` checks allocation, resize, free and the maximum size returned on failed growth. Two consecutive UMB probes must recover the same segment and largest extent after a child exhausts upper memory, falls back to conventional memory and exits.

## CLOSE and BUF

MISC registers `CloseEntries` and `BufEntries`. CLOSE calls BUF directly inside DOSCODE. The redirector can enter CLOSE on an application stack, so its resident callback uses DS for DOSGROUP. BUF keeps its disk transfer area below A20.

The active EMS regression (`tests/test_qemu_ems`) boots the shipped EMM386.SYS with QEMU on a 486 and `BUFFERS=64 /X /L`. It requires QEMU and NASM, checks the kernel cache mode, injects a BIOS read failure, retries, and compares a copied file after shutdown.

## DINFO and CREATE

`DinfoEntries` binds the disk-information gateway. `CreateEntries` binds create, exclusive create, node-error translation and extended-mode setup. CREATE keeps its lookup table in resident TABLE. Its redirector adapters push the attributes immediately before INT 2Fh. DINFO calls the redirector through a resident adapter and reads FAT entries directly in DOSCODE.

## ROM, MKNODE and FINFO

ROM owns cluster allocation, release and traversal. MKNODE calls ROM and BUF directly for cluster and buffer operations. Its node creation and rename bodies share ordinary near entries with the other movable callers. FINFO keeps the INT 2Fh redirector adapters resident, including the stack argument for setting attributes.

## DUP, DISK, DISK2, DISK3 and EXTATTR

DUP uses DS for kernel callbacks during DOS initialization, when SS belongs to the boot caller. Its direct handle entry preserves the caller’s DS and uses the DOS stack segment to obtain DOSGROUP.

DISK calls DISK2’s SETUP directly. The EOF and zero-capacity exits consume the near return address and return to the read or write caller. DISK2 retains resident entries for absolute disk I/O. DUP, DISK3 and EXTATTR have only DOSCODE callers, so their module entry lists are empty. HANDLE calls EXTATTR directly. EXTATTR returns the local attribute size through the saved user registers.

## FILE, ISEARCH, CPMIO and CPMIO2

FILE keeps its indirect open/create and SHARE callbacks resident. ISEARCH owns the local search bodies and calls the resident multiplex adapter for redirector searches. SEARCH remains a separate module.

CPMIO and CPMIO2 keep editor state below A20. OEM function-key dispatch jumps within the movable editor frame. The resident Ctrl-C handler reaches BUFOUT and CRLF through gateways. INT 2Fh/1205h accepts an application stack and uses the DOS character-output dispatcher to write to standard output. The regression checks the emitted character and return. Each editor boot verifies its placement before testing Ctrl-C and prompt recovery.

## ABORT, SEARCH, RENAME, OPEN and FAT

ABORT keeps the redirector and SHARE termination callbacks resident. SEARCH owns the FCB and handle find services. RENAME calls ISEARCH directly to resume a wildcard rename. OPEN keeps network interrupt arguments on the resident stack and uses DS for callbacks from the INT 2Fh SFT interfaces, where SS can belong to the caller. FAT calls BUF directly and routes device I/O and critical errors through resident entries.

## Directory, pathname and FCB services

DIR, DIR2 and DIRCALL share near calls for directory traversal. DIR2 enters FASTOPEN through resident callbacks. INT 2Fh/1223h receives DOSGROUP in DS and ES on the caller’s stack. FCB keeps character classification in DOSCODE and uses the resident country table for multiplex uppercase on the caller’s stack. MACRO2 calls the linked path and FCB routines. FCBIO and FCBIO2 select record reads, writes, opens and creates with near calls. SHARE callbacks remain resident.

## DEV

DEV keeps request construction (`SETREAD` and `SETWRITE`), character I/O, device open/close and secondary-cache handling in DOSCODE. Resident callers enter through the four gateways in `DevEntries`. `CallDeviceDriver` calls strategy and interrupt from resident code with DS:SI pointing to the device header and ES:BX to the request packet. INT 2Fh/120Ch and process initialization supply DOSGROUP in DS for device open on a caller-owned stack.

The placement probe opens a mock character device on the application stack and checks its strategy and interrupt entries. All six placement scenarios and both EMS tests passed. Full regression passed all 34 jobs.

## PATH

The four INT 21h directory services (39h, 3Ah, 3Bh and 47h) enter through `PathEntries`. MKDIR and RMDIR share pathname validation and then call their DIRCALL routines directly. RENAME calls PATH’s length check directly. Directory strings, CDS records and the caller’s get-directory buffer stay below A20 or in caller-owned memory.

The four public gateways occupy 52 B in resident CODE. Six former internal gateways in DIRCALL, DIR2 and MACRO2 lost their last callers. In a PCE boot with `DOS=HIGH,UMB` and PCEHIMEM, the largest executable block increased from 621,392 to 621,760 B (+368 B).

## HANDLE

Nine resident gateways in `HandleEntries` bind the handle services. EXEC, ABORT and FILE call their movable bodies directly. Read and write share buffer setup and select the operation with a relative near jump. The job file tables belong to the PSP or its allocated block. SHARE timestamp updates and network seek and extended-attribute calls enter through resident adapters. INT 2Fh multiplex close, seek and read (1227h–1229h) use the HANDLE gateways on the DOS stack. For an application stack, INT 21h selects the DOS stack before dispatch.

With `DOS=HIGH,UMB` and PCEHIMEM, moving HANDLE increased the largest executable block from 621,760 to 622,416 B (+656 B). All six placement scenarios passed, including handle-table growth and shrinkage, forced duplication, timestamps, invalid handles and SHARE.

## IOCTL

`IoctlEntries` binds INT 21h/44h to `DeviceControl`. SRVCALL calls `IsRemoteSft` directly, as do other DOSCODE callers. The driver request packet stays in DOSGROUP. The resident redirector adapter pushes the original IOCTL function immediately before INT 2Fh/112Bh. The drive-sharing query calls INT 2Ah from resident code.

INT 2Fh/122Bh uses the existing NLS stack check. Application callers reach IOCTL through INT 21h, which selects the DOS stack. NLSFUNC callers already on that stack retain their saved register frame. With the same `DOS=HIGH,UMB` boot, the largest executable block grew from 622,416 to 623,216 B (+800 B).

## MACRO

`MacroEntries` binds drive assignment, network user services and the three INT 2Fh drive services. Multiplex callers retain their application stack. The resident entries supply DOSGROUP in ES for CDS lookup (1217h) and drive mapping (1219h), or in DS for CDS initialization (121Fh). The CDS and DPB stay below A20. The two redirector adapters stack the original function before invoking INT 2Fh.

With the same `DOS=HIGH,UMB` boot, the largest executable block grew from 623,216 to 623,504 B (+288 B). The six placement tests exercise the multiplex calls, the redirector stack arguments and error 15 for an absent physical drive in server mode.

## DELETE

File and FCB unlink, rename access checks, and the FASTOPEN/FASTSEEK helpers now use near calls within DOSCODE. All functional callers are movable, so `DeleteEntries` is empty. The cache dispatch and SHARE slot 13 stay resident. Absolute disk I/O can call `Fast_Dispatch` on its original stack. Network deletion calls the resident multiplex adapter.

Nine gateways lost their last resident caller. With the same `DOS=HIGH,UMB` boot, the largest executable block grew from 623,504 to 624,208 B (+704 B).

## LOCK

INT 21h/5Ch enters through the single `LockEntries` gateway. Disk and FCB routines call the lock checks directly in DOSCODE. The DOS stack segment addresses the resident range passed to SHARE or the redirector. The three SHARE adapters, the network interrupt and the INT 24h critical-error handler all run through resident code.

On the same `DOS=HIGH,UMB` boot, the largest executable block grew from 624,208 to 624,352 B (+144 B). The placement regression checks contention between two processes, release and reacquisition, and the redirector's range and error return. The HMA boot also checks FCB Retry followed by Fail.

## SHARE

The kernel SHARE module owns the retry loop and the sharing-violation response in DOSCODE. INT 2Fh/120Ah keeps its resident entry. It receives the original error in the stacked AX and needs the current DOS disk operation’s DPB and critical-error context. OPEN, MKNODE and DELETE call the movable routines directly. DOS calls the installed sharer and invokes INT 24h from resident code.

With the same `DOS=HIGH,UMB` boot, the largest executable block grew from 624,352 to 624,416 B (+64 B). The six placement tests exercise Retry and Fail through 120Ah and verify that a failed create removes its directory entry. The HMA boot also checks that A20 is released during both the SHARE callback and the INT 24h handler.

## UTIL

All five job-handle and system-file-table helpers execute in DOSCODE. Movable callers use near calls. The two resident entries in `UtilEntries` serve INT 2Fh/1216h and 1220h. They pass DOSGROUP in ES so the lookups preserve DS on the caller’s stack. PSP construction supplies DOSGROUP in ES and calls the lookups directly. The process handle table and system file table keep their original addresses.

With the same `DOS=HIGH,UMB` boot, the largest executable block grew from 624,416 to 624,560 B (+144 B). All six placement tests check process-handle and system-file-table exhaustion independently, plus invalid lookups on the application stack.

## SRVCALL

INT 21h/5Dh enters through `$ServerCall`. For 5D00h, `PrepareServerCall` copies the DPL registers into the caller’s saved frame and returns through its gateway before resident `REDISP` switches stacks. The other subfunctions use `DispatchServerCall`. Commit-all calls UTIL, IOCTL and CLOSE directly. SHARE and spooler callbacks stay resident. The spooler receives the original subfunction on the stack above its INT 2Fh frame.

On matched `DOS=HIGH,UMB` boots, the largest executable block grew from 624,560 to 624,832 B (+272 B). All six placements passed. The probes check redispatch, commit of an open file, SHARE close by process and by user, spooler arguments and carry returns, and extended-error recovery. Full regression passed 57/57.

## MISC2

Path comparison, normalized and raw string copy, string length, pointer exchange and the CDS/SFT network tests run in DOSCODE. The INT 2Fh copy and compare entries pass DOSGROUP in BX for the country tables and preserve the caller’s stack, DS and ES. Copy advances SI and DI past the terminating NUL. Compare preserves both offsets and reports equality in ZF. The length entries need only the supplied string pointer. Multiplex uppercase uses FCB’s existing resident entry. Idle, indirect dispatch, FASTOPEN and the NLS and other multiplex adapters remain resident.

All six placement checks passed. On matched `DOS=HIGH,UMB` boots the largest executable block grew from 624,832 to 624,880 B (+48 B).

## Data moving to UMB

The MSDOS.SYS link map accounts for 4,830 B across CONSTANTS (954 B), DATA (2,396 B) and TABLE (1,480 B). The audit below covers TABLE. DOS already uses UMB for separately allocated structures such as the buffer cache, the file-table extension and the current-directory table. Moving linked DOSGROUP storage requires tracing each reader, writer and exported pointer. For example, INT 21h/34h and /52h construct pointers to InDOS and the List of Lists using the DOS stack segment. Copying the target alone would leave callers addressing the old location.

| Contents of TABLE | Bytes | Use and placement constraint |
|---|---:|---|
| Country, uppercase, filename, collation and DBCS | 726 | SYSINIT writes country data and binds far pointers. DOS also uses direct offsets and returns table addresses to callers. Preserve all access paths and country changes. |
| INT 21h and INT 2Fh dispatch | 321 | Fixed counts and near offsets. The resident dispatcher indexes its own code segment. |
| Version-compatibility counter (`FAKE_COUNT`) | 1 | Initially zero. EXEC installs the override count and GETSET consumes it. FFh keeps the override active for the program. |
| Initialization pointers, FASTOPEN/cache state, console flags, EXEC workspace and other state | 197 | Boot or runtime writes. Includes the 34 B used for the incoming MZ header and initial registers. FASTOPEN also updates shared storage. |
| Copyright text, divide-error message and default volume name | 127 | Fixed bytes, including the message length. |
| Editor key tables and national yes/no characters | 48 | Fixed in this image. The key table includes offsets to editor handlers. |
| Absolute-disk, create-error and device-command lookups | 38 | Fixed lookup values. |
| Version and calendar | 22 | Mixed. TIME writes the February entry in `MONTAB` for leap years. |
| Total | 1,480 | Linked bytes in TABLE. |

FCB’s 256-byte read-only `CharType` table now resides in DOSCODE. FCB and MACRO2 call `GetCharTypeTable`, which returns the table’s offset in BX from a near CALL placed immediately before its first byte. Both readers use CS:BX for XLAT. This works at the different offsets used by near and far placement. The country uppercase table still uses DOSGROUP.

The version counter shrank by 254 B. Its regression checks four version queries for WIN200.BIN, a persistent override for IBMCACHE.COM and the native version after the child exits. The 179 B function-specific error map now follows its sole reader, `MapFunctionError`, into DOSCODE. The reader derives the table offset from its running IP and uses SS for DOSGROUP state. Together these changes grew the largest executable block from 625,760 to 626,192 B (+432 B) on matched `DOS=HIGH,UMB` boots.

The INT 21h and INT 24h classification tables (128 B and 80 B) move with their shared scanner in MSCODE. The 16 B device-error translation table moves with its reader in MSCTRLC. INT 2Fh/1222h still accepts a caller's table at SS:SI and returns the advanced SI. On the same boot configuration, this step grew the largest executable block from 626,192 to 626,432 B (+240 B).

For a writable candidate, establish who owns the allocation, when its final address becomes known, and what points to it before designing a UMB placement with conventional fallback. See the [table declarations](../common/ms_table.asm), [country loader](bios/sysinit2.asm), [FCB lookups](dos/fcb.asm) and [macro lookups](dos/macro2.asm).

## Near calls moving to far placement

A service moved into DOSCODE remains a near procedure. Only the crossing from resident CODE needs a gateway. SYSINIT selects its temporary boot address and final placement. Callers inside DOSCODE use ordinary near calls in every layout.

| Caller of the worked example | Linked target | Contract |
|---|---|---|
| INT 21h/53h dispatch and DOSINIT | Resident `$SETDPB` | Keep the original entry name and near calling convention. The temporary gateway is installed before DOSINIT builds the first DPBs. |
| FAT media-change handling | `BuildDPB` in DOSCODE | Direct near call. DS:SI addresses the caller's BPB and ES:BP its DPB. The routine preserves DS and ES:BP and needs no DOS stack segment. |

To repeat the move:

1. Inventory public interrupt entries, direct calls (including boot), fall-through entries and callers already in DOSCODE. Record register, flag and stack contracts. Add an interface test and run it against the unchanged kernel.
2. Keep the original resident name for external callers. In the owning module, put the implementation under an operation name in DOSCODE. Keep its near return. For this move `$SETDPB` names the gateway and `BuildDPB` names the body. Both belong to [MISC](dos/misc.asm).
3. Declare the resident entry with `DosCodeEntry`. Bind its vector and body in the module's zero-terminated entry list and register that list once in `DosCodeModules`. For services that receive the caller’s BP and return a BP value, use `DosCodeEntry routine,selector` (as for selector 54). For services that use the gateway frame and preserve the caller’s BP, use `DosCodeEntry routine,selector,FrameBP`. MASM checks the selector against the [boundary shared with BIOS](../asminc/gatebp.inc). The [BIOS build check](bios/gatechk.awk) matches each public routine and its `_VECTOR` symbol in `msdos.map` to exactly one vector in the generated `fcbpack.asm`.
4. Replace each movable caller's resident callback with a near call to the body. Keep resident and boot callers on the original entry. Rebuild MSDOS.SYS and IO.SYS so SYSINIT uses the new linked offsets. Verify the dispatch slot, vector/body pair and actual call destinations in the linked binary.
5. Boot the same rebuilt kernel in all six placement scenarios. Exercise the public API, the internal caller and early boot. Review the linked result, run full regression and compare the largest executable block on identical configurations.

For `$SETDPB`, the [placement probe](../tests/common/hmasvc.asm) passes a BPB and DPB in different segments, checks the DPB for a 16-bit sector count and uses a count above 65,535 to check the 32-bit path. The 159-byte body is byte-identical to the original. On matched PCE boots with `DOS=HIGH,UMB`, 20 buffers, 20 files and LASTDRIVE=E, the largest executable block increased from 624,880 to 625,024 B (+144 B). All six placements and all 57 full-regression jobs passed.

The shared 242-byte PSP construction block now executes in DOSCODE. INT 21h/26h enters `CopyPsp` and copies the caller’s handle table. INT 21h/55h enters `DuplicatePsp`, inherits eligible handles and selects the child PSP. DOSINIT keeps the resident `SETMEM` and `$Dup_PDB` entries. The latter supplies DOSGROUP in DS from resident CS because DOSINIT can use its own stack. EXEC supplies DS from its DOS stack and calls `DuplicatePsp` directly. The placement probe checks both interrupt services with an expanded parent handle table. On the same HMA configuration, the largest executable block grew from 625,248 to 625,472 B (+224 B).

MISC’s INT 21h/1Fh and /32h share `GetDriveDpb`. It returns the DOS-owned DPB address in the caller’s saved DS:BX. INT 21h/0Dh enters `ResetDiskBuffers`, flushes and invalidates the cache, then calls the redirector through the resident multiplex adapter. Each pair of resident entries shares one gateway. MISC calls FAT’s `ReadDirectoryFAT` directly, removing the last use of FAT’s resident CDS gateway. Together with the `CharType` move, the largest executable block grew from 625,472 to 625,808 B (+336 B) on matched HMA boots. The six placement tests check the drive pointers, invalid-drive result, on-disk contents before close, and redirector notification.

### MSCODE and MSCTRLC

[MSCODE](dos/ms_code.asm) keeps the NUL driver, INT 2Fh dispatcher and system-call returns resident. Its INT 25h/26h entries install the DOS disk stack and leave the original FLAGS word on the caller’s stack. [MSCTRLC](dos/ctrlc.asm) keeps Ctrl-C, INT 24h and parent-stack restoration resident. Its error lookup returns before the critical-error handler switches stacks.

| Resident entry | DOSCODE body | Calling contract |
|---|---|---|
| `GETBP` | `FindDriveDPB` | Returns ES:BP and carry. FAT and ISEARCH call the shared `GOTDPB` tail directly with DS addressing DOSGROUP. |
| `RW32_CONVERT` | `DecodeAbsoluteRequest` | The DOS stack addresses kernel state. The 32-bit packet supplies the caller’s transfer address in DS:BX. |
| `ErrorMap` | `ClassifyCallError` | Classifies the DOS or FCB failure using the built-in INT 21h table and preserves SI. |
| `CAL_LK` | `ClassifyExtendedError` | Reads the error table through SS:SI and preserves DS. INT 2Fh/1222h retains its incoming stack. |
| `ETAB_LK` | `MapFunctionError` | Records the original error in `EXTERR` and returns the function-specific error in AX. |
| `SET_I24_EXTENDED_ERROR` | `SetDeviceError` | Translates DI and calls `ClassifyDeviceError` for the built-in INT 24h table. IOCTL calls the body directly. |

At the time of this move, the five bodies occupied 281 B in DOSCODE. Resident CODE fell by 218 B across the two objects, including the cost of their gateways. On matched PCE boots with `DOS=HIGH,UMB`, 20 buffers, 20 files and LASTDRIVE=E, the largest executable block grew from 625,024 to 625,248 B (+224 B). The placement probes cover both absolute-read formats, INT 2Fh/1222h with a caller-owned stack, and critical-error abort.

## Linked modules and dependencies

The module name is the object filename in the LINK response file. Each row lists the INCLUDE directives in the top-level assembly source and the other objects that supply its external code or data references in this build. Conditional INCLUDE directives appear even when disabled. The object dependencies come from MASM fixup records resolved against the defining objects' public symbols. A reference can be a call, pointer, dispatch-table entry or shared variable. Runtime calls through interrupt vectors and installed drivers require a separate interface review.

### MSDOS.SYS

[msdos.lnk](dos/msdos.lnk) lists 55 objects. Five are built in `common/`: `const2`, `msdata`, `msdosme`, `mstable` and `nibdos`. The others are built in `kernel/dos/`. Names in the dependency column refer to objects in this same image.

**PROC example.** `proc.asm` directly includes `dosseg.asm`, `dossym.inc`, `devsym.inc` and `exec.asm`. In turn, `exec.asm` includes `ea.inc` and `version.inc`. `dosseg.asm` declares the shared segments and DOSGROUP. `exec.asm` emits code and data into those segments as part of PROC. Both are assembly-time dependencies. At link time, for example, PROC's `DosCallbackPtr` reference resolves to MISC and its near call to `AllocateBlock` resolves to ALLOC.

Estimates use the current MASM object segment lengths and public-symbol offsets in `msdos.map`. “Up to” gives the module’s resident CODE size before allowing for gateways and callbacks. A named subset counts only those routine bodies. The net conventional-memory gain requires a before/after boot with the same configuration. For scale, TIME keeps 65 B resident for five gateways. The current build has 30,428 B in DOSCODE.

NIBDOS has 0 B to move under this model.

| Module (.obj) | Direct source includes | Direct links to other modules | HMA review |
|---|---|---|---|
| ABORT | dosseg.asm, dossym.inc, devsym.inc | CONST2, HANDLE, MISC, NIBDOS, UTIL | DOSCODE, Whole Module Relocatable |
| ALLOC | dosseg.asm, dossym.inc, devsym.inc | CONST2, CRIT, MISC, MSCODE, MSDISP, NIBDOS | DOSCODE, Whole Module Relocatable |
| BUF | dosseg.asm, dossym.inc, devsym.inc, version.inc | CONST2, CRIT, DISK, DISK2, MISC, MSDATA, MSDISP, MSTABLE, NIBDOS | DOSCODE, Whole Module Relocatable. EMS interrupt adapter and cache data stay resident. |
| CLOSE | dosseg.asm, dossym.inc, devsym.inc, bugtyp.asm | BUF, CONST2, CRIT, DELETE, DEV, DIR, DIR2, FAT, MISC, MISC2, MSDATA, MSTABLE, NIBDOS, SHARE, TIME | DOSCODE, Whole Module Relocatable. Redirector and SHARE callbacks use resident adapters. |
| CONST2 | dossym.inc, dosseg.asm, devsym.inc | CRIT, MSDATA | No further code to move to DOSCODE under the current model. Resident constants and DOS data. |
| CPMIO | dosseg.asm, dossym.inc, devsym.inc, doscntry.inc, kstrin.asm, editsw.inc, strin.asm | CONST2, CPMIO2, DEV, DISK, MISC, MSCTRLC, MSDATA, MSDOSME, MSTABLE, NIBDOS, TIME | DOSCODE, Whole Module Relocatable |
| CPMIO2 | dosseg.asm, dossym.inc, devsym.inc | CONST2, CPMIO, DEV, DISK, MISC, MSCTRLC, MSDISP | DOSCODE, Whole Module Relocatable |
| CREATE | dosseg.asm, dossym.inc, devsym.inc, version.inc | CONST2, CRIT, DELETE, FAT, IOCTL, MISC, MKNODE, MSDATA, MSTABLE, OPEN | DOSCODE, Whole Module Relocatable. |
| CRIT | dosseg.asm, dossym.inc, bugtyp.asm | — | No further code to move to DOSCODE under the current model. SHARE patches the first instruction of each of the four resident critical-section hooks (32 B total). |
| DELETE | dosseg.asm, dossym.inc, devsym.inc, fastopen.inc, fastseek.inc, fastxxxx.inc | BUF, CONST2, CREATE, CRIT, DIR, DIR2, FAT, MACRO2, MISC, MISC2, MKNODE, MSDATA, MSTABLE, NIBDOS, ROM, SEARCH, SHARE | DOSCODE, Whole Module Relocatable. SHARE and cache callbacks remain resident. |
| DEV | dosseg.asm, dossym.inc, devsym.inc, version.inc | CONST2, CRIT, DISK, IOCTL, MISC, MSCTRLC, MSDATA, MSTABLE, NIBDOS | DOSCODE, Whole Module Relocatable. Driver callbacks remain resident. |
| DINFO | dosseg.asm, dossym.inc, devsym.inc, bugtyp.asm | CONST2, CRIT, FAT, MISC, MISC2, MSDATA | DOSCODE, Whole Module Relocatable. |
| DIR | dosseg.asm, fastopen.inc, dossym.inc | CONST2, DIR2, DISK, FAT, MISC, MSDATA, MSTABLE, ROM | DOSCODE, Whole Module Relocatable |
| DIR2 | dosseg.asm, dossym.inc, devsym.inc, fastopen.inc | BUF, CONST2, CRIT, DIR, DIRCALL, DISK, FAT, FCB, MACRO2, MISC, MISC2, MSDATA, MSTABLE, NIBDOS, TIME | DOSCODE, Whole Module Relocatable |
| DIRCALL | dosseg.asm, dossym.inc, devsym.inc, fastopen.inc, fastxxxx.inc | BUF, CONST2, CREATE, CRIT, DELETE, DIR, DIR2, MISC, MISC2, MKNODE, MSDATA, MSTABLE, ROM | DOSCODE, Whole Module Relocatable |
| DISK | dosseg.asm, fastseek.inc, fastxxxx.inc, dossym.inc, devsym.inc, version.inc | BUF, CLOSE, CONST2, CPMIO, CPMIO2, CRIT, DEV, DISK2, DISK3, FAT, LOCK, MISC, MISC2, MSCTRLC, MSDATA, MSDISP, MSTABLE, NIBDOS, ROM, UTIL | DOSCODE, Whole Module Relocatable |
| DISK2 | dosseg.asm, dossym.inc, devsym.inc, version.inc | BUF, CONST2, DEV, DISK, DISK3, FAT, LOCK, MISC, MSCTRLC, MSDATA, MSDISP, MSTABLE, NIBDOS, ROM | DOSCODE, Whole Module Relocatable |
| DISK3 | dosseg.asm, dossym.inc, devsym.inc, version.inc | BUF, CONST2, DELETE, DEV, DISK, DISK2, MISC, MSCTRLC, MSDATA, MSDISP, MSTABLE, NIBDOS, OPEN, ROM | DOSCODE, Whole Module Relocatable |
| DUP | dosseg.asm, dossym.inc, devsym.inc | DEV, MISC2, MSDATA | DOSCODE, Whole Module Relocatable |
| EXTATTR | dosseg.asm, dossym.inc, devsym.inc, ea.inc | MISC, MSDATA, MSDISP, MSTABLE | DOSCODE, Whole Module Relocatable |
| FAT | dosseg.asm, dossym.inc, devsym.inc | BUF, CONST2, DEV, MISC, MSCODE, MSCTRLC, MSDATA, MSTABLE, NIBDOS | DOSCODE, Whole Module Relocatable |
| FCB | dosseg.asm, dossym.inc, devsym.inc, doscntry.inc | CONST2, MACRO, MISC, MSDATA, MSDOSME | DOSCODE, Whole Module Relocatable |
| FCBIO | dosseg.asm, dossym.inc, devsym.inc, fastopen.inc, bugtyp.asm | CLOSE, CONST2, DELETE, DIR2, FCB, FCBIO2, FINFO, LOCK, MACRO, MACRO2, MISC, MISC2, MSCODE, MSCTRLC, MSDATA, NIBDOS, RENAME | DOSCODE, Whole Module Relocatable |
| FCBIO2 | dosseg.asm, dossym.inc, devsym.inc, version.inc, bugtyp.asm | BUF, CONST2, CREATE, DISK, FCBIO, LOCK, MACRO, MACRO2, MISC, MISC2, MSCODE, MSDATA, MSDISP, NIBDOS, OPEN, SHARE, TIME | DOSCODE, Whole Module Relocatable |
| FILE | dosseg.asm, dossym.inc, devsym.inc, fastopen.inc, ea.inc, version.inc, bugtyp.asm | CONST2, CREATE, CRIT, DELETE, FCB, FINFO, HANDLE, MACRO, MACRO2, MISC, MISC2, MSCODE, MSDATA, MSDISP, MSTABLE, NIBDOS, OPEN, RENAME, TIME, UTIL | DOSCODE, Whole Module Relocatable |
| FINFO | dosseg.asm, dossym.inc, devsym.inc, fastxxxx.inc, fastopen.inc | BUF, CONST2, CRIT, DELETE, DIR2, MISC, MISC2, MSDATA, MSTABLE | DOSCODE, Whole Module Relocatable |
| GETSET | dosseg.asm, dossym.inc, devsym.inc, doscntry.inc | CONST2, DINFO, FCB, MACRO, MSCODE, MSDISP, MSDOSME, MSTABLE, NIBDOS | DOSCODE, Whole Module Relocatable. NLS driver calls use resident adapters. |
| HANDLE | dosseg.asm, dossym.inc, devsym.inc, ea.inc, version.inc, bugtyp.asm | ALLOC, BUF, CLOSE, CONST2, CRIT, DISK, DUP, EXTATTR, MISC, MSCODE, MSDATA, MSDISP, MSTABLE, NIBDOS, UTIL | DOSCODE, Whole Module Relocatable. SHARE and redirector adapters stay resident. |
| IOCTL | dosseg.asm, dossym.inc, devsym.inc, ioctl.inc, ifssym.inc | CONST2, DEV, DISK, MACRO, MISC, MSCODE, MSCTRLC, MSDATA, MSDISP, NIBDOS, UTIL | DOSCODE, Whole Module Relocatable. Network interrupt adapters remain resident. |
| ISEARCH | dosseg.asm, dossym.inc, devsym.inc, fastopen.inc, fastxxxx.inc | CONST2, CRIT, DIR, DIR2, MACRO, MISC, MSCODE, MSDATA, MSTABLE | DOSCODE, Whole Module Relocatable |
| LOCK | dosseg.asm, dossym.inc, devsym.inc, lock.inc | CONST2, MISC, MISC2, MSCODE, MSCTRLC, MSDATA, NIBDOS, UTIL | DOSCODE, Whole Module Relocatable. SHARE adapters remain resident. |
| MACRO | dosseg.asm, dossym.inc, devsym.inc | CONST2, MISC, MSCODE, MSDATA, MSDISP, NIBDOS | DOSCODE, Whole Module Relocatable. Multiplex entry adapters and redirector calls stay resident. |
| MACRO2 | dosseg.asm, dossym.inc, devsym.inc | CONST2, CRIT, DIR2, FAT, FCB, MACRO, MISC, MISC2, MSCODE, MSDATA, NIBDOS, SEARCH | DOSCODE, Whole Module Relocatable |
| MISC | dosseg.asm, dossym.inc, devsym.inc, bugtyp.asm | ABORT, ALLOC, BUF, CLOSE, CONST2, CPMIO, CPMIO2, CREATE, CRIT, DELETE, DEV, DINFO, DIR, DIR2, DIRCALL, DISK, DISK2, DISK3, DUP, FAT, FCB, FCBIO, FCBIO2, FILE, FINFO, HANDLE, IOCTL, ISEARCH, LOCK, MACRO, MACRO2, MISC2, MKNODE, MSCODE, MSCTRLC, MSDATA, MSDISP, MSTABLE, NIBDOS, OPEN, PATH, PROC, RENAME, ROM, SEARCH, SHARE, SRVCALL, UTIL | Partially relocatable. DPB construction and lookup, disk reset and PSP construction run in DOSCODE. Owns the module entry list, resident dispatch stub, near-placement callback and DOSCODE far-return stub. FCBLOAD handles A20 and far gateway frames. |
| MISC2 | dosseg.asm, dossym.inc, fastseek.inc, fastxxxx.inc, bugtyp.asm | CONST2, FCB, FILE, HANDLE, IOCTL, MISC, MSDATA, MSTABLE, NIBDOS | Partially relocatable. String helpers and network predicates use DOSCODE. Dispatch and external entry code remain resident. |
| MKNODE | dosseg.asm, fastopen.inc, dossym.inc, devsym.inc | BUF, CONST2, CRIT, DELETE, DEV, DIR, DIR2, DISK, FAT, MISC, MSDATA, MSTABLE, ROM, SHARE, TIME | DOSCODE, Whole Module Relocatable |
| MSCODE | mssw.asm, ms_code.asm | BUF, CONST2, CRIT, DELETE, DISK2, MACRO, MISC, MISC2, MSDATA, MSDISP, MSTABLE | Partially relocatable. The function-specific error map, both classification tables and their readers run in DOSCODE. Interrupt entries, callbacks and returns occupy 448 B in resident CODE, including gateways. |
| MSCTRLC | mssw.asm, ctrlc.asm | ABORT, ALLOC, BUF, CONST2, CPMIO, CPMIO2, CRIT, DEV, DISK, GETSET, MISC, MKNODE, MSCODE, MSDATA, MSDISP, MSDOSME, MSTABLE, NIBDOS, PROC | Partially relocatable. Device-error translation and its table occupy 46 B in DOSCODE. The interrupt, abort and stack paths occupy 1,030 B in resident CODE, including the gateway. |
| MSDATA | mssw.asm, dosseg.asm, dosmac.inc, sf.inc, dirent.inc, curdir.inc, dpb.inc, buffer.inc, arena.inc, vector.inc, devsym.inc, pdb.inc, find.inc, mi.inc, ms_data.asm, msinit.asm | CONST2, DEV, MISC, MSCODE, MSCTRLC, MSDISP, MSDOSME, MSTABLE, NIBDOS, PROC | No further code to move to DOSCODE under the current model. DOS data stays resident. The initialization code in LAST is reclaimed at boot. |
| MSDISP | mssw.asm, disp.asm | CONST2, CRIT, MSCTRLC, MSDATA, MSTABLE, NIBDOS | No further code to move to DOSCODE under the current model. The dispatcher, interrupt returns, user-stack switching and EMS save/restore occupy 575 B in resident CODE. |
| MSDOSME | mssw.asm, dosseg.asm, dosmes.asm | CPMIO | No further code to move to DOSCODE under the current model. The OEM key dispatcher already occupies 36 B in DOSCODE. Keep the country far callback and BIOS cursor helper resident (65 B in CODE). |
| MSTABLE | mssw.asm, ms_table.asm | ALLOC, BUF, CLOSE, CPMIO, CPMIO2, DIR2, FCB, FCBIO, FCBIO2, FILE, GETSET, HANDLE, IOCTL, LOCK, MACRO, MACRO2, MISC, MISC2, MSCODE, MSCTRLC, MSDISP, MSDOSME, NIBDOS, OPEN, PARSE, PATH, PROC, SEARCH, SHARE, SRVCALL, TIME, UTIL | No further code to move to DOSCODE under the current model. The 613 B in TABLE hold dispatch and lookup data. |
| NIBDOS | mssw.asm, msconst.asm | CONST2, MSCODE, MSDATA, MSDISP | No further code to move to DOSCODE under the current model. Resident boot jump to DOSINIT and fixed DOSGROUP data. |
| OPEN | dosseg.asm, dossym.inc, devsym.inc, fastopen.inc, fastxxxx.inc, ifssym.inc | CONST2, CRIT, DELETE, DEV, DIR2, MISC, MISC2, MKNODE, MSDATA, MSTABLE, NIBDOS, SHARE | DOSCODE, Whole Module Relocatable |
| PARSE | dosseg.asm, dossym.inc, devsym.inc | FCB, MSDISP | DOSCODE, Whole Module Relocatable. INT 21h/29h calls FCB directly and returns SI through the saved caller frame. |
| PATH | dosseg.asm, dossym.inc, devsym.inc | CONST2, CRIT, DIR2, DIRCALL, MACRO, MACRO2, MISC, MISC2, MSCODE, MSDATA, MSDISP | DOSCODE, Whole Module Relocatable. Four resident INT 21h gateways. |
| PROC | dosseg.asm, dossym.inc, devsym.inc, exec.asm | ALLOC, CONST2, CRIT, FILE, HANDLE, IOCTL, MACRO, MISC, MISC2, MSCODE, MSCTRLC, MSDATA, MSDISP, MSTABLE, NIBDOS, UTIL | DOSCODE, Whole Module Relocatable |
| RENAME | dosseg.asm, dossym.inc, devsym.inc | BUF, CONST2, CRIT, DELETE, DIR, DIR2, ISEARCH, MISC, MISC2, MKNODE, MSDATA, PATH, SHARE | DOSCODE, Whole Module Relocatable |
| ROM | dosseg.asm, fastseek.inc, fastxxxx.inc, version.inc, dossym.inc, devsym.inc, ea.inc | BUF, CONST2, DELETE, FAT, MISC, MSDATA, MSTABLE | DOSCODE, Whole Module Relocatable |
| SEARCH | dosseg.asm, dossym.inc, devsym.inc, fastopen.inc, fastxxxx.inc | CONST2, ISEARCH, MACRO2, MISC, MSCODE, MSDATA | DOSCODE, Whole Module Relocatable |
| SHARE | dosseg.asm, dossym.inc, devsym.inc | CONST2, MISC, MISC2, MSCTRLC, MSDATA, NIBDOS | DOSCODE, Whole Module Relocatable. The two callbacks to SHARE.EXE remain resident. |
| SRVCALL | dosseg.asm, dossym.inc, devsym.inc, dpl.asm | CLOSE, CONST2, CRIT, IOCTL, MISC, MSCODE, MSDATA, MSDISP, NIBDOS, UTIL | DOSCODE, Whole Module Relocatable. The redispatch stack switch and external callbacks stay resident. |
| TIME | dosseg.asm, dossym.inc, devsym.inc | CONST2, DEV, MSDATA, MSDISP, MSTABLE, NIBDOS | DOSCODE, Whole Module Relocatable. DATE16 packs FAT timestamps on the DOS stack. Clock-driver requests call DEV directly in DOSCODE. |
| UTIL | dosseg.asm, dossym.inc, devsym.inc, bugtyp.asm | CONST2, MISC, NIBDOS | DOSCODE, Whole Module Relocatable. Two resident gateways preserve the multiplex interfaces. |



### IO.SYS

[msbio.lnk](bios/msbio.lnk) links the following 15 BIOS objects. MSLOAD is a sixteenth, independently linked module. The [BIOS Makefile](bios/Makefile) prepends its binary to the linked BIOS body. The DOS and BIOS object lists are separate. During boot SYSINIT1 invokes FCBLOAD to copy the linked DOSCODE range from the loaded MSDOS.SYS. FCBPACK is generated from the DOS link output and legacy object fixups. Its table row describes its BIOS-side object dependencies.

| Module (.obj) | Direct source includes | Direct links to other modules |
|---|---|---|
| FCBLOAD | fcbsizes.inc, msbio.cl6, fcbtable.inc | FCBPACK, SYSINIT1, SYSINIT2 |
| FCBPACK | — | — |
| MSAUX | msgroup.inc, jumpmac.inc, msmacro.inc | MSBIO1, MSCON |
| MSBIO1 | msgroup.inc, jumpmac.inc, pushpop.inc, devsym.inc, msdskpr.inc, msbdata.inc, msmacro.inc | MSAUX, MSBIO2, MSCLOCK, MSCON, MSDISK, MSINIT, MSLPT |
| MSBIO2 | msgroup.inc, msequ.inc, devsym.inc, pushpop.inc, msmacro.inc, msbio.cl2, ms96tpi.inc | MSBIO1, MSCON, MSDISK |
| MSCLOCK | msgroup.inc, msmacro.inc | MSBIO1 |
| MSCON | msgroup.inc, jumpmac.inc, msequ.inc, msmacro.inc | MSBIO1 |
| MSDISK | msgroup.inc, msequ.inc, pushpop.inc, msmacro.inc, devsym.inc, msdskpr.inc, biostruc.inc, msioctl.inc | MSBIO1, MSBIO2 |
| MSHARD | — | MSBIO1 |
| MSINIT | msgroup.inc, msdskpr.inc, msequ.inc, msmacro.inc, msextrn.inc, biostruc.inc, cmosequ.inc, cputype.inc, readcloc.inc, clocksub.inc | MSBIO1, MSBIO2, MSCLOCK, MSCON, MSDISK, MSHARD, SYSIMES, SYSINIT1 |
| MSLPT | msgroup.inc, msequ.inc, msmacro.inc, devsym.inc, ioctl.inc | MSBIO1 |
| SYSCONF | smdossym.inc, devsym.inc, ioctl.inc, biostruc.inc, smifssym.inc, devmark.inc, version.inc, psoption.inc, parse.asm | MSBIO1, MSDISK, SYSIMES, SYSINIT1, SYSINIT2 |
| SYSIMES | msequ.inc, msmacro.inc, msbio.cl3 | — |
| SYSINIT1 | smdossym.inc, devsym.inc, ioctl.inc, biostruc.inc, smifssym.inc, defems.inc, devmark.inc, cputype.inc, version.inc, msstack.inc, msbio.cl5, msbio.cl4, stkinit.inc | FCBLOAD, MSBIO2, MSDISK, SYSCONF, SYSIMES, SYSINIT2 |
| SYSINIT2 | smdossym.inc, devsym.inc, ioctl.inc, devmark.inc, copyrigh.inc | MSDISK, SYSCONF, SYSIMES, SYSINIT1 |
| MSLOAD (separate link) | msload.inc, bootform.inc, versiona.inc, msbio.cl1 | — |

## Acceptance checks

1. The link map and linked instructions show that internal calls resolve to their named targets in the movable segment. Check both incoming and outgoing calls and remove the corresponding packer dependencies.
2. Exercise the same service on the same binary in HMA, UMB and conventional memory, including both conventional layouts where applicable. Verify the result, carry/error behavior and any affected external callback or nonlocal return.
3. Review the source and map, then run regression. Record the verified module names and test result when advancing the progress line. Preserve independent functional fixes throughout.
