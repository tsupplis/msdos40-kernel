# GW-BASIC 3.23 equivalence inventory

Target: the project’s 3.23 DOS binary and 4.01N under identical inputs. The alphabetical reference supplies the named language entries. Additional rows cover editor operations, program startup, operators, interchange and adapter configurations. A row is one work item. Inconclusive means the probe ran but could not isolate the intended behavior. Compound operands, boundary values and device profiles require further cases within it.

Sources: [Microsoft GW-BASIC User’s Reference and Guide, July 1987](https://bitsavers.computerhistory.org/pdf/microsoft/msdos_3.3/MS-DOS_GW-BASIC_198707.pdf), [1989 guide and command-line reference](https://bitsavers.trailing-edge.com/pdf/microsoft/gw-basic/Microsoft_GW-BASIC_Users_Guide_and_Reference_1989.pdf). Supplementary syntax must be verified against the project’s executable.

402 work items: 396 matched, 0 different, 0 inconclusive, 6 intentional.

## Evidence

Matched applies to the input, configuration and observations listed in the row. A matching error or successful statement return establishes only that outcome. The default guest is MS-DOS 4.01N. Display work uses PCE EGA/VGA or QEMU VGA. Event tests require the corresponding event source, file locking requires a SHARE-enabled configuration for successful operations, and printer and serial tests require a captured output device.

- Q — [paired DOS observations](../tests/common/gwaudit.jsonl) with the [paired runner](../tests/test_pce_gwaudit) and [probe inputs](../tests/common/gwcases.txt). Q entries record historical QEMU runs. Case 216 was rechecked on both PCE adapters. Results retain the reference and build outputs. Statement acceptance alone leaves device delivery, audio, timing and underlying limits unqualified.
- PCE — paired observations recorded on headless PCE with the same runner and JSONL format. Palette registers return the programmed values on VGA. PCE EGA returns FFh on that port, so the EGA cases verify statement execution only.
- A — [arithmetic and language probes](../gwbasic/tests/gwmatrix.bas), checked against the optional reference.
- L — [shared language assertions](../tests/common/gwlang.bas), executed by the [emu2 test](tests/test_emu2_gwbasic) on both interpreters and the [PCE test](../tests/test_pce_gwbasic) on the floppy.
- P — [shared program-management session](../tests/common/gwprog.txt), with output and listing assertions in both GW-BASIC tests.
- F — [bidirectional DOS file tests](../gwbasic/tests/test_emu2_gwcompat).
- X — prior two-way 13×3 sprite experiment, 39 pixels and 28 payload bytes per color mode. A permanent oracle for the cross-interpreter experiment remains to be added.
- [4.01N graphics regression](../tests/common/gwvideo.bas) exercises additional forms. Local-only results leave the direct comparison open.

## Running the paired regression

With `gwbasic/gwbasic.ref` present, root `make regression` includes `tests/test_pce_gwaudit --quick --check`. This runs 118 probes on both binaries in one headless PCE boot, using the project's `tests/run_tests` runner. Select a headless `pce-ibmpc` via PATH. Set `IMG` to pin all comparisons to a private DOS boot image. Each interpreter runs the BASIC fixtures in succession and writes its observations on the scratch floppy. Root tests also run `tests/test_pce_gwaudit --editor --check`: thirteen interactive comparisons share a second PCE boot. They record VGA text cells and the BIOS cursor at the live Ok prompt. Case 301 also records all ten macro expansions through INKEY$.

Root tests repeat case 110 and run two locking fixtures together with DOS SHARE installed (`tests/test_pce_gwaudit --share --check`). Cases 374–377 exercise whole-file and range operations with SHARE absent. Ordinary disk I/O uses DOS handles in both configurations. The separate 4.01N regression `tests/test_pce_gwbasic` checks handle exhaustion (BASIC error 67, DOS error 4), protection against deleting an open file, and byte-exact recovery after a disk-full write and RESUME.

PCE is the default for the paired audit, including timer and PLAY handler delivery and single cases such as `tests/test_pce_gwaudit --check 216`. For program probes, `PCE_VIDEO=ega` or `PCE_VIDEO=vga` selects the adapter. Interactive editor probes use VGA. Use `tests/test_pce_gwprobe --check 293` for an isolated BIOS keyboard and cursor probe. The historical QEMU measurements remain in the reference data.

For the selected IDs, the gate checks each case marked **Matched** against both the live 3.23 run and its recorded output. Incomplete observations fail in every category. The three default PCE batches rerun 132 of the 252 recorded case IDs. The other 120 retain earlier observations. Across all 252 records the matrix lists 251 matched, 0 different, 0 inconclusive and 1 intentional case. A known difference that now matches is reported for review. After verifying a fix, update that case’s JSONL record, matrix status and counts together. Root tests also run `tests/test_pce_gwega` on both binaries with four EGA profiles (64K/256K, color/monochrome) and VGA. This requires a PCE build with configurable EGA memory. The remaining inventory rows use the other evidence listed above.

Case 46 exercises both a write-protected floppy and a DOS character driver that rejects writes. Under RESUME NEXT both interpreters report out of paper at PRINT and again at explicit CLOSE, with matching ERL, ERR, ERDEV, ERDEV$ and EXTERR(0). When the active handler issues an unqualified CLOSE, both invoke it again with ERL = 65535 and error 27. The paired regression checks both forms.

With the nested handler in [gwnested.bas](../tests/common/gwnested.bas), both versions report error 27 at lines 30 and 110. With output redirected both emit two plain syntax diagnostics. At the live console each diagnostic reads `Syntax error in 110`, followed by `Ok` and the editable line. Case 294 checks both cursor positions, on the last digit of `65535` at zero-based column 15, and checks a syntax error on the second screen row of a wrapped line.

Both interpreters keep EXTERR across RUN and CLEAR issued from an error handler, and clear it at RESUME (case 403). The audit starts a fresh interpreter after case 46 so later fixtures have independent initial conditions.

Case 396 holds CTS low from OPEN and checks that both interpreters report error 24. Its [loopback fixture](../tests/common/gwcts.bas) starts with CTS high, verifies that the receiver gets H, drops CTS immediately before a one-byte PUT, and checks the modem status, error and received byte. In 12 paired trials 3.23 delivered the byte in seven and timed out in five. 4.01N timed out in all twelve and delivered no byte. 4.01N deliberately honors CS100 after the transition. The regression accepts either observed outcome for 3.23 and requires the timeout and empty receiver for 4.01N.

Case 280 compares all eight MBF bytes under /D. SQR, SIN, COS, TAN, ATN, LOG, EXP and fractional powers match the 3.23 reference for the permanent inputs. The [math fixture](../tests/common/gwdmath.bas) checks mixed operand types, the 32767/32768 power boundary, zero and negative bases, overflow, underflow and domain errors. A separate emu2 comparison matched all 255 LOG inputs (one per nonzero MBF exponent), 240 EXP inputs and 180 fractional powers byte for byte, plus 103 boundary and error cases. The emu2 regression also checks whether execution continues after untrapped errors and the sign of a saturated result. A separate PCE comparison over 60 exact arguments per function (signs, multiples of PI, 1D-10 to 1D5 and random values) found 4.01N within 1.03 units in the last place for SIN, 1.12 for COS, 1.74 for TAN and 0.90 for ATN. 3.23 lost up to 1.9D11 units near multiples of PI. Identical results: 40 SIN, 45 COS, 32 TAN and 54 ATN; the rest differ by about one unit in the last place. With an 8087, double multiplication and division run on the coprocessor. The [8087 test](../tests/test_pce_gwnpx) checks 1500 products and 1500 quotients against exact round-to-nearest-even results, and requires them and the math fixture's /D results to be identical with and without the 8087. The emu2 test checks 3000 of each on both interpreters. The sign of a division overflow follows 3.23 and is excluded from the exact comparison. The /I probe exercises buffer reuse and both configured limits.

Case 286 uses the same tiny program at each low-memory boundary. Ordinary 4.01N startup allocates file buffers on demand. A separate emu2 sweep measured its minimum at 261 paragraphs versus 329 for 3.23. With fixed buffers and /I/F:2/S:64, the paired PCE run measured 298 versus 297 paragraphs. These minima depend on the program and interpreter build.

Both SHELL probes now run with and without an explicit /M:,4096. In both configurations, a substitute command processor checks interrupt ownership. Neither interpreter owns any of the seven sampled vectors while the child executes, and PLAY(0) returns zero afterwards. 4.01N accepts up to 123 command bytes so that the /C prefix and terminating carriage return fit the DOS PSP. With lengths 124–127, 3.23 passes a length that leaves insufficient room for the terminator or the entire command.

Case 40 covers DOS environment entries whose names and values contain no embedded NUL. In a separate PCE run, 3.23 accepted a value containing NUL and exposed a suffix as a separate entry. 4.01N returns error 5 before modifying the environment.

Supplementary PCE VGA probes for cases 196 and 223 compared 3.23 with 4.01N before and after the graphics parser move. Both 4.01N builds produced identical reports. The numbered cases cover the successful graphics-mode forms. The following observations describe a deliberate difference in graphics state following rejected input.

| Input | 3.23 | 4.01N |
|---|---|---|
| In `SCREEN 7`, set `VIEW (10,20)-(40,80)` and `WINDOW (-1,-2)-(3,6)` before each attempt. Try `WINDOW (1,2)-(1,3)` or `WINDOW (1,2)-(3,2)`, then inspect `PMAP(0,0)` and `PMAP(0,1)` after `RESUME NEXT`. | Error 5, then (−8, −15) | Error 5, then the previous mapping (8, 45) |
| With the same starting bounds, try `WINDOW (1,2)-(3,4) JUNK`. | Error 2, then (−15, 120) | Error 2, then (8, 45) |
| After the preceding sequence, issue `WINDOW` and `SCREEN 0`, then evaluate `PMAP(7,I)` for selectors 0 through 3. | 7 for each selector | 0 for each selector |

A fresh interpreter in `SCREEN 0` returned 0 for `PMAP(7,3)` in both versions.

All numbered probes have a matched or intentional outcome. The supplementary observations above qualify that coverage.

## Review follow-up

The 13 review findings include nine corrections and four deliberate behavior differences. These supplement the numbered matrix.

| Finding | Outcome | Evidence |
|---|---|---|
| Directory-qualified disk operations | OPEN, KILL and NAME distinguish equal 8.3 names in separate directories on a drive. A change of working directory preserves protection of an open file, including wildcard deletion. 3.23 also blocks unrelated namesakes. | gwbound.bas, gwpath.bas (default and /I), test_emu2_gwcompat |
| Failed KILL on a read-only file | Fixed. Error 75 reaches BASIC. | gwfile.bas |
| Wildcard KILL of an open file | Fixed. Error 55 protects the open file even when a wildcard matches it. | gwfile.bas |
| Random files beyond record 65535 | Fixed. Explicit and sequential GET/PUT preserve the high record word. | gwbound.bas verifies distinct bytes at records 32768, 65536 and 65537 |
| COM file-block lifetime and OPEN cleanup | Fixed. COM events survive relocation of an open file block. A rejected record length leaves the modem settings intact. | gwcom.bas |
| 16-color planar block fills | Fixed. Eight aligned pixels are written per byte in 16-color modes. Four-attribute 64K SCREEN 9 and monochrome SCREEN 10 retain pixel writes. | gw64k.bas checks the filled spans on VGA and on the 64K/256K EGA profiles |
| Large double-precision trig arguments | Fixed. SIN, COS and TAN reject magnitudes at or above 2^43. | gwbound.bas |
| FIELD buffer lifetime (#8) | Deliberate. Default startup allocates buffers on demand. Use /I for fixed buffers and 3.23-style reuse. | Case 281 |
| Invalid WINDOW (#9) | Deliberate. A rejected WINDOW preserves the previous mapping. | Cases 196 and 223 and supplementary observations above |
| Trigonometric rounding (#10) | Deliberate. Retain the measured accuracy near multiples of pi. | Case 280 and the MBF comparison above |
| Nested error and edit cursor (#11) | Fixed. The redirected diagnostics, live prompts and both cursor positions match. | Cases 46 and 294 |
| Disk PRINT comma zones (#12) | Fixed. Numeric output at a zone boundary now matches byte for byte. | gwbound.bas and test_emu2_gwcompat |
| CTS falling before PUT (#13) | Deliberate. 4.01N with CS100 times out while CTS stays low. | Case 396 and gwcts.bas |

**Open-file protection across drive letters.** In a disposable PCE DOS guest, `SUBST D: B:\ALIASES` exposed one directory under two names. With a file open for input through either name, both 4.01N and 3.23 allowed `OPEN FOR OUTPUT`, wildcard `KILL` and `NAME` through the other. All eight combinations of interpreter, opening direction and allocation mode (default or `/I/F:3`) produced the same result. Reading the replacement and renamed files and checking that the deleted and old names were absent confirmed the changes on disk. This is a shared open-file protection bug. Two network drive letters mapped to one share remain untested.

## Numbered matrix

| ID | Behavior | Configuration | Status | Evidence or observed difference |
|---:|---|---|---|---|
| 001 | `ABS` | DOS | Matched | L |
| 002 | `ASC` | DOS | Matched | A |
| 003 | `ATN` | DOS | Matched | A |
| 004 | `AUTO` | DOS | Matched | Q, case 4 |
| 005 | `BEEP` | DOS | Matched | Q, case 5; statement accepted and returned |
| 006 | `BLOAD` | DOS | Matched | F |
| 007 | `BSAVE` | DOS | Matched | F |
| 008 | `CALL` | DOS | Matched | Q, case 8 |
| 009 | `CDBL` | DOS | Matched | A |
| 010 | `CHAIN` | DOS | Matched | P |
| 011 | `CHAIN MERGE` | DOS | Matched | Q, case 11 |
| 012 | `CHAIN ALL` | DOS | Matched | Q, case 12 |
| 013 | `CHAIN MERGE DELETE` | DOS | Matched | Q, case 13 |
| 014 | `CHDIR` | DOS | Matched | L |
| 015 | `CHR$` | DOS | Matched | A |
| 016 | `CINT` | DOS | Matched | A |
| 017 | `CLEAR` | DOS | Matched | Q, case 17 |
| 018 | `CLOSE` | DOS | Matched | L |
| 019 | `COMMON` | DOS | Matched | P |
| 020 | `CONT` | DOS | Matched | Q, case 20 |
| 021 | `COS` | DOS | Matched | A |
| 022 | `CSNG` | DOS | Matched | A |
| 023 | `CVD` | DOS | Matched | L |
| 024 | `CVI` | DOS | Matched | L |
| 025 | `CVS` | DOS | Matched | L |
| 026 | `DATA` | DOS | Matched | L |
| 027 | `DATE$ read` | DOS | Matched | Q, case 27 |
| 028 | `DATE$ assignment` | DOS | Matched | Q, case 28 |
| 029 | `DEF FN` | DOS | Matched | L |
| 030 | `DEFINT` | DOS | Matched | Q, case 30 |
| 031 | `DEFDBL` | DOS | Matched | Q, case 31 |
| 032 | `DEFSNG` | DOS | Matched | Q, case 32 |
| 033 | `DEFSTR` | DOS | Matched | Q, case 33 |
| 034 | `DEF SEG` | DOS | Matched | Q, case 34 |
| 035 | `DEF USR` | DOS | Matched | Q, case 35; statement accepted and returned |
| 036 | `DELETE` | DOS | Matched | P |
| 037 | `DIM` | DOS | Matched | L |
| 038 | `EDIT` | DOS | Matched | Q, case 38 |
| 039 | `END` | DOS | Matched | Q, case 39 |
| 040 | `ENVIRON assignment` | DOS | Matched | PCE, case 40. Replace, add, case-sensitive lookup and deletion match. Growth past capacity raises error 7 and preserves the old value. An empty name raises error 5. See the embedded-NUL difference above. |
| 041 | `ENVIRON$(name)` | DOS | Matched | L |
| 042 | `ENVIRON$(index)` | DOS | Matched | L |
| 043 | `EOF` | DOS | Matched | L |
| 044 | `ERASE` | DOS | Matched | L |
| 045 | `ERDEV` | DOS | Matched | PCE, case 45. Write-protected floppy: BASIC error 70 and ERDEV 512, cleared by RESUME. |
| 046 | `ERDEV$` | DOS | Matched | PCE, case 46. ERDEV$ identifies the write-protected drive and failing character device. PRINT and CLOSE fault at the same lines after RESUME NEXT. |
| 047 | `ERL` | DOS | Matched | L |
| 048 | `ERR` | DOS | Matched | L |
| 049 | `ERROR` | DOS | Matched | L |
| 050 | `EXP` | DOS | Matched | L |
| 051 | `EXTERR` | DOS | Matched | PCE, case 51. DOS code, class, action and locus after failed OPEN and CHDIR, invalid selector and RESUME. Case 403 covers RUN and CLEAR. |
| 052 | `FIELD` | DOS | Matched | L |
| 053 | `FILES` | DOS | Matched | PCE, case 53. Bare `FILES` typed at the `Ok` prompt in a mixed directory matches the reference screen and cursor. Redirected output matches byte for byte for `CONFIG.SYS`, `*`, `*.*`, `*.BAS` and `MATCH?.BAS` at the tested widths (40 and 80 columns). The runner independently checks the free-byte count. |
| 054 | `FIX` | DOS | Matched | L |
| 055 | `FOR … NEXT` | DOS | Matched | L |
| 056 | `NEXT multi-variable` | DOS | Matched | L |
| 057 | `FRE(number)` | DOS | Matched | Q, case 57 |
| 058 | `FRE(string)` | DOS | Matched | Q, case 58 |
| 059 | `GET record` | DOS | Matched | L |
| 060 | `GET next record` | DOS | Matched | L |
| 061 | `GOSUB` | DOS | Matched | Q, case 61 |
| 062 | `RETURN` | DOS | Matched | A |
| 063 | `RETURN line` | DOS | Matched | Q, case 63 |
| 064 | `GOTO` | DOS | Matched | P |
| 065 | `HEX$` | DOS | Matched | A |
| 066 | `IF THEN statement` | DOS | Matched | L |
| 067 | `IF THEN line` | DOS | Matched | A |
| 068 | `IF GOTO` | DOS | Matched | Q, case 68 |
| 069 | `IF THEN ELSE` | DOS | Matched | Q, case 69 |
| 070 | `INPUT` | DOS | Matched | PCE, case 70. Redirected numeric and string input, prompt, echo and stored values. |
| 071 | `INPUT#` | DOS | Matched | L |
| 072 | `INPUT$(console)` | DOS | Matched | Q, case 72 |
| 073 | `INPUT$(file)` | DOS | Matched | Q, case 73 |
| 074 | `INSTR` | DOS | Matched | L |
| 075 | `INT` | DOS | Matched | L |
| 076 | `KILL` | DOS | Matched | L |
| 077 | `LEFT$` | DOS | Matched | L |
| 078 | `LEN` | DOS | Matched | L |
| 079 | `LET explicit` | DOS | Matched | A |
| 080 | `LET implicit` | DOS | Matched | L |
| 081 | `LINE INPUT` | DOS | Matched | PCE, case 81. Redirected line containing a comma, including echo and stored text. |
| 082 | `LINE INPUT#` | DOS | Matched | L |
| 083 | `LIST` | DOS | Matched | Q, case 83 |
| 084 | `LIST to file` | DOS | Matched | Q, case 84 |
| 085 | `LOAD` | DOS | Matched | P |
| 086 | `LOAD ,R` | DOS | Matched | Q, case 86 |
| 087 | `LOC` | DOS | Matched | L. PCE case 231 also checks byte position on NUL before and after 133 bytes. |
| 088 | `LOF` | DOS | Matched | L. PCE case 231 also checks NUL reports length 1 on open for append and 133 after writing 133 bytes. |
| 089 | `LOG` | DOS | Matched | L |
| 090 | `LSET` | DOS | Matched | L |
| 091 | `MERGE` | DOS | Matched | P |
| 092 | `MID$ function` | DOS | Matched | L |
| 093 | `MID$ assignment` | DOS | Matched | L |
| 094 | `MKDIR` | DOS | Matched | L |
| 095 | `MKD$` | DOS | Matched | L |
| 096 | `MKI$` | DOS | Matched | L |
| 097 | `MKS$` | DOS | Matched | L |
| 098 | `NAME` | DOS | Matched | Q, case 98 |
| 099 | `NEW` | DOS | Matched | P |
| 100 | `OCT$` | DOS | Matched | A |
| 101 | `ON ERROR GOTO` | DOS | Matched | L |
| 102 | `ON ERROR GOTO 0` | DOS | Matched | PCE, case 102. Disabling the error handler in a redirected program prints Illegal function call and returns to DOS. |
| 103 | `ON … GOSUB` | DOS | Matched | A |
| 104 | `ON … GOTO` | DOS | Matched | A |
| 105 | `OPEN INPUT` | DOS | Matched | Q, case 105 |
| 106 | `OPEN OUTPUT` | DOS | Matched | P |
| 107 | `OPEN APPEND` | DOS | Matched | P |
| 108 | `OPEN RANDOM` | DOS | Matched | Q, case 108 |
| 109 | `OPEN legacy mode string` | DOS | Matched | L |
| 110 | `OPEN ACCESS and sharing` | DOS | Matched | PCE, case 110. OPEN FOR INPUT ACCESS READ SHARED reads ALPHA from an existing file. |
| 111 | `OPTION BASE 0` | DOS | Matched | Q, case 111 |
| 112 | `OPTION BASE 1` | DOS | Matched | L |
| 113 | `PRINT` | DOS | Matched | Q, case 113 |
| 114 | `PRINT USING` | DOS | Matched | Q, case 114 |
| 115 | `PRINT#` | DOS | Matched | L |
| 116 | `PRINT# USING` | DOS | Matched | L |
| 117 | `PUT record` | DOS | Matched | L |
| 118 | `PUT next record` | DOS | Matched | Q, case 118 |
| 119 | `RANDOMIZE seed` | DOS | Matched | Q, case 119 |
| 120 | `RANDOMIZE prompt` | DOS | Matched | PCE, case 120. Prompt, redirected seed 203 and resulting RND value. |
| 121 | `READ` | DOS | Matched | L |
| 122 | `REM` | DOS | Matched | Q, case 122 |
| 123 | `apostrophe comment` | DOS | Matched | Q, case 123 |
| 124 | `RENUM` | DOS | Matched | P |
| 125 | `RESET` | DOS | Matched | Q, case 125 |
| 126 | `RESTORE` | DOS | Matched | L |
| 127 | `RESTORE line` | DOS | Matched | A |
| 128 | `RESUME` | DOS | Matched | Q, case 128 |
| 129 | `RESUME NEXT` | DOS | Matched | L |
| 130 | `RESUME line` | DOS | Matched | L |
| 131 | `RIGHT$` | DOS | Matched | L |
| 132 | `RMDIR` | DOS | Matched | L |
| 133 | `RND negative` | DOS | Matched | Q, case 133 |
| 134 | `RND zero` | DOS | Matched | Q, case 134 |
| 135 | `RND positive or omitted` | DOS | Matched | Q, case 135 |
| 136 | `RSET` | DOS | Matched | L |
| 137 | `RUN` | DOS | Matched | P |
| 138 | `RUN line` | DOS | Matched | Q, case 138 |
| 139 | `RUN file` | DOS | Matched | Q, case 139 |
| 140 | `RUN file,R` | DOS | Matched | Q, case 140 |
| 141 | `SAVE tokenized` | DOS | Matched | P |
| 142 | `SAVE ASCII` | DOS | Matched | P |
| 143 | `SAVE protected` | DOS | Matched | F |
| 144 | `SGN` | DOS | Matched | A |
| 145 | `SHELL command` | DOS | Matched | PCE, case 145. With default startup and /M:,4096 both create the child file, preserve a BASIC variable and pass the child interrupt/PLAY checks. |
| 146 | `SHELL interactive` | DOS | Matched | PCE, case 146. With default startup and /M:,4096 both start the command processor, accept EXIT and resume with the original BASIC variable. |
| 147 | `SIN` | DOS | Matched | L |
| 148 | `SPACE$` | DOS | Matched | A |
| 149 | `SPC` | DOS | Matched | Q, case 149 |
| 150 | `SQR` | DOS | Matched | A |
| 151 | `STOP` | DOS | Matched | PCE, case 151. STOP in a redirected program prints Break and returns to DOS before a queued CONT. |
| 152 | `STR$` | DOS | Matched | A |
| 153 | `STRING$ numeric` | DOS | Matched | L |
| 154 | `STRING$ string` | DOS | Matched | A |
| 155 | `SWAP` | DOS | Matched | L |
| 156 | `SYSTEM` | DOS | Matched | L |
| 157 | `TAB` | DOS | Matched | Q, case 157 |
| 158 | `TAN` | DOS | Matched | A |
| 159 | `TIME$ read` | DOS | Matched | L |
| 160 | `TIME$ assignment` | DOS | Matched | PCE, case 160. Setting TIME$ two hours ahead and reading TIMER returns the set time within 2 seconds; the original time is then restored. |
| 161 | `TIMER function` | DOS | Matched | L |
| 162 | `TROFF` | DOS | Matched | Q, case 162 |
| 163 | `TRON` | DOS | Matched | Q, case 163 |
| 164 | `USR` | DOS | Matched | Q, case 164 |
| 165 | `VAL` | DOS | Matched | L |
| 166 | `VARPTR(variable)` | DOS | Matched | Q, case 166 |
| 167 | `VARPTR(file)` | DOS | Matched | Q, case 167 |
| 168 | `VARPTR$` | DOS | Matched | Q, case 168 |
| 169 | `WHILE … WEND` | DOS | Matched | A |
| 170 | `WRITE` | DOS | Matched | Q, case 170 |
| 171 | `WRITE#` | DOS | Matched | L |
| 172 | `CIRCLE` | Display | Matched | Q, case 172 |
| 173 | `CLS` | Display | Matched | Q, case 173 |
| 174 | `CLS 0/1/2` | Display | Matched | Q, case 174 |
| 175 | `COLOR text` | Display | Matched | Q, case 175 |
| 176 | `COLOR CGA` | Display | Matched | Q, case 176 |
| 177 | `COLOR EGA` | Display | Matched | Q, case 177 |
| 178 | `CSRLIN` | Display | Matched | Q, case 178 |
| 179 | `DRAW` | Display | Matched | Q, case 179 |
| 180 | `GET graphics` | Display | Matched | X |
| 181 | `INKEY$` | Display | Matched | Q, case 181 |
| 183 | `KEY ON` | Display | Matched | Q, case 183; statement accepted and returned |
| 184 | `KEY OFF` | Display | Matched | Q, case 184; statement accepted and returned |
| 186 | `LINE` | Display | Matched | Q, case 186 |
| 187 | `LINE B` | Display | Matched | Q, case 187 |
| 188 | `LINE BF` | Display | Matched | Q, case 188 |
| 189 | `LOCATE` | Display | Matched | Q, case 189 |
| 190 | `PAINT solid` | Display | Matched | Q, case 190 |
| 191 | `PAINT tile` | Display | Matched | PCE, case 191. CGA alternating tile rows, the 64-row CGA limit and EGA bit-plane colors. |
| 192 | `PALETTE reset` | Display | Matched | PCE, case 192, reset restores attribute 1 |
| 193 | `PALETTE attribute,color` | Display | Matched | PCE, case 193, color 15 maps to 1Fh and -1 preserves it |
| 194 | `PALETTE USING` | Display | Matched | PCE, case 194, integer array starting at index 2 sets attribute 1 |
| 195 | `PCOPY` | Display | Matched | Reference page-copy probe and [independent page checks](../tests/common/gwvideo.bas) |
| 196 | `PMAP` | Display | Matched | PCE, case 196, four mapping selectors, inverse fractions, and default rounding. See the supplementary text-mode probe above. |
| 197 | `POINT(x,y)` | Display | Matched | X |
| 198 | `POINT(selector)` | Display | Matched | PCE, case 198, selectors 0–3 and pixel readback in SCREEN 7. Both preserve the cursor after SCREEN 0 and a chained RUN |
| 199 | `POS` | Display | Matched | Q, case 199 |
| 200 | `PRESET` | Display | Matched | Q, case 200 |
| 201 | `PSET` | Display | Matched | X |
| 202 | `PUT graphics PSET` | Display | Matched | X |
| 203 | `PUT graphics PRESET` | Display | Matched | Q, case 203 |
| 204 | `PUT graphics AND` | Display | Matched | Q, case 204 |
| 205 | `PUT graphics OR` | Display | Matched | Q, case 205 |
| 206 | `PUT graphics XOR` | Display | Matched | Q, case 206 |
| 207 | `SCREEN(row,col)` | Display | Matched | Q, case 207 |
| 208 | `SCREEN(row,col,1)` | Display | Matched | Q, case 208 |
| 209 | `SCREEN 0` | Display | Matched | Q, case 209. PCE case 221 checks BIOS mode 3 at 80 columns and preservation of the text window on repeated SCREEN 0. |
| 210 | `SCREEN 1` | Display | Matched | Q, case 210 |
| 211 | `SCREEN 2` | Display | Matched | Q, case 211 |
| 212 | `SCREEN 7` | Display | Matched | X |
| 213 | `SCREEN 8` | Display | Matched | X |
| 214 | `SCREEN 9` | Display | Matched | [Paired PCE display regression](../tests/test_pce_gwega). Available on 64K/256K color EGA and VGA. Both return error 5 on monochrome EGA. |
| 215 | `SCREEN 10` | Display | Matched | PCE, case 215 and paired display regression. Available on 64K/256K monochrome EGA (0x0a). Both return error 5 on color EGA (0x09) and VGA. |
| 216 | `SCREEN active and visible pages` | Display | Matched | PCE EGA and VGA, case 216; both read 0 on page 0 and 3 on page 1. With pages omitted, SCREEN keeps the active page, shows it, and validates both against the new mode first: from page 1, SCREEN 1 and SCREEN 2 raise error 5 and leave mode 13; SCREEN 0, 7, 8 and 9 keep page 1. Both start on page 0 even when a previous program left another page displayed (`tests/test_pce_gwega` runs 3.23 first). Case 217 explicitly selects page zero. |
| 217 | `VIEW graphics` | Display | Matched | PCE, case 217, reversed viewport corners, fill, border and bounded CGA flood fill |
| 218 | `VIEW SCREEN` | Display | Matched | PCE, case 218, absolute screen coordinates and clipping |
| 219 | `VIEW reset` | Display | Matched | PCE, case 219, viewport clear and clipped diagonal, followed by full-screen reset |
| 220 | `VIEW PRINT range` | Display | Matched | PCE, case 220. Clearing and scrolling rows 5–10 preserve sentinel characters on rows 4 and 11. |
| 221 | `VIEW PRINT reset` | Display | Matched | PCE, case 221. A single-row window scrolls in place. Reset homes the cursor and releases the LOCATE range restriction. |
| 222 | `WIDTH screen` | Display | Matched | Q, case 222 |
| 223 | `WINDOW` | Display | Matched | PCE, case 223, Cartesian Y, fractional STEP and physical pixel readback. See the supplementary rejected-WINDOW probes above. |
| 224 | `WINDOW SCREEN` | Display | Matched | PCE, case 224, screen-oriented Y on a relative viewport |
| 225 | `WINDOW reset` | Display | Matched | PCE, case 225, reset preserves pixel cursor and restores identity mapping |
| 226 | `INP` | Devices | Matched | Q, case 226 |
| 227 | `OUT` | Devices | Matched | Q, case 227 |
| 228 | `WAIT` | Devices | Matched | Q, case 228 |
| 229 | `PEEK` | Devices | Matched | Q, case 229 |
| 230 | `POKE` | Devices | Matched | Q, case 230 |
| 231 | `IOCTL` | Devices | Matched | PCE, case 231. Sends FFh to the control device and reads it back. A regular file raises error 5. |
| 232 | `IOCTL$` | Devices | Matched | PCE, case 232. Reads a one-byte control reply containing NUL. A regular file raises error 5. |
| 233 | `OPEN COM` | Devices | Matched | PCE, case 233. COM1 at 9600 N81. UART loopback returns 00h, FFh and 41h, with matching receive counts and free space. |
| 234 | `OPEN device` | Devices | Matched | Q, case 234; statement accepted and returned |
| 235 | `LPOS` | Devices | Matched | Q, case 235 |
| 236 | `LLIST` | Devices | Matched | Q, case 236 |
| 237 | `LPRINT` | Devices | Matched | Q, case 237 |
| 238 | `LPRINT USING` | Devices | Matched | Q, case 238 |
| 239 | `WIDTH device` | Devices | Matched | Q, case 239 |
| 240 | `WIDTH file` | Devices | Matched | Q, case 240; statement accepted and returned |
| 241 | `PEN function` | Devices | Matched | Q, case 241 |
| 242 | `STICK` | Devices | Matched | PCE, case 242. Four disconnected axes return zero. Selector 4 raises error 5. |
| 243 | `STRIG function` | Devices | Matched | Q, case 243 |
| 244 | `STRIG ON` | Devices | Matched | Q, case 244; statement accepted and returned |
| 245 | `STRIG OFF` | Devices | Matched | Q, case 245; statement accepted and returned |
| 246 | `PLAY music` | Devices | Matched | Q, case 246; statement accepted and returned |
| 247 | `PLAY(n) queue` | Devices | Matched | PCE, case 247, queued notes counted for both selector values tested |
| 248 | `SOUND` | Devices | Matched | Q, case 248; statement accepted and returned |
| 249 | `LOCK` | DOS + SHARE | Matched | PCE, case 249. Whole-file and large record locks, owner GET/PUT, disjoint and overlapping locks through another handle. |
| 250 | `UNLOCK` | DOS + SHARE | Matched | PCE, case 250. CLOSE releases outstanding locks. Unlocking two separately locked records as one range raises error 70. |
| 251 | `ON COM(n) GOSUB` | Event source | Matched | Q, case 251; statement accepted and returned |
| 252 | `COM(n) ON` | Event source | Matched | Q, case 252; statement accepted and returned |
| 253 | `COM(n) OFF` | Event source | Matched | Q, case 253; statement accepted and returned |
| 254 | `COM(n) STOP` | Event source | Matched | Q, case 254; statement accepted and returned |
| 255 | `ON KEY(n) GOSUB` | Event source | Matched | Q, case 255; statement accepted and returned |
| 256 | `KEY(n) ON` | Event source | Matched | Q, case 256; statement accepted and returned |
| 257 | `KEY(n) OFF` | Event source | Matched | Q, case 257; statement accepted and returned |
| 258 | `KEY(n) STOP` | Event source | Matched | Q, case 258; statement accepted and returned |
| 259 | `ON PEN GOSUB` | Event source | Matched | Q, case 259; statement accepted and returned |
| 260 | `PEN ON` | Event source | Matched | Q, case 260; statement accepted and returned |
| 261 | `PEN OFF` | Event source | Matched | Q, case 261; statement accepted and returned |
| 262 | `PEN STOP` | Event source | Matched | Q, case 262; statement accepted and returned |
| 263 | `ON PLAY(n) GOSUB` | Event source | Matched | PCE, case 263, background queue crossing invokes handler |
| 264 | `PLAY ON` | Event source | Matched | PCE, case 264, event control accepted |
| 265 | `PLAY OFF` | Event source | Matched | PCE, case 265, OFF suppresses handler |
| 266 | `PLAY STOP` | Event source | Matched | PCE, case 266, STOP defers one handler until ON |
| 267 | `ON STRIG(n) GOSUB` | Event source | Matched | Q, case 267; statement accepted and returned |
| 268 | `STRIG(n) ON` | Event source | Matched | Q, case 268; statement accepted and returned |
| 269 | `STRIG(n) OFF` | Event source | Matched | Q, case 269; statement accepted and returned |
| 270 | `STRIG(n) STOP` | Event source | Matched | Q, case 270; statement accepted and returned |
| 271 | `ON TIMER(n) GOSUB` | Event source | Matched | PCE, case 271, timer expiration invokes handler |
| 272 | `TIMER ON` | Event source | Matched | PCE, case 272, event control accepted |
| 273 | `TIMER OFF` | Event source | Matched | PCE, case 273, OFF suppresses handler |
| 274 | `TIMER STOP` | Event source | Matched | PCE, case 274, STOP defers one handler until ON |
| 275 | `Program filename` | DOS startup | Matched | Q, case 275 |
| 276 | `Interactive start` | DOS startup | Matched | Q, case 276 |
| 277 | `stdin redirection` | DOS startup | Matched | PCE, case 277. With stdin and stdout redirected at the direct prompt, both omit the banner, echo the commands and emit the same Ok prompts including byte FFh. |
| 278 | `stdout redirection` | DOS startup | Matched | Q, case 278 |
| 279 | `stdout append` | DOS startup | Matched | Q, case 279 |
| 280 | `/D` | DOS startup | Matched | PCE, case 280. Compares MBF result bytes and errors, including LOG, EXP and powers with either operand double. The wider trigonometric sweep above records rounding differences. |
| 281 | `/I` | DOS startup | Matched | PCE, case 281. /I/F:2/S:64 preserves FIELD contents across CLOSE and slot reuse. Both reject file 3 with error 52 and a 65-byte record with error 5. |
| 282 | `/C:n` | DOS startup | Matched | Q, case 282. Both accepted /C:256 and ran the program. Serial buffer capacity was not measured. |
| 283 | `/F:n` | DOS startup | Matched | Q, case 283. Both accepted /F:6 and ran the program. This probe never reaches the file-number limit. |
| 284 | `/S:n` | DOS startup | Matched | Q, case 284. Both accepted /S:256 and ran the program. This probe never opens a random file. |
| 285 | `/M:n` | DOS startup | Matched | Q, case 285. Both accepted /M:49152 and ran the program. This probe does not measure available memory. |
| 286 | `/M:n,maximum block` | DOS startup | Intentional | PCE, case 286. With /M:49152 the 3071/3072-paragraph boundary matches. Only the minimum memory needed to start differs. For the tiny program, 3.23 fails at 328 and starts at 329 paragraphs; 4.01N starts at 300 because it allocates file buffers on demand. With /I/F:2/S:64, 3.23 starts at 297 paragraphs and 4.01N at 298. Behavior after startup is unaffected. |
| 287 | `Startup banner` | DOS startup | Intentional | 4.01N startup extension |
| 288 | `/NOBANNER` | DOS startup | Intentional | 4.01N startup extension |
| 289 | `/NORUN` | DOS startup | Intentional | 4.01N startup extension |
| 290 | `Enter numbered line` | Screen editor | Matched | Q, case 290 |
| 291 | `Replace numbered line` | Screen editor | Matched | Q, case 291 |
| 292 | `Delete numbered line` | Screen editor | Matched | Q, case 292 |
| 293 | `Direct command` | Screen editor | Matched | Q, case 293 |
| 294 | `Cursor left/right/up/down` | Screen editor | Matched | PCE, case 294. Arrow sequence, including the cursor before and after Up. |
| 295 | `Word left/right` | Screen editor | Matched | PCE, case 295. Word navigation and overwrite within ABC DEF. |
| 296 | `Home and End` | Screen editor | Matched | Q, case 296 |
| 297 | `Insert and Delete` | Screen editor | Matched | PCE, case 297. Intermediate ABCXDE after Insert and final ABCXE after Delete. |
| 298 | `Backspace` | Screen editor | Matched | Q, case 298 |
| 299 | `Escape line cancellation` | Screen editor | Matched | PCE, case 299. Esc discards ABCDE before entering XYZ. |
| 300 | `Tab and backtab` | Screen editor | Matched | Q, case 300 |
| 301 | `Function keys F1–F10` | Screen editor | Matched | PCE, case 301. All ten default macro byte strings and the final Ok screen after F10. |
| 302 | `Ctrl-Break and continuation` | Screen editor | Matched | PCE, case 302. Ctrl-Break (Ctrl-Scroll Lock) interrupts a running loop; both print `^C`, then `Break in 20`. After `f=7` in direct mode, CONT resumes and prints `DONE 7`. |
| 303 | `Control-key editing shortcuts` | Screen editor | Matched | Q, case 303 |
| 304 | `Logical line wrapping` | Screen editor | Matched | PCE, case 304. Paced input fills an 87-character logical line across two rows. Replacing the last character, editing the first row and pressing Return there stores the whole edited line; LIST 10 shows it identically. Screen and cursor match. |
| 305 | `Integer, single and double literals` | Language | Matched | Q, case 305 |
| 306 | `Hex and octal constants` | Language | Matched | L |
| 307 | `String literals` | Language | Matched | Q, case 307 |
| 308 | `Variable type suffixes and defaults` | Language | Matched | Q, case 308 |
| 309 | `Array dimensions and subscripts` | Language | Matched | L |
| 310 | `Addition` | Language | Matched | L |
| 311 | `Subtraction` | Language | Matched | L |
| 312 | `Multiplication` | Language | Matched | L |
| 313 | `Floating division` | Language | Matched | L |
| 314 | `Integer division` | Language | Matched | A |
| 315 | `Exponentiation` | Language | Matched | A |
| 316 | `Unary signs` | Language | Matched | L |
| 317 | `MOD` | Language | Matched | L |
| 318 | `Numeric comparisons` | Language | Matched | L |
| 319 | `String comparisons` | Language | Matched | L |
| 320 | `String concatenation` | Language | Matched | L |
| 321 | `NOT` | Language | Matched | A |
| 322 | `AND` | Language | Matched | L |
| 323 | `OR` | Language | Matched | L |
| 324 | `XOR` | Language | Matched | A |
| 325 | `EQV` | Language | Matched | A |
| 326 | `IMP` | Language | Matched | A |
| 327 | `Precedence and parentheses` | Language | Matched | A |
| 328 | `Overflow, rounding and coercion` | Language | Matched | Q, case 328 |
| 329 | `Line numbers and references` | Language | Matched | Q, case 329 |
| 330 | `Colon statement separator` | Language | Matched | L |
| 331 | `Question mark PRINT shorthand` | Language | Matched | Q, case 331 |
| 332 | `ASCII program interchange` | DOS files | Matched | F |
| 333 | `Tokenized program interchange` | DOS files | Matched | F |
| 334 | `Protected program interchange` | DOS files | Matched | F |
| 335 | `Sequential data interchange` | DOS files | Matched | F |
| 336 | `Random MBF record interchange` | DOS files | Matched | F |
| 337 | `BSAVE block interchange` | DOS files | Matched | F |
| 338 | `EGA graphics-array interchange SCREEN 7` | Display files | Matched | X |
| 339 | `EGA graphics-array interchange SCREEN 8` | Display files | Matched | X |
| 340 | `EGA graphics-array interchange SCREEN 9` | Display files | Matched | X |
| 341 | `EGA graphics-array interchange SCREEN 10` | Display files | Matched | PCE monochrome EGA switches 0x0A and 0x0B. Each interpreter saved a 13×3 four-attribute sprite and read all 39 pixels from the other interpreter’s saved array. |
| 342 | `64 KB EGA addressing` | Display files | Matched | [Paired PCE fixture](../tests/common/gw64k.bas). SCREEN 9 on color and SCREEN 10 on monochrome each recover 1,050 sampled pixels and the bottom-right corner, match plane bytes, and reject page 1. Physical hardware remains untested. |
| 343 | `Runtime error numbers, messages and recovery` | DOS | Matched | Q, case 343. ERROR 52 was trapped at line 100 in both. The probe records ERR and ERL only. |
| 344 | `DOS device errors and extended errors` | DOS | Matched | Q, case 344. Opening a missing file raised BASIC error 53 at line 100 in both. See case 51 for the EXTERR fields. |
| 345 | `DRAW movement U/D/L/R/E/F/G/H` | Display | Matched | Q, case 345 |
| 346 | `DRAW M absolute/relative` | Display | Matched | Q, case 346 |
| 347 | `DRAW B and N prefixes` | Display | Matched | Q, case 347 |
| 348 | `DRAW A and TA rotation` | Display | Matched | PCE, case 348. Rotation, accumulated fractional movement, aspect correction and angle limits. A separate degree sweep matched 722 endpoints in SCREEN 7 and SCREEN 2. |
| 349 | `DRAW C and S` | Display | Matched | Q, case 349 |
| 350 | `DRAW X substring` | Display | Matched | Q, case 350 |
| 351 | `DRAW P fill` | Display | Matched | PCE, case 351, fill color, border and exterior pixels checked |
| 352 | `DRAW variable substitution` | Display | Matched | Q, case 352 |
| 353 | `CIRCLE arc and aspect` | Display | Matched | Q, case 353 |
| 354 | `LINE styled segments` | Display | Matched | PCE, case 354, alternating mask checked across five pixels |
| 355 | `STEP relative coordinates` | Display | Matched | Q, case 355 |
| 356 | `PAINT background tile` | Display | Matched | PCE, case 356. CGA background byte controls fill across matching rows. A solid tile identical to its background raises error 5. |
| 357 | `COLOR foreground/background/border` | Display | Matched | Q, case 357 |
| 358 | `KEY user-defined event key` | Display | Matched | PCE, case 358. The first A triggers KEY(15). The handler disables the trap and INKEY$ receives the second A. Slots 15 and 20 and Shift definitions 1, 2 and 3 also matched in supplementary PCE runs. |
| 360 | `SCREEN color switch` | Display | Matched | Q, case 360 |
| 361 | `PLAY note and accidental` | Sound | Matched | Q, case 361; statement accepted and returned |
| 362 | `PLAY octave and octave shifts` | Sound | Matched | Q, case 362; both accept relative octave shifts. Speaker output uncaptured. |
| 363 | `PLAY note number and rest` | Sound | Matched | Q, case 363; statement accepted and returned |
| 364 | `PLAY length and dotted note` | Sound | Matched | Q, case 364; statement accepted and returned |
| 365 | `PLAY tempo` | Sound | Matched | Q, case 365; statement accepted and returned |
| 366 | `PLAY articulation` | Sound | Matched | Q, case 366; statement accepted and returned |
| 367 | `PLAY foreground/background` | Sound | Matched | Q, case 367; statement accepted and returned |
| 368 | `PLAY X substring and variable substitution` | Sound | Matched | Q, case 368; statement accepted and returned |
| 369 | `PRINT zones and separators` | DOS | Matched | Q, case 369. The four comma-delimited PMAP results now match in value and spacing. The paired disk-output fixture also checks the zone boundary after a long numeric field. |
| 370 | `PRINT USING numeric masks` | DOS | Matched | L (file output) |
| 371 | `PRINT USING string fields` | DOS | Matched | L (file output) |
| 372 | `PRINT USING literal escapes` | DOS | Matched | Q, case 372 |
| 373 | `OPEN LEN` | DOS | Matched | Q, case 373 (8-byte record); L (reopen and read a sparse 20-byte record file) |
| 374 | `LOCK whole file` | DOS | Matched | PCE, case 374. Returns error 70 when SHARE is absent. |
| 375 | `LOCK record range` | DOS | Matched | PCE, case 375. Returns error 70 when SHARE is absent. |
| 376 | `UNLOCK whole file` | DOS | Matched | PCE, case 376. Returns error 70 when SHARE is absent. |
| 377 | `UNLOCK record range` | DOS | Matched | PCE, case 377. Returns error 70 when SHARE is absent. |
| 378 | `CLEAR string space, memory limit and stack` | DOS | Matched | Q, case 378 |
| 379 | `DEF FN arguments and result type` | DOS | Matched | Q, case 379 |
| 380 | `INSTR with start offset` | DOS | Matched | L |
| 381 | `MID$ optional length` | DOS | Matched | Q, case 381 |
| 382 | `LIST line ranges` | DOS | Matched | Q, case 382 |
| 383 | `LIST current line` | DOS | Matched | Q, case 383 |
| 384 | `RENUM reference rewriting` | DOS | Matched | P |
| 385 | `Implicit and explicit line-number references` | DOS | Matched | Q, case 385 |
| 386 | `DATA quoted strings and empty fields` | DOS | Matched | Q, case 386 |
| 387 | `Integer division rounding` | DOS | Matched | Q, case 387 |
| 388 | `Single versus double precision promotion` | DOS | Matched | Q, case 388 |
| 389 | `Clear to end of line` | Screen editor | Matched | PCE, case 389. Ctrl-End truncates ABCDE at column four. |
| 390 | `Clear screen and home cursor` | Screen editor | Matched | PCE, case 390. Ctrl-Home clears the screen and homes the cursor before typing Q. |
| 391 | `Insert logical line break` | Screen editor | Matched | Q, case 391 |
| 392 | `Pause and resume` | Screen editor | Matched | PCE, case 392. A running counter advances, stops after Ctrl-Num Lock and resumes after Space. Ctrl-S does not pause either interpreter; it remains in the keyboard buffer and appears at the next Ok prompt. Final screen and cursor match. |
| 393 | `Printer echo and print screen` | Screen editor | Matched | PCE, case 393. Both echo ABC to LPT1, disable echo for DEF, and print the screen on Shift-PrtSc. The gate compares printer lines, visible text and final cursor after the following G is delivered. |
| 394 | `Bell` | Screen editor | Matched | Q, case 394. Screen and cursor match; the bell was confirmed by listening to both interpreters. |
| 395 | `COM port, baud, parity, data and stop bits` | RS-232 | Matched | PCE, case 395. COM2 at 2400 E72. Both set divisor 48 and line control 1Eh, drop modem control on CLOSE and reject baud rate 1234 with error 64. |
| 396 | `COM RS, CS, DS and CD options` | RS-232 | Matched | PCE, case 396. RS suppresses RTS. CS0, DS0 and CD0 allow loopback with all three signals low. With CS100, a write with CTS held low reports error 24. |
| 397 | `COM LF and PE options` | RS-232 | Matched | PCE, case 397. LF,PE opens successfully. UART loopback returns Q, CR and LF from PRINT. A physical parity error has yet to be injected. |
| 398 | `Serial receive overflow and timeout` | RS-232 | Matched | PCE, case 398. With UART loopback, 300 bytes written without reading fill the 256-byte receive buffer; the next read raises error 69. Case 396 verifies a transmit timeout with CTS held low. |
| 399 | `CALLS` | Reference dictionary | Matched | Q, case 399 |
| 400 | `LCOPY` | Reference dictionary | Matched | PCE, case 400, optional byte accepted and negative argument gives error 5 |
| 401 | `MOTOR` | Reference dictionary | Matched | PCE, case 401, toggle and explicit byte accepted and 256 gives error 5. Physical motor untested |
| 402 | `GO TO spelling` | Reference dictionary | Matched | Q, case 402 |
| 403 | `EXTERR after RUN and CLEAR` | DOS | Matched | PCE, case 403. After a trapped file-not-found error, RESUME and a non-DOS ERROR leave EXTERR(0) at 0. RUN and then CLEAR issued from the handler keep 2. |
| 404 | `SHELL command length` | DOS | Intentional | 4.01N accepts at most 123 command bytes so that /C and the terminating carriage return fit the PSP. With 124–127 bytes, 3.23 passes a command tail without room for the terminator or the entire command. See the SHELL notes above. |
| 405 | `ENVIRON value containing NUL` | DOS | Intentional | 4.01N returns error 5 before changing the environment. 3.23 accepts the value and exposes the suffix as a separate entry. See the case 40 notes above. |

## Tokenizer cross-check

The original comparison covered 187 spellings from the 3.23 dictionaries, the inventory, and the Q/QF tables in [ibmres.asm](ibmres.asm). Six spellings differed. The bidirectional file regression now checks their token bytes and exchanges saved programs containing them, including quoted names in REM text. Each consumer reproduces the original ASCII lines.

| Spelling | Token bytes in both versions |
|---|---|
| `ERDEV` | `fe 95` |
| `ERDEV$` | `fe 95 24` |
| `EXTERR` | `fd 8b` |
| `LOCK` | `fe a7` |
| `SHELL` | `fe 9a` |
| `UNLOCK` | `fe a8` |

See the statement rows above for execution coverage.
