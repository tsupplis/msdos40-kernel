; Delete one file while the DMA buffer holds the directory entry of another.
%include "cmd.inc"
start:  bdos 26,buffer
        mov bx,keep
        call make
        mov bx,junk
        call make
        bdos 17,keep
        call code
        say 'delete '
        bdos 19,junk
        call code
        call show
        push cs
        pop es
        mov di,buffer
        mov cx,128
        xor al,al
        rep stosb
        say 'with an empty buffer '
        bdos 19,keep
        call code
        call show
        jmp exit
make:   push bx
        bdos 19,bx
        pop dx
        push dx
        bdos 22
        pop dx
        bdos 16
        ret
show:   say 'keep '
        bdos 17,keep
        call code
        say 'junk '
        bdos 17,junk
        call code
        newline
        ret
keep:   db 0,'KEEP    TMP'
        times 24 db 0
junk:   db 0,'JUNK    TMP'
        times 24 db 0
buffer: times 128 db 0
program_bytes
