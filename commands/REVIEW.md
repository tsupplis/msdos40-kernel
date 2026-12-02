# Command review

Check empty and invalid input, stderr, ERRORLEVEL, side effects, bounds,
resource ownership, local coding conventions and DOSHELP. Preserve meaningful
defaults. Use controlled diagnostics: `COMMAND: Required parameters missing.`
or `COMMAND: Invalid …`. Verify fixes before closing them.

## APPEND

| Issue | Status |
|---|---|
| Bound resident filenames, directories and joined paths | CLOSED |
| Preserve double-byte filename separators | CLOSED |
| Prefix parser errors and return failure after installation | CLOSED |
| Send empty and populated list queries to stdout | CLOSED |

## ASSIGN

| Issue | Status |
|---|---|
| Release the resident environment once and clear its PSP pointer | CLOSED |
| Return zero on successful installation, update, status and reset | CLOSED |
| Restore the caller's original FCB drive byte | CLOSED |
| Prefix invalid switch and mapping diagnostics | CLOSED |

## ATTRIB

| Issue | Status |
|---|---|
| Validate counted extended attributes and binary widths | CLOSED |
| Bound path splitting and propagate invalid-drive errors | CLOSED |
| Retain compiler-verified ES restoration | CLOSED |
| Distinguish missing operands, invalid switches and invalid parameters | CLOSED |

## FC

| Issue | Status |
|---|---|
| Bound operands and line-buffer allocations | CLOSED |
| Distinguish /N from /Dcount and validate complete switches | CLOSED |
| Preserve the final byte under /T | CLOSED |
| Skip blank lines under /W while retaining physical line numbers | CLOSED |
| Propagate read errors and differences after resynchronization | CLOSED |
| Send command-prefixed diagnostics to stderr and update DOSHELP | CLOSED |

## TREE

| Issue | Status |
|---|---|
| Command-prefixed invalid switch and parameter diagnostics | CLOSED |
| Exclude the path terminator from listing output | CLOSED |
| Default listing, case-insensitive /A and /F, and DOSHELP | CLOSED |

## EDLIN

| Issue | Status |
|---|---|
| Report missing filenames on stderr | CLOSED |
| Distinguish invalid switches and operands; exit on parser errors | CLOSED |
| Case-insensitive /B and DOSHELP | CLOSED |

## DELTREE

| Issue | Status |
|---|---|
| Skip unrelated floppy drives before confirmation | CLOSED |
| Protect an active SUBST root and current-directory ancestors before descent | CLOSED |
| Report missing and invalid operands on stderr and fail on unmatched targets | CLOSED |
| Document wildcards, confirmation and rejected root or dot operands in DOSHELP | CLOSED |
| Preserve double-byte trailing 5Ch in path splitting and separator trimming | CLOSED |
| Reject explicit UNC share roots, including repeated separators | CLOSED |
| Protect the current directory and its ancestors across two NetMount drive letters for the same share | CLOSED |

## MOVE

| Issue | Status |
|---|---|
| Distinguish missing operands from invalid syntax on stderr | CLOSED |
| Preserve source and original destination on disk-full and failed rename | CLOSED |
| Report retained destination and preserve read-only source after failed deletion | CLOSED |

## LABEL

| Issue | Status |
|---|---|
| Accept a space after the drive and reject invalid command-line labels | CLOSED |
| Handle redirected Yes, No and EOF without unintended deletion | CLOSED |
| Check deletion and close errors and restore the previous label on failed replacement | CLOSED |

## SYS

| Issue | Status |
|---|---|
| Propagate transfer failures to ERRORLEVEL, including target close and boot-sector write failures | CLOSED |
| Reject overlong source paths and document the optional source operand | CLOSED |
| Boot-record preparation can continue after a failed device-parameter or media-ID query | CLOSED |
| Missing target uses the generic parser diagnostic without the command name | CLOSED |

## FDISK

| Issue | Status |
|---|---|
| Reject a zero-cylinder allocation before writing the partition table | CLOSED |
| Report failed disk discovery during command-line partition creation | CLOSED |
| Document partition creation and the effect of /MBR on an unsigned sector | CLOSED |

## FORMAT

| Issue | Status |
|---|---|
| Propagate resident system-file write and close failures through /S and return a fatal status | CLOSED |
| Target timestamp failure can be masked by a successful close | CLOSED |

## FIND

| Issue | Status |
|---|---|
| Distinguish no match from I/O errors and preserve earlier failures across files | CLOSED |
| Reset both bytes of the per-file match and line counters | CLOSED |

## SORT

| Issue | Status |
|---|---|
| Report failed input reads and output writes | CLOSED |
| Produce no output for empty input or a leading Ctrl+Z | CLOSED |
| Keep large column offsets out of the blank comparison buffer | CLOSED |
| Preserve the final record without CRLF and move long records within the buffer | CLOSED |

## MORE

| Check | Status |
|---|---|
| Verify file and piped input, extra operands, missing files and read failures | CLOSED |

## MEM

| Issue | Status |
|---|---|
| Return zero after a successful report, as in DOS 6.22 | CLOSED |
| Honor the PSP command-tail length and report invalid input on stderr | CLOSED |
| Read the environment segment from PSP:2Ch and bound the /D owner-name lookup by the environment MCB | CLOSED |
| Send /C allocation failures to stderr and return failure while preserving the summary | CLOSED |

## EXE2BIN

| Issue | Status |
|---|---|
| Convert paragraph-aligned MZ images using the exact header length | CLOSED |
| Validate file length, COM origin, relocation table and fixup targets before creating output | CLOSED |
| Return failure on parser, conversion and DOS errors and prefix diagnostics | CLOSED |
| Discard a partially parsed relocation segment before retrying | CLOSED |

## CHKDSK

| Issue | Status |
|---|---|
| Apply DOS 6.22 fix M106 to the FAT-copy count. Verify a two-copy, 256-sector FAT repair byte for byte | CLOSED |
| Propagate directory and individual FAT write failures to ERRORLEVEL | CLOSED |
| Return immediately on failed intermediate reads and writes so the caller can use the alternate FAT | CLOSED |
| Reject invalid switches and drives with command-prefixed errors on stderr | CLOSED |
| Count only recovered files with successful directory writes and keep orphan clusters allocated in the free-space report | CLOSED |

## FASTOPEN

| Issue or check | Status |
|---|---|
| Conventional cache on eight physical disks and EMS cache on eight logical volumes with EMM386 | VERIFIED |
| Size and copy the parameter table for all 24 letters. Verify persisted writes to C: through Z: on eight physical disks | CLOSED |
| Walk mixed name-only and extent-enabled entries correctly and restrict extent lookup and purge to configured volumes | CLOSED |
| Honor EMS mapping failures and unwind the handle and saved mapping after failed installation | CLOSED |
| Clear the resident PSP environment pointer after releasing the environment | CLOSED |
| Send prefixed diagnostics to stderr and document required drive and optional cache counts in DOSHELP | CLOSED |
| Suppress consecutive purges only when they address the same drive | CLOSED |

DOS 6.22 retains the PSP environment lookup error in MEM, the page-rounded MZ
header in EXE2BIN, the intermediate I/O error branches in CHKDSK and the
50-byte initialization table in FASTOPEN. These paths use local corrections.

## HELP

| Issue | Status |
|---|---|
| Prevent the pager's remaining-row count from wrapping when a single index entry occupies more than a page | CLOSED |

## JOIN

| Issue | Status |
|---|---|
| Reject an existing target containing a subdirectory or hidden/system entries before changing the drive mapping | CLOSED |
| Stop argument reconstruction before the null argv sentinel and remove null-source string copies used to set ES | CLOSED |

## MODE

| Issue | Status |
|---|---|
| Prefix invalid-parameter diagnostics with MODE | CLOSED |
| Terminate explicitly with failure after a message initialization error | CLOSED |

## LOADFIX

| Issue | Status |
|---|---|
| Send wrapper diagnostics to stderr, prefix them with LOADFIX, and report a missing program operand explicitly | CLOSED |

## DISPLAY.SYS

| Issue | Status |
|---|---|
| Bound the adapter name to its eight-byte field | CLOSED |
| Reject numeric values wider than a word in both scalar and parenthesized forms | CLOSED |
| Report an invalid configuration when the prepared code page count exceeds 12 | CLOSED |

## GRAFTABL

| Issue | Status |
|---|---|
| Report the first parse error on stderr with the command name and exit with ERRORLEVEL 3 before printing status or help | CLOSED |
| Clear the resident PSP environment pointer after successful release | CLOSED |

## GRAPHICS

| Issue | Status |
|---|---|
| Forward unhandled INT 2Fh calls to a previous handler at offset zero | CLOSED |
| Prefix command-line diagnostics and distinguish unknown switches from invalid parameter values | CLOSED |
| Clear the resident PSP environment pointer after successful release | CLOSED |

## DEBUG

| Command or path | Finding and correction | Status |
|---|---|---|
| Named file write (`WRTFILE`) | On a full disk, `W` truncated the existing file and deleted it after a short write. It now opens the existing file without truncating it on open, reserves and verifies the requested length before copying data, closes the handle once, and deletes a failed output only when it created that file. Verified against the original and rebuilt binaries on a full FAT floppy. | CLOSED |
| Raw binary and Intel HEX load bounds (`BINLOAD`, `HEX_DATA`) | Binary loads and HEX data records check the requested byte range against the active program’s DOS memory block, using its current paragraph count. Verified exact fits and rejections at unaligned offsets, both when an MZ child started and after it shrank the block with DOS 4Ah. | CLOSED |
| Raw binary load errors (`BINLOAD`, `RDWR`) | `L` checks both seeks and each read, reports DOS errors and premature EOF on stderr, and counts only bytes actually loaded in `BX:CX`. Verified both seek failures, a read fault after 32 bytes, EOF after 65,552 bytes, a recoverable short read, and an empty file. | CLOSED |
| Raw binary load handles (`NO_MEM_ERR`) | `L` closes the input handle before reporting insufficient memory. Verified 24 consecutive oversized loads followed by a successful, byte-checked load in the same DEBUG session. | CLOSED |
| Final binary transfer (`RDWRLOOP`) | The last DOS read or write could exceed the segment boundary at an unaligned offset. Every request now has the same FFF0h cap. Verified a byte-for-byte 65,535-byte load and write at offset 010Fh. | CLOSED |
| Intel HEX records (`READHEX`, `HEXDIG`) | The loader requires ASCII hex digits and validates the type, length, destination and checksum before copying data. It accepts data (00) and EOF (01) records. Verified that rejected records leave the destination byte intact and that high-bit bytes in an otherwise valid EOF checksum are rejected. | CLOSED |
| Intel HEX input and cleanup (`GETCH`, `HEXDONE`) | The loader now consumes only the bytes DOS returned, requires a complete EOF record, reports read errors on stderr, and closes the handle on success and failure. Verified a record spanning refills, physical EOF after the EOF checksum, premature EOF, an injected read fault, and 24 failed loads followed by a successful load. | CLOSED |
| Single-step interrupt mask (`SETTRACE`, `GOREENTER`) | Only the 8086/8088 path masks IRQs, and re-entry restores the PIC mask only if DEBUG saved it. A traced instruction read FFh on an emulated 8086 and the original B8h on a 486. After the step each machine had its original mask. | CLOSED |
| Register display (`DISPREG`) | Operand preview now reads one byte for a byte operand and wraps the second byte of a word within the same segment. Verified byte 5Ah and word CD5Ah at FFFFh on an emulated 486. | CLOSED |
| Named file write length (`WRT_LENGTH`) | A signed comparison accepted `8000h` through `FFFFh` as the high word of the byte count. `W` now uses an unsigned comparison and ignores every `BX` above `000Fh`. Verified single-byte writes to an existing file with `BX=8000h` and to a new file with `BX=FFFFh`. | CLOSED |
| Other named file write failures (`WRTFILE`) | A short write reports insufficient disk space. DOS seek, write and close failures retain their own diagnostics. An existing destination gets a warning once a resize or write may have changed it. Verified the first seek leaves the file intact and only the later failures emit the warning. | CLOSED |
| EXE load length (`GDOPEN`) | DEBUG follows DOS’s 26-byte header probe and treats shorter executables as flat programs. For MZ images it uses the declared size and header paragraphs, excludes overlays and subtracts with borrow. Verified a seven-byte COM beginning with MZ, a two-byte MZ payload with an overlay, a 64 KiB executable and a truncated image. | CLOSED |
| Filename extension (`OC_FILE`, `IFHEX`, `IFEXE`) | DEBUG examines the final path component and rejects an overlong suffix before DOS can truncate it. Verified a binary load beneath a .HEX directory and that writes using .HEXX or .EXEX report an invalid parameter and preserve both existing destination files. | CLOSED |
| EMS allocation and mapping (`XA`, `XM`) | XA and XM now parse, store and pass word-sized page counts and logical pages. XM keeps its byte-sized physical page. Verified allocation of 0101h pages, mapping logical page 0100h to physical page 00h, and deallocation under EMM386. | CLOSED |
| EMS status (`XS`) | XS now obtains the active count from EMS function 4Bh and total capacity from 5402h. Under EMM386, XS reported two active handles before deallocation and one afterward, out of FFh on both calls. | CLOSED |
| EMS detection (`XM_GET_MAN_STATUS`) | DEBUG now opens EMMXXXX0, verifies it is a character device, closes the handle, and checks manager status and LIM version. Detection no longer depends on the INT 67h offset. Verified both EMM386 and an ordinary file of the same name on a system without EMS. | CLOSED |
| Startup switches (`FILECHK`, `OC_FILE`) | A leading unknown switch now emits a DEBUG-prefixed diagnostic on stderr and exits with status 1. Verified bare startup, standalone /?, and forwarding /? after the program name. | CLOSED |
| Startup command tail (`PARSCHK`, `PREPNAME`) | Startup now terminates the tail at its counted PSP boundary before parsing or copying. Conversion preserves quoted double-byte spaces, converts unquoted ones and drops an incomplete final pair. Verified the child PSP bytes with padding beyond the declared length. | CLOSED |
| Startup message failure (`DSTRT`) | When PRE_LOAD_MESSAGE fails, DEBUG now retains the diagnostic and exits with status 1. Verified the incorrect-DOS-version path. | CLOSED |
| DOSHELP (`doshelp/doshelp.hlp`, DEBUG entry) | The topic documents standalone `DEBUG /?`, bare `DEBUG` opening the prompt, and `?` at the prompt. Verified that standalone `/?` displays the topic and `/?` after a program name reaches that program’s command tail. | CLOSED |

## SUBST

| Priority | Location | Finding and smallest proposed correction | Status |
|---|---|---|---|
| Medium | `subst.c:217,250,315,387` | Argument reconstruction passes the null `argv[argc]` sentinel to `strcat`. Several paths also copy from a null source into a one-byte array to restore ES. Use the established JOIN approach for ES and consume only real arguments. Verify the compiler-generated segment handling as well as list, map and remove. | OPEN |
| Medium | `subst.c:236–277,399–445`, `common/errtst.c:181` | Parser copies into 64-byte filename and diagnostic buffers lack bounds and explicit termination. `Insert` then gives `rootpath` an 80-byte buffer and ignores its error return. That routine requires space for the current directory plus the relative argument before normalization. Bound the parser spans, provide the required workspace and reject an expansion error before examining the result or changing a CDS. Preserve DBCS separator handling. | OPEN |
| Low | `subst.c:583–618`, DOSHELP SUBST | Under DOS, `SUBST /Z` writes an unprefixed diagnostic to stderr and returns 1. Bare SUBST lists mappings on stdout, a default the help topic omits. Add the prefix and document the list form. | OPEN |
| Low | `subst/Makefile`, `_parse.asm:50,59` | Incremental builds can reuse stale objects after edits to parser headers or the included parser assembly. Add the actual prerequisites when touching this command. | OPEN |

## RESTORE

| Priority | Location | Finding and smallest proposed correction | Status |
|---|---|---|---|
| High | `rtfile1.c:397–415` | On a short write, `dos_write_error` passes an uninitialized pointer to `DOSQFSINFO`. The mapper writes 18 bytes through it on success. The caller also dereferences it when the query fails, then uses the result to decide whether to delete the destination. Supply a real local structure and check the query result before using it. | OPEN |
| High | `rtfile.c:117–133,185–239`, `rtfile1.c:227–243,349–368` | RESTORE can replace an existing destination before confirming the source range. On the CONTROL path, a read overwrites the seek status and a write overwrites the read status. In both formats, matching read and write counts can conceal early EOF. Close and final mode errors also disappear before the partial-file flag is cleared. Validate the source part, bound each request to bytes remaining, check DOS status before using counts, and require successful completion before marking the file restored. Test preservation of an existing destination separately from cleanup of a new partial file. | OPEN |
| High | `rtfile1.c:75–93,138–191,236–243`, `rtfile.c:117–120` | RESTORE caches the target directory before entering it. Failed directory creation or a failed final `chdir` can fall through to creating a drive-relative filename in the previous directory. A DOS error in AX is also saved as a handle and its nonzero value can be interpreted as success. Propagate the directory/create result, bound the directory-component scan and record the directory and handle only on success. | OPEN |
| High | `rtnew1.c:468–489,568–617`, `rtfile1.c:252–293` | The CONTROL reader reads two bytes into a one-byte header-length object, then trusts the on-disk length for a fixed-size header. Directory traversal loses seek errors and accepts short records. The extended-attribute reader likewise trusts the disk length for a 4,086-byte buffer. Check supported record sizes, exact counts, valid offsets and forward progress before consuming records or opening the destination. Retain support for headers with and without extended attributes. | OPEN |
| High | `rtold1.c:509–531`, `rt1.h` | Reading a complete legacy header does not establish that its 78-byte path field ends in NUL. An unbounded copy then reads beyond the field. Validate the terminator and destination capacity before splitting the path. | OPEN |
| Medium | `rtold1.c:257` | Destination selection treats every open failure as a missing file and sets the create flag. Distinguish file/path absence from sharing and access errors, particularly for `/N`. | OPEN |
| Medium | `rtdo.c:261` | The find-next loop tests bit 0 (read-only) because equality binds before bitwise AND in the subdirectory test. With an ordinary file ahead of a valid read-only archive, `/D` reported no backup and returned 4. Use the same directory-bit test as the find-first path. | OPEN |
| Medium | `rtold1.c:357`, `restpars.c:964,973` | The time filter compares FAT two-second units with command-line seconds. At 12:01:40 a file incorrectly passed `/E:12:01:30` and failed `/L:12:01:30`. Convert the file time to seconds and retain inclusive equality. | OPEN |
| Medium | `restpars.c:74,400` | Argument reconstruction includes the null sentinel and does not reserve space for all terminators. The separate device check examines every suffix of the destination. DOS rejected the ordinary filename `SILICON` as `CON` with status 4. Bound reconstruction and apply DOS device-name rules to the filename component. | OPEN |
| Medium | `restore.c:112`, `rtdo.c:19`, `rtt3.c:24`, `rtfile.c:22` | Different translation units define the transfer-buffer pointer as near and far in a small-model program. Give the allocation module one far-pointer definition and share a matching declaration with its consumers. Check the link map and a multi-buffer transfer. | OPEN |
| Low | `restpars.c:88`, DOSHELP RESTORE | DOSHELP marks the destination optional. `RESTORE B:` actually exits 4 with an unprefixed missing-target diagnostic on stderr. Correct the documented syntax and prefix the diagnostic, preserving the exit status. | OPEN |

## BACKUP

| Priority | Location | Finding and smallest proposed correction | Status |
|---|---|---|---|
| High | `backup.c:1433–1453,2419–2454,3518–3542` | With no matching source, BACKUP reaches cleanup without acquiring a target. On a fixed disk, non-append cleanup nevertheless deletes files in the existing target's `\BACKUP` directory and attempts to remove the directory. Restrict failure cleanup to files and directories this run created. Keep deliberate replacement during target preparation a separate operation. | OPEN |
| High | `backup.c:2631–2653,2944–2957,3000–3029,3499–3509,3637` | A failed source read can return an indeterminate count. A short read ends the copy without reconciling it with the known source size. BACKUP clears the source archive bit and counts the file, while CONTROL finalization also ignores seek, write and close results. Propagate transfer errors, count only confirmed bytes and mark completion only after the corresponding data and metadata succeed. | OPEN |
| High | `backup.c:2779–2825` | On a short target write, the retry starts at the beginning of the buffer. Part lengths omit the first successful bytes, free space is narrowed to a word, and the next-volume write can itself be short. Advance the buffer position and archive offsets by each confirmed count exactly once, and carry only the remaining bytes to the next disk. Verify all parts by restoring and comparing the entire file. | OPEN |
| High | `backup.c:2904–2931,3148` | Append changes the existing last-disk marker before validating the directory chain. Its traversal and link update ignore seek errors, short reads and short writes. Validate the existing chain and its terminating link before mutation, and preserve a readable prior archive on append failure. Cover fixed-disk append as well as removable media. | OPEN |
| High | `backup.c:1393–1414,4040–4069` | Drive classification ignores open and IOCTL failures. The wrapper can return an uninitialized byte, which then selects fixed or removable target preparation. Require successful classification before either destructive preparation path and close only acquired handles. | OPEN |
| Medium | `backup.c:149,2248,3156–3157`, `backup.h:258` | Every three-digit volume extension needs four bytes with its terminator, but `ext` has three. A maximum-length 8.3 name is also copied with its terminator into a 12-byte on-disk field. Bound the volume number, size the in-memory extension correctly and write the filename as a fixed-width field. Preserve the packed on-disk layout. | OPEN |
| Medium | `backup.c:343,803,1011,1214–1220` | Argument reconstruction includes the null sentinel. Source and log path copies lack destination bounds. FORMAT lookup scans the environment byte by byte for `PATH=`, allowing matches inside another variable, and copies without a capacity. Bound each destination and examine environment entries at their starts. | OPEN |
| Medium | `backup.c:956` | The source device check compares every trailing substring against reserved names. DOS rejected the ordinary filename `SILICON` as `CON` with status 4. Match the actual filename component and keep true device names rejected. | OPEN |
| Low | `backup.c` (parser and target preparation), DOSHELP BACKUP | Bare BACKUP returns 4 and writes an unprefixed missing-source diagnostic to stderr. DOSHELP describes `/A` but omits the normal replacement scope. Prefix the diagnostic and explain that a new backup clears files from the removable target's root or the fixed target's `\BACKUP` directory. | OPEN |

### Review evidence and regression coverage for these three commands

- The source review followed the linked command modules, C/assembly parser and message interfaces, shared CDS and DOS mapper calls, both archive formats, and the build and help entry points. Rows without a DOS observation are source findings. The cleanup, full-disk, and interrupted-transfer consequences above were assessed by inspection.
- On a DOS 4 guest, the three command binaries were compared byte for byte with their repository build outputs before testing. SUBST mapped, listed, accessed and removed a directory. Removing a mapping over a physical drive also restored access to its original root. Both CONTROL and legacy BACKUPID restores returned the original 4,354 bytes, including embedded NUL and Ctrl-Z. Listing with `/D` preserved existing destination contents and left missing files absent. Removable-media `BACKUP /A` retained the first entry and `RESTORE /N` recovered the appended file byte for byte.
- The guest used disposable disk images, an explicit completion marker and a bounded timeout. The command-help check passed for all three. The checked-in BACKUP batch smoke test lists restored output without asserting its bytes. Keep byte comparisons and exit-status checks when extending it. Fixed disks, multi-volume transfers, SHARE/redirectors, drive aliases, DBCS and disk I/O failures still need targeted runtime coverage. The full regression suite was not run for this documentation-only review.
- Keep the DOS interfaces, archive layouts, compiler memory model and command-specific return codes as compatibility contracts. The immediate ownership and error-handling fixes fit the existing modules and mapper interfaces. A shared parser, a new platform abstraction, broad module splitting, naming changes and performance tuning would add regression exposure without resolving these findings. No performance measurement was needed for this review.
