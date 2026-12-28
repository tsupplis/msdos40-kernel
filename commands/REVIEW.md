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

| Priority | Area | Finding and result | Status |
|---|---|---|---|
| Medium | Argument reconstruction and ES | The parser now consumes only real arguments. A linked assembly routine restores ES from DS where the C code previously copied from a null pointer. Verified the generated calls and DOS map, list, access and remove operations. | CLOSED |
| Medium | Parser spans and path expansion | Filename and diagnostic spans are bounded and terminated. The caller supplies space for the current directory and relative operand and checks the result from `rootpath` before updating the CDS. | CLOSED |
| Low | Diagnostics and DOSHELP | Invalid switches retain status 1 and have a SUBST prefix on stderr. The help topic now documents listing mappings without arguments. | CLOSED |
| Low | Incremental build | The Makefile declares the parser headers and included assembly as prerequisites. Checked which objects rebuild after a prerequisite changes. | CLOSED |

## RESTORE

| Priority | Area | Finding and result | Status |
|---|---|---|---|
| High | Short writes | The free-space query now receives a local structure and its return code is checked before use. Verified a full destination preserves the existing file and removes the partial output. | CLOSED |
| High | Incomplete transfers | Both archive formats use checked seeks, reads, writes and counts. RESTORE finishes a temporary file before replacing the destination. Verified truncated CONTROL-format payloads against existing and absent files, both archive formats on ordinary input, and byte-for-byte recovery across two volumes. | CLOSED |
| High | Destination directory and handle | RESTORE checks each directory change or creation and records the output handle only after a successful create. Verified a missing directory can be created and a filename collision leaves the previous directory's files intact. | CLOSED |
| High | CONTROL and extended-attribute readers | The parser reads one length byte, accepts the two supported header sizes, checks exact reads and rejects backward directory links and oversized extended-attribute records. Verified an extended header without EA data. | CLOSED |
| High | Legacy header path | The legacy reader bounds the search for the terminator and checks path and filename lengths before copying them. | CLOSED |
| Medium | Missing destination | Only file-not-found and path-not-found qualify as absent during selection. Other DOS errors are reported. The separate installation-time issue under `/N` is listed below. | CLOSED |
| Medium | Archive discovery | Both directory search paths now test the subdirectory attribute. Verified listing with an ordinary file ahead of a read-only archive. | CLOSED |
| Medium | Time filters | The filter converts FAT two-second units before comparing them with command-line seconds. Verified both sides of the cutoff and inclusive equality. | CLOSED |
| Medium | Arguments and device names | Argument reconstruction reserves space for termination and omits the null sentinel. The device check examines the filename component. Verified an ordinary file named SILICON. | CLOSED |
| Medium | Transfer buffer | The allocator owns the far pointer and consumers share its declaration. Verified a transfer larger than 64 KiB by comparing the restored bytes. | CLOSED |
| Low | Missing target and DOSHELP | The missing-target message includes the RESTORE prefix on stderr and still returns 4. DOSHELP shows the required destination. | CLOSED |
| High | Missing-only installation (`rtfile1.c`, `install_file`) | With `/N`, DOS installs the completed temporary file with a no-replace rename. In a DOS test a second file appeared just before that rename. RESTORE returned 4, kept the new arrival intact and removed its temporary file. | CLOSED |
| Medium | Failed replacement rollback (`rtfile1.c`, `discard_partial`) | If both the install and rollback renames fail, RESTORE writes the saved original’s full path to stderr. Injected both failures under DOS and verified that the reported filename contained the original bytes. | CLOSED |

## BACKUP

| Priority | Area | Finding and result | Status |
|---|---|---|---|
| High | Cleanup ownership | Failed initialization now removes only files and directories acquired by this run. Verified that a no-match backup to a fixed disk preserves both existing archive files byte for byte. | CLOSED |
| High | Source reads and archive completion | Reads are bounded by the remaining source size. Premature EOF, DOS errors, and failed archive commits are checked before clearing the source archive bit. The separate source-sharing issue is listed below. | CLOSED |
| High | Multi-volume short writes | Each confirmed count advances the buffer position, file offsets and part sizes. Verified a 1,900,000-byte file spanning two volumes by restoring and comparing every byte. | CLOSED |
| High | Append validation (`backup.c`, `find_append_link`) | Before publishing an append, BACKUP walks every declared 34- or 38-byte file header within the directory limit. Removing the last 34-byte header previously produced status 0 followed by an unreadable catalog. The regression now requires status 4 and byte-for-byte preservation of both archive files. | CLOSED |
| High | Drive classification (`removable_drive`, `mapper/ioctl.asm`) | BACKUP queries DOS 4408h directly. For an unsupported query it accepts a fixed-drive fallback only when 4409h identifies a remote drive. An injected unsupported query on a local fixed disk returned 4 and preserved both existing archive files. | CLOSED |
| Medium | Volume and filename fields | The in-memory extension holds three digits and a terminator. Volume numbering is bounded and the on-disk filename remains a fixed-width field. Verified a maximum-length 8.3 name round-trips. | CLOSED |
| Medium | Argument, source, log and environment bounds | The parser skips the null argument sentinel and bounds path copies. FORMAT lookup checks environment variable names at entry boundaries. Its handling of long PATH values is listed below. | CLOSED |
| Medium | Source device names | BACKUP checks the filename component for a reserved device. Verified that SILICON can be backed up and restored byte for byte. | CLOSED |
| Low | Missing operands | BACKUP prefixes the missing-source and missing-target diagnostics on stderr and retains status 4. | CLOSED |
| High | Source archive bit (`open_source_file`, `do_copy`, `reset_archive_bit`) | BACKUP checks the size under a deny-write open and keeps that handle through both archive commits and the archive-bit update. A source growing from seven to eight bytes between enumeration and open returned 4 with its bit set. A retry archived all eight bytes. With SHARE installed, DOS denied the protected attribute updates. BACKUP reported both filenames, preserved their bits, backed up both files and returned 2. | CLOSED |
| High | Interrupted removable append (`close_out_current_target`) | When an append spans the original final disk, BACKUP defers the visible directory update and final-disk marker until the file’s continuation is committed. It requests the original disk to publish those changes, then the current disk to resume. Ctrl-C at the first swap returned 3 and preserved the old catalog and its listing. Verified a 1,900,000-byte round trip, an already-full original disk, and an append with files on either side of the spanning file. | CLOSED |
| Medium | Append rollback I/O (`clean_up_and_exit`) | BACKUP checks and commits the restored directory link or count and last-disk flag before truncating. A second injected DOS write failure produced an incomplete-rollback diagnostic and preserved the tail. A recoverable disk-full append restored both files byte for byte. | CLOSED |
| Medium | FORMAT search on a long PATH (`get_path`) | BACKUP walks the PATH one directory at a time and bounds each canonical FORMAT.COM candidate. A DOS process with an oversized first component and a valid later component found FORMAT.COM and completed the backup. | CLOSED |

### Verification

The final DOS regression suite passed all 85 jobs with zero failures or skips. The four focused RESTORE tests passed under PCE, including the truncated append regression. Additional tests on disposable DOS images covered both supported CONTROL file-header sizes, fixed and removable targets, interrupted appends, shared files, and injected I/O and rename failures. The distribution build and media content check passed. The packaged BACKUP binary matched the tested build on the 360 KB and 1.44 MB images. The packaged RESTORE binary matched on the 1.44 MB image.

## COMMAND

| Priority | Area | Correction and DOS verification | Status |
|---|---|---|---|
| High | In-place COPY on a full disk | COPY records the append position and saves any physical suffix that ASCII mode would overwrite. A failed transfer restores the suffix and original length. Disk-full tests compared the original bytes for binary input, a trailing Ctrl-Z and a Ctrl-Z followed by 768 bytes. The destination disk contained only the original files after cleanup. | CLOSED |
| High | In-place COPY confirmation | The overwrite prompt preserves the DOS open function. Yes appended the expected bytes and returned control to the batch. No left the destination intact. | CLOSED |
| High | Missing concatenation source | COPY checks explicitly named additional sources before replacing the output and rejects a missing name during the copy. A missing middle operand returned failure and preserved both an in-place source and a separately named existing destination. An unmatched wildcard and timestamp-only `+,,` retained their behavior. | CLOSED |
| Medium | External program exit status | The resident `/C` exit path returns the saved child status. A program exiting with 37 returned exactly 37 to its caller. The COMMAND help topic documents this behavior. | CLOSED |
| Medium | Invalid startup arguments | Startup writes a COMMAND-prefixed catalog diagnostic to stderr, restores the parent’s shell state and exits with status 1. An unknown switch, duplicate `/D`, out-of-range `/E` and `/MSG` without `/P` stopped before the `/C` command. Redirected stdout remained empty. Bare COMMAND accepted EXIT and returned. | CLOSED |
| Low | Startup directory and device | The parser accepts a directory followed by a console device as documented in DOSHELP. `COMMAND A:\ COM1 /C ECHO BOTH` delivered the marker to the serial console. | CLOSED |
| High | Redirection filename bounds | The scanner reserves the terminator in each filename buffer. The last fitting output and input names worked. Each first overlong name produced a syntax error, and the next command redirected successfully. | CLOSED |
| High | Append redirection errors | DOS opens or creates the target without truncation. COMMAND checks device detection, every seek and the EOF-byte read before installing stdout. Five injected open, seek and read failures returned failure and preserved all five target files byte for byte. Verified new, empty, ordinary and Ctrl-Z-terminated files and the NUL device. | CLOSED |
| High | In-place COPY interrupted by Ctrl+C | A DOS break after the first destination write restored the original bytes and removed the hidden recovery file before control returned to the calling batch. | CLOSED |
| High | Short reads during COPY rollback preparation | COPY continues reading the physical suffix until EOF or the memory buffer fills. A 16-byte first read followed by a destination write failure preserved the complete original file. | CLOSED |
| Medium | Failed commit during COPY rollback | COPY commits the restored destination before deleting its recovery file. When DOS rejected both the append commit and the rollback commit, COPY returned failure and printed the name of the retained file. Its contents matched all 769 bytes of the original suffix. | CLOSED |
| High | Hidden and system concatenation sources | COPY rejects explicitly named files that its FCB search would skip before opening the destination. Both cases preserved an existing output. A hidden directory used as an operand still supplied its ordinary files. | CLOSED |
| Medium | COPY argument status | Invalid switches, missing and extra operands, and invalid COPYCMD defaults return failure. The invalid-switch case also returned failure through `COMMAND /C`. | CLOSED |
| Medium | Input and output redirection status | Opening a missing input and creating output below a missing directory each stopped the command and set a failing ERRORLEVEL. | CLOSED |

The focused DOS regression is `tests/test_pce_command`. It boots a disposable image with the current COMMAND.COM and checks persisted FAT contents after the batch completes.

## KEYB

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Keyboard definition reads (`keybcmd.asm`, `GET_LANG` and `READ_LANG_TAB`) | The language table scan accepted a short header or table and used an unchecked record count. KEYB now bounds the count before multiplication, requires complete reads, and bounds an ID group by the remaining records. Truncated headers and tables, a zero language count, and a count above buffer capacity all returned a definition-file error and preserved the active French layout. A truncated ID table was rejected and the shipped French layout loaded with /ID:120. | CLOSED |
| Medium | Resident standard input (`keybcpsd.asm`, `COPY_SD_AREA`) | The resident PSP retained redirected handle 0. The close loop now includes handle 0. After installation with redirected input, the DOS probe verified that all five standard handle slots were closed. | CLOSED |
| Low | Diagnostic stream (`keybcmd.asm`, `ERROR1` through `ERROR4`) | Argument and definition-file errors now use stderr with the KEYB prefix. With stdout redirected, invalid layout, invalid switch, and bad definition files left the output files empty. Bare queries still reported the active FR and US layouts on stdout. | CLOSED |

The focused regression is `tests/test_pce_keyb`. It boots the packaged KEYB.COM, checks the resident PSP in DOS, and inspects the redirected files on the scratch FAT image.

## XCOPY

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Replacing an existing destination (`xcopy.asm`, `CREATE_A_FILE` and `INSTALL_OUTPUT`) | XCOPY used to truncate an existing destination before writing and delete it on a short write. Replacements now use a sibling file. After successful close, DOS renames the original aside and installs the replacement. A full floppy and a failed installation rename both preserved the original bytes. A successful replacement larger than 64 KiB matched the source. | CLOSED |
| High | Disk-full exit status (`xcopy.asm`, `WAF_DISKFULL`) | The short-write path stored ERRORLEVEL through the transfer-buffer segment. It now writes to the program data segment. On a nearly full floppy the copy returned ERRORLEVEL 4, reported insufficient disk space, and counted zero files. | CLOSED |
| High | Final close and `/M` (`xcopy.asm`, `WFB_WRITE`) | A failed timestamp or destination close previously counted the copy and could clear the source archive bit. XCOPY now checks both operations before publishing or counting a replacement. Injected timestamp and close errors preserved the destination and archive bit. A successful /M control cleared the bit. | CLOSED |
| Medium | Missing source (`xcopy.asm`, `CHK_FILE_NOT_FOUND`) | A missing source previously reported success and printed the diagnostic on stdout. It now returns ERRORLEVEL 1, names the missing file on stderr, and leaves the copy count on stdout. | CLOSED |
| Medium | Empty directory tree with `/S /E` (`xcopy.asm`, `CHK_FILE_NOT_FOUND`) | XCOPY created the empty child but reported “File not found” and returned 1. It now uses the parsed source type when no files were copied. The DOS regression verified the child on the destination disk, a zero-file count, no missing-file diagnostic and ERRORLEVEL 0. An explicit missing filename with the same switches still returned 1 and was named on stderr. | CLOSED |

The focused regression is `tests/test_pce_xcopy`. It checks DOS status, file contents, archive attributes, and temporary-file cleanup on disposable FAT media. Replacing an existing file requires enough free space for the staged copy.

## DRIVER.SYS

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Explicit track count (`driver.asm`, `SetDrvParms`) | The 48-TPI default overwrote an explicit `/T:80` with 40. Initialization now applies the 40-track default only when `/T` is absent. DOS reports 40 cylinders and 720 sectors for `/F:0`, and 80 cylinders and 1,440 sectors with `/F:0 /T:80`. | CLOSED |
| High | FAT capacity after a track override (`driver.asm`, `SetDrvParms`) | The 80-track override retained a 1,024-byte FAT for 1,074 bytes of entries. Initialization now sizes each FAT for the final data area. DOS IOCTL 440Dh/0860h reported three 512-byte sectors per FAT for `/F:0 /T:80` and two for the 40-track default. The boot regression also verified that geometries exceeding the FAT12 cluster limit or the 16-bit sector count consumed no drive letter. | CLOSED |
| Medium | Change-line override (`driver.asm`, `Handle_Switches`) | The parser recorded `/C`, but the registered drive omitted the flag. Initialization now copies the change-line bit into the descriptor before BIOS registration. On a physical drive with the bit clear, DOS reported it clear on the first alias, set on the alias with `/C`, and inherited on a subsequent alias without `/C`. | CLOSED |

The original boot probe also confirmed that omitting `/D` registered no alias. The permanent `d_driver` regression reads the recommended parameters through DOS IOCTL 440Dh/0860h. It then uses IOCTL 440Fh to select the alias before reading a marker written through B:. This avoids the BIOS disk-swap prompt during headless testing. A separate boot with the original single-alias configuration verified both `DIR C:` and the marker contents after selecting C:.

## UMBS.SYS

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Range validation before initialization (`umbs.asm`, `CheckRanges` and `InitNextBlock`) | The initialization pass accepted conventional RAM. It now checks every start segment against A000h before clearing any configured range. The AT boot rejected a list containing a conventional-memory range after a valid range and also rejected overlapping ranges. | CLOSED |
| Medium | UMB ownership and release (`umbs.asm`, `CheckIfUMBorXMSrequest`) | Allocation previously discarded the granted segment, so release returned 80h. The resident list now retains the segment and marks its length as allocated. The XMS probe verified exhaustion, rejected an interior segment and a double release with B2h, and reacquired the same 4 KiB block after release. | CLOSED |
| Medium | Standalone XMS version (`umbs.asm`, `XMSrequest`) | Standalone UMBS previously returned AX=0000h. It now reports XMS 2.0 with no HMA. In the chained configuration the native HIMEM version, HMA, and extended-memory services remained available. | CLOSED |

The existing `tests/test_pce_himem_at` regression exercises range rejection and the XMS interface on AT boots. Its discovery probe checks release and reuse with UMBS alone and with native HIMEM underneath.

## NLSFUNC

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Country lookup across buffer refills | A refill could revisit a directory record and leave Taiwan/437 unreachable. NLSFUNC now refills at the current record's absolute offset. DOS function 6501h returned the requested country and code page for all 46 shipped pairs. | CLOSED |
| Medium | Installation errors | Invalid switches previously returned success. The parser now sets a failing exit code. The regression checks an invalid switch and a missing data file with stdout redirected. | CLOSED |
| Medium | Resident resource ownership | The installer now obtains its PSP from DOS, frees its environment and closes handles 0 through 4 before staying resident. A DOS probe located the installed interrupt handler's PSP and verified its environment pointer was zero and all five handle slots were closed after installation with redirected input. | CLOSED |
| High | Short country-table reads | NLSFUNC checks the actual bytes read before consuming a record or copying a table. A country change publishes its tables after every requested read succeeds. Four cuts in a country file, spanning its header, country record, table list and payload, each returned a DOS error. A late table failure preserved the active US locale. A complete file switched to Japan/932 and supplied all 256 expected collation bytes. | CLOSED |
| Medium | Returning to a single-byte country | Installing an empty DBCS table now writes the terminating zero pair used by INT 21h/6300h. The DOS regression verified both Japanese lead-byte ranges before switching to the US and an empty list afterward. The pre-fix executable retained the Japanese ranges. | CLOSED |

The focused DOS regression is `tests/test_pce_nlsfunc`. It also exercises the COUNTRY.SYS generator. A separate boot with country 049 configured verified that bare NLSFUNC resolved all 46 pairs and a second installation returned 80.

## REPLACE

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Existing destination on disk full | REPLACE previously deleted the original after a short write. It now writes a sibling, checks timestamp and close, and retains the original until the new name is installed. A floppy with 2,048 bytes free preserved the original when replacing it with an 8,192-byte file. Timestamp, close and installation-rename failures also preserved the original. The DOS tests cover read-only rollback, an occupied temporary name and successful `/A`, `/R` and `/S` copies. | CLOSED |
| Medium | Missing-source diagnostic | An explicitly missing source now returns 2, names the file on stderr and leaves redirected stdout empty. | CLOSED |
| High | Rollback inside the critical-error handler | REPLACE now lets a failed DOS call return before rolling back. The regression forced a real INT 24h on the installation rename. For both Abort and Fail, the rename returned an error, REPLACE exited with status 1, and the original survived with no temporary file. The pre-fix executable exited inside the handler. If DOS forbids Fail, the handler restores APPEND and terminates without attempting file rollback. | CLOSED |
| Medium | APPEND state after a failed installation rename | Normal exits now restore APPEND through the common exit routine. A failed installation rename previously changed the APPEND status from B001h to 0000h. With the fix, DOS found a file through the configured APPEND directory both before and after the failed rename. | CLOSED |

The focused DOS regression is `tests/test_pce_replace`. Replacing a file requires space for both the original and the staged copy until publication.

## RECOVER

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Writing both copies of a large FAT | A multi-chunk transfer left the caller's buffer and count at the final chunk, corrupting the second FAT. The disk writer now preserves the original transfer parameters. Both disk routines return immediately on a failed intermediate chunk. After recovering a healthy 13-byte file on a volume with two 256-sector FATs, the entire disk matched its pre-run image byte for byte. | CLOSED |
| Medium | Failure exit status | Initialization and recovery errors now survive cleanup. An empty invocation, an invalid switch and a nonexistent file each returned failure. The healthy file returned 0 and DOS reported all 13 bytes recovered. | CLOSED |

The large-FAT regression in `tests/test_pce_chkdsk` exercises both utilities against the same volume geometry.

## COUNTRY.SYS

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Publishing the generated file | MKCNTRY now checks creation, the byte count, close and rename before reporting success. It writes a sibling and retains any original until publication. Disk full, an occupied destination directory and a failed close each returned failure. An existing catalog survived the failed close, unrelated temporary and backup names were preserved, and a successful rebuild matched the packaged file byte for byte. | CLOSED |
| Medium | Country identity for code page 437 | The Japanese, Korean, PRC and Taiwanese records previously shared US country ID 1. They retain their CP437 formatting defaults and now carry their own country IDs. DOS returned 81, 82, 86 and 88 respectively. | CLOSED |

The full DOS suite passed all 90 jobs with zero failures or skips. Root `make check` passed. The packaged NLSFUNC.EXE, REPLACE.EXE, RECOVER.COM and COUNTRY.SYS matched the tested build outputs byte for byte.

## SHARE

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Unsupported multiplex requests (`gshare2.asm`, `Freeze`) | Unclaimed low-numbered subfunctions now chain to the previous multiplex handler. Source inspection verified the self-loop was removed. | CLOSED |
| Medium | Resident environment (`gshare2.asm`, `SHAREINIT`) | The installer clears the PSP field after DOS releases the environment. The DOS memory probe found a zero environment segment in the resident PSP. | CLOSED |
| Medium | Documented lock limit (`gshare2.asm`, `ShComndParse`, and DOSHELP) | DOSHELP now documents the minimum and default of 20. Separate DOS boots verified the existing limits of 20 for `/L:1` and 21 for `/L:21`. | CLOSED |

Bare SHARE installed successfully. An invalid switch wrote to stderr and returned failure. The existing GW-BASIC SHARE regression matched all three reference cases.

## PRINT

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| Medium | Failure exit status (`print_t.asm`, transient exit) | PRINT retains a request failure through queue reporting and resident installation. An invalid switch and a missing file both returned failure. Installation, a valid submission, and cancellation returned zero. | CLOSED |
| Medium | Resident environment (`print_t.asm`, initialization) | PRINT clears the PSP field after DOS releases the environment. The resident PSP probe verified a zero environment segment. | CLOSED |

Bare PRINT accepted Enter for its default PRN device. A subsequent bare invocation reported the empty queue. A valid file was queued, and `/T` emptied the queue.

## SELECT

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| High | Replacing an existing installation file (`mod_copy.asm`, `CREATE_A_FILE` and `WAF_DISKFULL`) | The internal copy routine writes a create-new sibling, closes it, then renames it into place with rollback. A diagnostic entry linked to the production copy object preserved the original bytes on a full disk and a failed installation rename. A successful 8 KiB replacement matched its source and an occupied temporary name survived. | CLOSED |
| High | Counting an unfinished copy (`mod_copy.asm`, `WFB_WRITE`) | The internal copy routine checks timestamp and close before publication or counting the file. Injecting each failure through DOS returned failure, preserved the original bytes and left no owned temporary file. | CLOSED |
| High | Installation media selection (`sstub.asm`, `CHECK_DISKETTE` and EXEC) | The launcher probes and executes the absolute A: installation path. With B: current and distinct diagnostic children on both drives, the launcher returned the A: child’s status of 7. | CLOSED |
| Medium | Failure status and output (`sstub.asm`, `select1.asm` and `select0.asm`) | The launcher propagates child status and checks DOS resize and EXEC errors. Direct SELECT.EXE with invalid arguments returned failure and sent its diagnostic to stderr with redirected stdout empty. | CLOSED |
| Medium | Recovery after a failed rollback (`mod_copy.asm`, `restore_original`) | SELECT stops after copy cleanup, writes the destination and actual backup paths to stderr, and returns failure. With SEL000.BAK occupied, the packaged installer identified C:\CONFIG.400 and C:\SEL001.BAK. The backup contained the original bytes. | CLOSED |
| Medium | Repeatable copy failure coverage (`tests/test_pce_install`) | The installer regression injects one or two rename failures on disposable hard disks. It checks the continue prompt after successful restoration, the recovery diagnostic and failure status after failed restoration, both original and unrelated file contents, and the remaining temporary and backup names. | CLOSED |

The existing `tests/test_pce_install` regression passed a full installation from the 1.44 MB floppy, then booted the installed hard disk with DOS high and verified HELP. That regression launches SELECT.EXE directly.

## PRINTER.SYS

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| Medium | Hardware code-page numbers (`parser.asm`, `PARSE_MAIN` and `PARSE_COMP`) | The scalar and list parsers validate the full numeric value before narrowing it. Two DOS boots rejected 65973 in scalar and list form. The 4201 control still prepared and selected page 437. | CLOSED |
| Medium | PRINT activity check (`cpspm10.asm`, `CHECK_PRINT_ACTIVE`) | The driver queries the resident spooler before external code-page changes. PRINT answers from its queue without re-entering the printer driver. The DOS regression verified rejection during a print job and successful selection after cancellation. | CLOSED |

With the documented 4201 configuration, MODE prepared, selected and reported code page 437. With no device argument, the driver supplied no code-page service on LPT1. SHARE, PRINT and SELECT displayed their DOSHELP topics through `/?`; `HELP PRINTER.SYS` displayed the driver topic. All five packaged binaries, including both SELECT entry points, matched the local build outputs byte for byte.

## KEYBOARD.SYS

| Priority | Area | Finding and verification | Status |
|---|---|---|---|
| Medium | French 120 Ctrl keys (`kdffr120.asm`) | The XT table now counts every translation. With the original catalog, Ctrl at both the French A and Q positions produced ASCII 01h. On the same XT the rebuilt catalog returned 01h for A and 11h for Q. | CLOSED |
| Medium | Explicit layout and ID (`kdfnow.asm`) | The catalog groups French and Belgian ID 120 together, includes both Swedish and Finnish ID 153, and identifies the US/103 entry as US. The original KEYB.COM accepted all 20 explicit layout/ID combinations. The DOS regression checks both languages for each shared ID, their default code pages, US/103, and preservation of the active layout after a mismatched ID. | CLOSED |
| Medium | Conflicting Ctrl mappings (`kdffr120.asm`, `kdffr189.asm`, `kdfbe.asm`, `kdfge.asm`) | Removed six earlier entries which masked Ctrl mappings at the bracket and backslash positions identified by the same layout's third-shift table. BIOS INT 16h returned 2B1Ch for Ctrl+backslash on all four XT layouts and 0C1Dh for Ctrl+right bracket on enhanced FR/189. The FR/120 P12 mapping was verified in the binary. | CLOSED |
| Low | Spanish and UK entry counts (`kdfsp.asm`, `kdfuk166.asm`, `kdfuk168.asm`) | The Spanish enhanced shifted table now counts 15 pairs, and both UK XT tables count all three. BIOS returned underscore for Spanish Shift+scan 35h and backslash for scan 2Bh on both UK IDs. The binary regression checks translation counts, unique scans and table boundaries across the catalog. | CLOSED |
| Low | Resident size (`kdfnow.asm`) | The header allows 419 bytes for state logic. Moving 19 bytes from the common-table allowance preserves the resident allocation. The largest filtered common section measured 500 bytes against 631 available. A single resident KEYB switched from the original catalog to the rebuilt catalog and back. | CLOSED |
| Low | Incremental build (`kernel/keyboard/Makefile`) | Marking `asminc/postequ.inc` newer scheduled all 18 layout objects for assembly. Marking `asminc/copyrigh.inc` newer scheduled the EOF object. Both dry runs scheduled the final link and conversion. | CLOSED |

The 37 layout/code-page selections across 17 layouts and all 20 explicit layout/ID combinations passed under DOS. Eight XT and three enhanced-keyboard probes read actual BIOS key results. The packaged catalog on each of the three system volumes carrying it matched the rebuilt 23,296-byte output.

Root `make check` passed. The full DOS suite passed all 90 jobs with zero failures or skips.

## XMA2EMS.SYS and XMAEM.SYS testability

The kernel build produces both drivers. Distribution floppies omit them because successful operation on a supported configuration remains unverified. The refusal checks below used the binaries packaged before that change.

| Path | Evidence and acceptance condition | Status |
|---|---|---|
| Unsupported PC and invalid arguments | Two scratch DOS boots used the packaged drivers on the suite's QEMU PC/486 configuration. XMAEM reported an unsupported system. Bare XMA2EMS reported a missing adapter, and XMA2EMS with `/BAD` reported a parameter error. Both boots reached AUTOEXEC and DOS returned file-not-found when opening each of `386XMAEM` and `EMMXXXX0`. | VERIFIED |
| Model 80 software path | Use a PS/2 Model 80 with a 386 and extended memory. Load XMAEM first, then XMA2EMS, with other memory managers omitted. XMA2EMS opens `386XMAEM` and queries the highest XMA block with DOS IOCTL 440Ch/0060h. Check that result, open `EMMXXXX0`, then use INT 67h to allocate two pages, write distinct data through the same page frame, remap and read both, release the handle and verify the original free-page count. 86Box implements this machine. [86Box machine definitions](https://github.com/86Box/86Box/blob/master/src/machine/machine_table.c) | UNTESTED |
| XMA adapter paths | XMA2EMS also probes an XMA 1 card on older PCs and XMA/A or XMO hardware on PS/2 Models 50 and 60. Each path needs the corresponding adapter or a verified emulation. The existing EMM386 regression exercises a different EMS provider. | UNTESTED |

## EMM386.SYS

The production driver at `8b4e681` has a sound division between installation, LIM services and the 386 monitor. XMS allocation records whether it owns a handle or a lock, and the installer can unwind a refusal. UMB selection, mapping and publication are distinct steps. VCPI borrows whole 16 KiB LIM frames, issues 4 KiB grants, excludes the physical DMA exchange bank and returns a frame after its last grant is released. These ownership rules are worth preserving.

| Priority | Path | Correction and evidence | Status |
|---|---|---|---|
| High | V86 string I/O | Scalar and string I/O share device dispatch. The DOS probe writes a spare DMA page register with OUTS and reads it back with scalar IN and INS. The original driver failed this probe. | CLOSED |
| High | Descending DMA | The mapper checks the byte interval below the programmed starting unit, retains the controller's starting address and preserves the original exchange-bank slot assignment. The VCPI test observes contiguous backing across two EMS frames for both byte and word channels. The original driver failed the descending probe. Direction changes now rewrite the address only for tracked channels. The regression reads back the masked channel 0 address `023456h` after switching to decrement mode. The existing floppy-sector read also passes. | CLOSED |
| Medium | DMA setup | The mapper validates all frames before exchanging any. An unrepresentable range keeps the channel masked. A temporary QEMU device trace of two explicit enable attempts showed the controller receiving a mask while the range contained duplicate frames and an enable after the count was corrected. Guest mask-register readback returned zero for both states even with EMM386 absent and was unsuitable as an assertion. | CLOSED |
| Medium | 386 I/O prefixes | Trapped port I/O honors operand width, address width, and the OUTS source override. The guest checks an ES override, 32-bit index and repeat-count handling, and dword input. Other privileged instruction handlers retain their existing scope. | CLOSED |
| Medium | Incremental build | Make now schedules the consuming assembly objects when the DOS request, page or descriptor includes change. The DMA C object also depends on the shared LIM record definition. Verified with forced-newer prerequisites and an isolated component build. | CLOSED |

The DMA mapper uses the existing LIM mappable-page record and typed declarations for its assembly entry points. VCPI continues to own its 4 KiB grants through the existing whole-frame LIM allocation rules.

All 29 EMM386 modes passed on QEMU's 486 with zero failures or skips. A clean component build matched the workspace driver and the copies on all three system floppy sizes byte for byte (92,336 bytes, SHA-256 `5eb5be5f634cd793efedc3fe19f7448b69de9454ba1a0918c00efb17c36f1b51`). DOS reported 23,856 conventional bytes in EMS mode, 23,184 in NOEMS mode and 24,176 after EXE installation. Reverse-DMA coverage checks the physical mapping on masked channels. The floppy-sector read exercises ascending DMA on emulated hardware. Physical 386 hardware, ISA peripherals and third-party DOS extenders remain unverified.

Root `make check` passed. The full DOS regression on the rebuilt distribution passed all 90 jobs with zero failures or skips, including the XT refusal check and the RAMDRIVE tests.

## RAMDRIVE.SYS

| Priority | Area | Original finding | Correction and verification | Status |
|---|---|---|---|---|
| High | Incomplete absolute I/O (`ramdrive.asm`, `MEMIO`) | The sector-to-word conversion can truncate a request while the driver reports the full sector count. On a 256 KiB XMS disk with 512-byte sectors, DOS absolute reads of 256 and 512 sectors both returned success and left the final sector of the destination buffer untouched. Reads of 128 and 129 sectors matched the independent final-sector read. | MEMIO now divides the request into transfers of at most 32 KiB. A 257-sector write and read starting near a segment boundary passed on conventional, XMS and EMS disks. Single-sector reads independently checked the entire write. | CLOSED |
| High | FAT12 capacity (`CLUSHOME`) | When two candidate FAT sizes alternate, the iteration limit accepts the last candidate without checking its capacity. The boot sector of a 173 KiB disk advertised 340 data clusters. Including the two reserved entries requires 513 bytes, but the FAT occupied 512. The 174 KiB control had two FAT sectors. | At the iteration limit the driver keeps the larger of the last two FAT sizes. On the 173 KiB disk the FAT covered every data cluster and both reserved entries. | CLOSED |
| High | Memory ownership after DOS rejects a sector size (`SET_SECTOR`, `XMS_INIT`) | RAMDRIVE accepts a 1,024-byte sector before checking whether DOS can register it. On the packaged floppy, DOS rejected `128 1024 /E` with “Sector size too large in file RAMDRIVE.SYS”. An XMS free-memory measurement taken before RAMDRIVE loaded and again in AUTOEXEC showed that the rejected drive still held 128 KiB. The 512-byte control registered and could be read. | INIT now checks the DOS sector-size limit before allocating memory. With 1,024-byte sectors the guest had no C: and free XMS matched the pre-installation reading. The 512-byte control passed. | CLOSED |
| High | EMS format errors (`INIMEMIO`, `DRIVE_SET`) | Source inspection shows that initialization records failed boot-sector, FAT and root-directory writes for every backend, but only the XMS path tests the flag. After an EMS format write fails, INIT can still return one unit and retain the EMS allocation for an incomplete volume. | INIT now checks the format result for every backend. When the test fixture declined the first format write, further writes stopped, C: was absent, free EMS pages returned to baseline and INT 19h matched its original vector. | CLOSED |
| High | EMS transfer error cleanup (`new_code`, `ab$33`) | Source inspection shows that the page-frame overlap path saves four words of transfer state. A page-mapping failure discards three before restoring the mapping context. The return then uses the remaining saved word as its return address, so the caller cannot reliably receive the device error. | The error exit now discards all four words. A temporary diagnostic build returned DOS device error 2, restored the caller’s mappings and completed the same read on retry. The ordinary driver also passed a page-frame read with an independent sector comparison and a sentinel in the other window. | CLOSED |
| High | Partial EMS reads and writes (`MEMIO`) | When the second page mapping failed during a two-sector transfer, RAMDRIVE copied the first sector and reported zero completed. | The EMS backend counts words copied within each chunk. The page-frame regression checks the DOS error, a count of one, the contents of both sectors and the restored mapping for reads and writes. A separate 66-sector check reported 65 completed when the last mapping failed. | CLOSED |
| Medium | Numeric operands (`GETNUM`) | Decimal overflow wraps before the range checks for all three positions. Separate DOS boots accepted `65600` as 64 KiB, `64 66048` as 512-byte sectors and `64 512 65568` as 32 root entries. Each consumed a drive letter. | The parser checks carry after both the decimal multiply and the addition. With all three formerly accepted configurations in CONFIG.SYS the guest had no C:. | CLOSED |
| Low | DOSHELP (`RAMDRIVE.SYS` topic) | The packaged topic omits the bare defaults, numeric limits and host sector-size restriction. A bare installation produced a 64 KiB conventional disk with 512-byte sectors and 64 root entries. The parser accepts 16–4,096 KiB, sector sizes of 128, 256, 512 or 1,024 bytes, and 2–1,024 root entries. | The packaged help now states the defaults, ranges, rounding and host limit. The corrected topic was verified on the 360 KiB, 720 KiB and 1.44 MB system sets. | CLOSED |

A clean MASM build produced a 9,294-byte RAMDRIVE.SYS (SHA-256 `eeeb19521e3634338ae5bd12380e7d89c113dafb70df564cc961b0e26c5b31d2`). The driver matched the distributed copies on all three floppy sizes. All 23 cases in the original memory disk tests passed on a QEMU 486, including 80,000-byte file round trips with conventional, XMS and EMS memory. The page-frame regression uses the ordinary driver. In the separate diagnostic build, a single successful mapping was made to report failure before the copy, so the caller could check the error, the untouched destination, the restored mapping and a successful retry. The diagnostic build was used only on a scratch floppy.

On the PCE XT, `d_ramdrv` reached its completion marker. CHKDSK reported 122 allocation units on the 64 KiB volume and FC confirmed the file copy. Earlier boots rejected both `/Z` and `/A /E` without assigning C:. The boot console displayed `RAMDrive: Invalid parameter` for `/Z`. The driver uses DOS standard output for its initialization messages and signals rejection through the INIT unit count. CONFIG.SYS loading has no process ERRORLEVEL. The hardware-specific AT&T 6300 PLUS `/U` path remains source-reviewed only.

## SMARTDRV.SYS

| Priority | Area | Original finding | Correction and verification | Status |
|---|---|---|---|---|
| High | Multi-track reads ([region calculation](../kernel/smartdrv/smartdrv.asm#L2686), [read-ahead](../kernel/smartdrv/smartdrv.asm#L2049)) | On a 255-head disk, a 35-sector read starting at head 254 returned the correct final sector through the BIOS. With either XMS or EMS caching, the final sector came from the start of cylinder 0. Adding multiple heads in `DH` loses the carry before `adj_hd_trk` adjusts the cylinder. | The shared head adjustment uses the carry from each head addition. On a 255-head disk with 17 sectors per track, the memory disk tests (`tests/test_pce_memdisk` and `tests/test_qemu_memdisk`) check every word of the 35-sector read and a 51-sector read with the third track already cached. Both reads passed through the BIOS alone and with XMS or EMS caching. Discarding carry at either site independently made both cached cases fail. | CLOSED |
| High | EMS cache hits ([`FIRST_MOVE`](../kernel/smartdrv/smartdrv.asm#L3450)) | With the caller’s direction flag set, BIOS and XMS reads returned the full sector. An EMS cache hit reported success but left the destination untouched after the first word. The ordinary EMS copy reaches `REP MOVSW` with the flag still set and copies backwards. | The ordinary EMS copy now clears DF before `REP MOVSW`. With DF set, the memory disk tests (`tests/test_pce_memdisk` and `tests/test_qemu_memdisk`) verified all 512 bytes, intact guards on both sides and DF still set on return. The BIOS read counter advanced once for the uncached control and stayed unchanged on XMS and EMS hits. | CLOSED |
| Medium | EMS resize IOCTLs ([shrink](../kernel/smartdrv/smartdrv.asm#L1075), [grow](../kernel/smartdrv/smartdrv.asm#L1206)) | A one-byte shrink request reduced a 256 KiB cache to 240 KiB. Both handlers read the two-byte page count after the command byte without checking the declared packet length. | Both handlers require three bytes before reading the page count. In DOS, shrink and grow requests of zero, one and two bytes returned zero bytes transferred. SMARTDRV’s allocation and the EMS manager’s free-page count stayed unchanged. Three-byte requests moved the cache from 16 pages to 15 and back to 16. | CLOSED |
| Medium | CONFIG.SYS cache size ([`GETNUM`](../kernel/smartdrv/smartdrv.asm#L4707)) | `SMARTDRV.SYS 65664` installed a 128 KiB cache. Decimal conversion retains only the low 16 bits, so the range check sees 128. | `GETNUM` reports overflow from the multiply or the digit addition. Separate boots rejected `65664` and `65536128` with `SMARTDrive : Invalid parameter`, left the device absent and preserved free XMS. The leading-zero control `000128` installed a 128 KiB cache. | CLOSED |
