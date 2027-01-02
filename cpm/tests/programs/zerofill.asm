; Function 40. Records 33 to 39 are in a new block at any block size in use.
%include "cmd.inc"
start:  bdos 26,dma
        bdos 19,fcb1
        bdos 22,fcb1
        call code
        mov al,'1'
        call fill
        bdos 21,fcb1
        call hex
        mov word [fcb1+33],40
        bdos 40,fcb1
        call hex
        say 'position '
        mov al,[fcb1+33]
        call hex
        bdos 16,fcb1
        call code
        say 'skipped '
        mov word [fcb1+33],36
        call read
        say 'written '
        mov word [fcb1+33],40
        call read
        say 'inside the file '
        mov al,'2'
        call fill
        mov word [fcb1+33],0
        bdos 40,fcb1
        call hex
        call read
        mov word [fcb1+33],40
        call read
        bdos 35,fcb1
        say 'size '
        mov al,[fcb1+33]
        call hex
        bdos 16,fcb1
        bdos 19,fcb1
        jmp exit

; Print the result, the first and the last byte of a random read.
read:   mov al,'x'
        call fill
        bdos 33,fcb1
        call hex
        mov al,[dma]
        call hex
        mov al,[dma+127]
        jmp hex

fill:   mov di,dma
        mov cx,128
        push ds
        pop es
        cld
        rep stosb
        ret

fcb1:   db 0,'ZERO    $$$'
        times 25 db 0
dma:    times 128 db 0
program_bytes
