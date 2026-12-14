# Writing native 8086 extensions for Extended GW-BASIC

Use `LOADASM` to load a small machine-code routine and `CALL` to run it. BASIC passes variables by reference. Your routine can read an input, change it in place, or write a separate result that BASIC can use immediately.

This guide targets the [Extended GW-BASIC 4.01N interpreter](README.md). `LOADASM` is an extension. **Only run code you trust.** The routine shares BASIC's memory and stack. A bad address or an incorrect return can crash the interpreter.

## 1. Build and run the examples

From the repository root, build the interpreter and the two examples with the project's existing tools.

```sh
make -C gwbasic all examples
cd gwbasic/examples
emu2 ../gwbasic.exe addone.bas
emu2 ../gwbasic.exe sumarr.bas
```

Both print **42** and return to the shell. To run under DOS, put `GWBASIC.EXE` on your path and copy the matching `.BAS` and `.BIN` files to your current directory.

```dos
GWBASIC ADDONE.BAS
GWBASIC SUMARR.BAS
```

### Build a routine by hand

With MASM, LINK and EXE2BIN on the DOS path, run these commands in the directory containing [ADDONE.ASM](examples/addone.asm).

```dos
MASM ADDONE.ASM,ADDONE.OBJ;
LINK ADDONE;
EXE2BIN ADDONE.EXE ADDONE.BIN
```

The semicolons accept the remaining defaults. LINK's warning about a missing stack segment is expected. BASIC supplies the stack. The intermediate `.EXE` is only input to EXE2BIN. Load the resulting **flat `.BIN`** with its first instruction at file offset zero.

The examples use `ORG 100h` and `END start` for the SDK's conversion step. BASIC chooses the actual load address at runtime. Keep the code position-independent. Relative branches work wherever the buffer lands. An absolute `OFFSET` of a local label assumes an address that BASIC cannot guarantee.

## 2. Change an integer in place

[ADDONE.BAS](examples/addone.bas) allocates the code buffer, initializes the input, loads the routine and calls it.

```basic
10 DIM M%(15):X%=41
20 LOADASM "ADDONE.BIN",P%,M%
30 CALL P%(X%)
40 PRINT X%:SYSTEM
```

With the default array base of zero, `M%(15)` reserves 16 integers, or 32 bytes. The loader writes the entry offset into `P%`. Line 30 passes the address of `X%`. Line 40 reads the same variable after the routine has changed it.

[ADDONE.ASM](examples/addone.asm) contains the entire routine.

```asm
code segment
    assume cs:code
    org 100h
start:
    push bp
    mov bp,sp
    push bx
    mov bx,[bp+6]        ; offset of X%
    inc word ptr [bx]    ; update X% through DS
    pop bx
    pop bp
    retf 2
code ends
end start
```

Try changing `INC` to `DEC`, rebuilding the binary and running the BASIC program again. The result should be **40**.

## 3. Pass an array and return a separate result

[SUMARR.BAS](examples/sumarr.bas) passes the first element, the number of elements and a variable for the answer.

```basic
10 DIM M%(31),A%(3):N%=4:S%=0
20 A%(0)=10:A%(1)=20:A%(2)=-3:A%(3)=15
30 LOADASM "SUMARR.BIN",P%,M%
40 CALL P%(A%(0),N%,S%)
50 PRINT S%:SYSTEM
```

### Reading the stack

For `CALL`, BASIC pushes one 16-bit offset per argument, left to right. The last argument is closest to the far return address. After `PUSH BP` and `MOV BP,SP`, the stack looks like this.

| Stack location | Contents for the call on line 40 |
|---|---|
| `[BP+10]` | Offset of `A%(0)` |
| `[BP+8]` | Offset of `N%` |
| `[BP+6]` | Offset of `S%` |
| `[BP+4]` | Return CS |
| `[BP+2]` | Return IP |
| `[BP]` | Saved BP |

BP addresses the stack through SS. Copy each offset into BX or SI to reach BASIC's data through DS. The key instructions from [SUMARR.ASM](examples/sumarr.asm) are shown below. The linked source includes the register saves and return.

```asm
    mov si,[bp+10]       ; SI points at the first integer
    mov bx,[bp+8]
    mov cx,[bx]          ; CX = count
    xor ax,ax
    or cx,cx
    jle store
again:
    add ax,[si]
    add si,2             ; next integer
    loop again
store:
    mov bx,[bp+6]
    mov [bx],ax          ; S% = sum
```

The routine returns zero for a nonpositive count. The sum wraps at 16 bits. The first element's address carries no length information, so BASIC must supply a valid count. For a one-dimensional array, these lines also work with `OPTION BASE 1` when the array has been initialized using that base.

```basic
25 N%=UBOUND(A%)-LBOUND(A%)+1
40 CALL P%(A%(LBOUND(A%)),N%,S%)
```

### Returning to BASIC

Save registers you use and restore them in reverse order. Preserve DS, ES, SS and the caller's stack. Leave the direction flag clear. Use a far return and remove exactly two bytes per argument for `CALL`.

| BASIC statement | Return after restoring registers |
|---|---|
| `CALL P%` | `RETF` |
| `CALL P%(X%)` | `RETF 2` |
| `CALL P%(T$,R%)` | `RETF 4` |
| `CALL P%(A%(0),N%,S%)` | `RETF 6` |

Write results through argument pointers before returning. BASIC does not assign AX to a variable automatically.

## 4. Read a string

`CALL P%(T$,R%)` passes the address of a three-byte string descriptor. Byte 0 is the length, from 0 to 255. Bytes 1 and 2 hold the little-endian offset of the characters in DS. A zero byte can occur anywhere in the data. Use the length to stop reading and skip the pointer entirely when the length is zero.

Save this example as `COUNTZ.ASM`. It counts zero bytes in a string and writes the answer to `R%`.

```asm
code segment
    assume cs:code
    org 100h
start:
    push bp
    mov bp,sp
    push ax
    push bx
    push cx
    push si
    mov bx,[bp+8]        ; descriptor of T$
    xor ax,ax
    xor cx,cx
    mov cl,[bx]
    jcxz done
    mov si,[bx+1]
scan:
    cmp byte ptr [si],0
    jne advance
    inc ax
advance:
    inc si
    loop scan
done:
    mov bx,[bp+6]        ; address of R%
    mov [bx],ax
    pop si
    pop cx
    pop bx
    pop ax
    pop bp
    retf 4
code ends
end start
```

Build it with the three DOS commands above, replacing `ADDONE` with `COUNTZ`. Save the following as `COUNTZ.BAS` and run `GWBASIC COUNTZ.BAS`. Expect **1** followed by **0**.

```basic
10 DIM M%(31):T$="A"+CHR$(0)+"B":R%=0
20 LOADASM "COUNTZ.BIN",P%,M%
30 CALL P%(T$,R%):PRINT R%
40 T$="":CALL P%(T$,R%):PRINT R%
50 SYSTEM
```

Treat input strings as read-only. Their storage can refer to program literals, and BASIC can move string data during garbage collection. Never retain a character pointer between calls. For writable output, a simple option is an integer array plus a returned count. BASIC can then construct the string with `CHR$`.

## Loader reference

```basic
LOADASM filename$,entry%,buffer%
```

| Operand | Contract |
|---|---|
| `filename$` | String expression naming a readable raw binary. The loader reads the whole file. |
| `entry%` | Integer scalar receiving the offset of the first byte. Treat the 16 bits as an address even when BASIC prints a negative number. |
| `buffer%` | Existing integer array, named without parentheses or a subscript. Its data belongs to the routine until you finish calling it. |

For a one-dimensional integer array, capacity in bytes is `2!*(UBOUND(M%)-LBOUND(M%)+1)`. The loader sets the segment used by `CALL` to BASIC's data segment. If you change it with `DEF SEG=...`, use bare `DEF SEG` to restore the default before calling the routine.

**Allocate variables before loading.** Creating a scalar later can move the array that contains the code. This includes a variable first mentioned in a `CALL` argument. Erasing another array can also move the buffer. Reload the image if the buffer moves. After `CLEAR` or a restart, dimension the buffer and load the image again. Never call an old entry after a failed load.

## Troubleshooting

| Symptom | What to check |
|---|---|
| Error 5, Illegal function call | Check that the array exists and the file is nonempty and fits. Initialize output scalars before passing array elements. |
| Error 13, Type mismatch | Use an integer scalar and an integer array for the loader. Check the `%` suffixes. |
| Error 53, File not found | Check the current DOS directory and filename. The loader reports this error when DOS cannot open the file. |
| Error 57, Device I/O error | Check for a failed seek, short read or close failure. Reload before trying another call. |
| Unexpected result | Check argument order and types. Integers are signed 16-bit words. Single and double values use Microsoft Binary Format. |
| Hang or crash on return | Check the code address, saved registers, argument count and `RETF` operand. Start again with ADDONE in a fresh interpreter. |

For the implementation, see [CALL and LOADASM](call86.asm), [disk image loading](giodsk.asm) and [array lookup](biptrg.asm).
