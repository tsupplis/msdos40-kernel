# Before SETVER: the DOS 4.0 version table

Ask MS-DOS 4.0 for its version five times under the name `WIN200.BIN` and the
answers are 3.40, 3.40, 3.40, 3.40 and 4.00. DOS 4.0 predates the DOS 5
`SETVER` command, but its kernel already knew which programs expected an older
version. The rule for Windows even specified how many times to give that answer.

## How DOS chooses the answer

`Version_Fake_Table` contains nine records. Each starts with a one-byte
filename length, followed by the filename, major version, minor version and
query count. A zero length ends the list. All nine names request version
3.40. The entry for `WIN200.BIN` has a count of four. The other eight,
including `IBMCACHE.COM`, use `FFh`. [Table definition](dos/msinit.asm#L608-L624)

On EXEC, `Scan_Special_Entries` compares the filename and its length with
each record. A match sets two kernel variables, `Special_Version` and
`Fake_Count`. The DOS version service (INT 21h, AH=30h) normally returns
the kernel version. With a finite count it returns the override and consumes
one query. Once the count reaches zero, the next query reports the native
version. With `FFh` each query gets the override until another EXEC or process
termination resets it. [Filename lookup and reset](dos/exec.asm#L898-L946) ·
[Version query](dos/getset.asm#L145-L162)

## Where the table lives

At boot, DOS measures the table in the discardable `LAST` segment, reserves
space after the drive parameter blocks and saves the destination offset in
`Special_Entries`. It copies the records through the terminating zero byte.
EXEC uses that resident copy for the rest of the session.
[Sizing and reservation](dos/msinit.asm#L344-L360) · [Boot copy](dos/msinit.asm#L103-L106)

In this rebuild, the lookup and version-query code can run in the high memory
area (HMA), an upper memory block or conventional memory. The table and its
active state stay in resident DOS data. The memory audit found that
`FAKE_COUNT` reserved 255 bytes for a single byte counter. Reducing the
reservation to one byte recovered 254 bytes of conventional memory.
[Kernel placement notes](HMA.md#data-moving-to-umb)

The regression harness gives the same test binary two filenames. Under
`WIN200.BIN` it checks that the fifth query gets 4.00. Under `IBMCACHE.COM`
it checks that the fifth still gets 3.40. The parent checks its own native
version after the child exits. [Test setup](../test/check_hma) ·
[Version checks](../test/hmasvc.asm)
