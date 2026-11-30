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
| Raw binary load bounds (`BINLOAD`) | `L` compared a destination offset divided by 32 with an allocation measured in 16-byte paragraphs. It now subtracts the requested address from the allocation end in bytes and checks the full file length. Verified an exact fit at an unaligned offset and rejection past the end. | CLOSED |
| Raw binary load errors (`BINLOAD`, `RDWR`) | `L` checks both seeks and each read, reports DOS errors and premature EOF on stderr, and counts only bytes actually loaded in `BX:CX`. Verified both seek failures, a read fault after 32 bytes, EOF after 65,552 bytes, a recoverable short read, and an empty file. | CLOSED |
| Raw binary load handles (`NO_MEM_ERR`) | `L` closes the input handle before reporting insufficient memory. Verified 24 consecutive oversized loads followed by a successful, byte-checked load in the same DEBUG session. | CLOSED |
| Final binary transfer (`RDWRLOOP`) | When the remaining length fits in a word, the loop replaces its `FFF0h` chunk limit with the full remaining length. At a nonzero normalized offset the resulting buffer can cross the segment boundary. Cap the final request as well as the earlier ones. | OPEN |
| Intel HEX records (`READHEX`) | The loader discards the record type, skips the checksum, and treats any zero byte count as EOF. Validate the type, length, address range and checksum before storing a data record. Recognize the EOF record explicitly and diagnose unsupported record types. | OPEN |
| Intel HEX input and cleanup (`GETCH`, `HEXDONE`) | A refill assumes all 512 bytes are valid and ignores DOS read errors. Physical EOF or Ctrl-Z can take the completion path from a nested call, and completion and parse errors leave the file open. Track the returned byte count, reject truncated records and close the handle through a single exit. | OPEN |
| Single-step interrupt mask (`SETTRACE`, `GOREENTER`) | On the IBM-compatible build, tracing masks all hardware IRQs and restores the saved mask on re-entry even on later CPUs. Restrict the PIC workaround to the 8086/8088 path and restore the mask only when DEBUG changed it. | OPEN |
| Register display (`DISPREG`) | The operand preview fetches a word even for a byte operand. At offset `FFFFh`, the word fetch crosses the segment limit and can fault on a 386. Fetch only the required bytes and handle the word boundary explicitly. | OPEN |
| Named file write length (`WRT_LENGTH`) | A signed comparison accepted `8000h` through `FFFFh` as the high word of the byte count. `W` now uses an unsigned comparison and ignores every `BX` above `000Fh`. Verified single-byte writes to an existing file with `BX=8000h` and to a new file with `BX=FFFFh`. | CLOSED |
| Other named file write failures (`WRTFILE`) | A DOS seek, write or close error is reported as insufficient disk space. An I/O error after resizing or writing can leave an existing file partially replaced. Distinguish a short write from a DOS error and report when the original contents may have changed. | OPEN |
| EXE load length (`GDOPEN`) | DEBUG subtracts a fixed 512 bytes from the low word of the file length, without borrowing from the high word. Use the MZ header length in paragraphs, validate it against the executable size, and calculate the reported load size with full-width arithmetic. | OPEN |
| Filename extension (`OC_FILE`, `IFHEX`, `IFEXE`) | A period in a directory component can be remembered as the filename extension. The tests also compare only three extension characters. Reset the extension at each path separator and require an exact final-component suffix before selecting HEX or executable handling. | OPEN |
| EMS allocation and mapping (`XA`, `XM`) | DEBUG parses only two hexadecimal digits for the page count and logical page and stores each in a byte. Accept the word-sized EMS values and pass all 16 bits to the manager. Keep the physical-page argument at its API width. | OPEN |
| EMS status (`XS`) | DEBUG prints a constant `00FFh` as the total handle capacity. Keep the active count from EMS function `4Bh` and query the manager for its capacity with `5402h`. | OPEN |
| EMS detection (`XM_GET_MAN_STATUS`) | DEBUG checks only the offset of INT 67h. It rejects a valid handler at offset zero and treats any nonzero offset as grounds to call it. Verify the `EMMXXXX0` character device before querying manager status and version. | OPEN |
| Startup switches (`FILECHK`, `OC_FILE`) | A leading unknown switch reaches filename processing. The parser can reach DOS before setting the start of the filename. Reject invalid DEBUG switches on stderr with a `DEBUG:` prefix and a failing ERRORLEVEL. Preserve bare interactive startup, standalone `/?`, and switches passed after a debuggee filename. | OPEN |
| Startup command tail (`PARSCHK`, `PREPNAME`) | Conversion and copying scan for a carriage return without enforcing the length at PSP offset `80h`. Bound both operations by the supplied tail length and keep double-byte characters intact. | OPEN |
| Startup message failure (`DSTRT`) | When `PRE_LOAD_MESSAGE` fails, DEBUG prints the diagnostic and exits with ERRORLEVEL 0. Return a nonzero status on that failure. | OPEN |
| DOSHELP (`doshelp/doshelp.hlp`, DEBUG entry) | The topic documents standalone `DEBUG /?`, bare `DEBUG` opening the prompt, and `?` at the prompt. Verified that standalone `/?` displays the topic and `/?` after a program name reaches that program’s command tail. | CLOSED |
