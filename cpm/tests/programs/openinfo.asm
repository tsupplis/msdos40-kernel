; What a program sees in its FCB after an open: drive, R/O attribute, records.
%include "cmd.inc"
start:  bdos 19,fcb
        bdos 22,fcb
        bdos 26,buffer
        bdos 21,fcb
        bdos 21,fcb
        bdos 16,fcb
        or byte [fcb+9],80h
        bdos 30,fcb
        and byte [fcb+9],7Fh
        call open
        say 'drive '
        mov al,[fcb]
        call hex
        say 'type '
        mov al,[fcb+9]
        call hex
        say 'records '
        mov al,[fcb+15]
        call hex
        newline
        say 'type after read, close '
        bdos 20,fcb
        mov al,[fcb+9]
        call hex
        bdos 16,fcb
        mov al,[fcb+9]
        call hex
        newline
        and byte [fcb+9],7Fh
        bdos 30,fcb
        say 'record above 65535 '
        call open
        mov byte [fcb+35],1
        bdos 33,fcb
        call hex
        bdos 34,fcb
        call hex
        mov byte [fcb+35],0
        bdos 16,fcb
        bdos 19,fcb
        newline
        say 'new extent '
        mov byte [fcb+12],2
        bdos 22,fcb
        call code
        bdos 16,fcb
        mov byte [fcb+12],0
        bdos 19,fcb
        newline
        say 'load after close '
        bdos 15,self
        bdos 16,self
        bdos 59,self
        cmp ax,-1
        mov al,0
        je loaded
        inc ax
loaded: call hex
        jmp exit
open:   mov byte [fcb+12],0
        mov byte [fcb+32],0
        bdos 15,fcb
        ret
fcb:    db 0,'OPENINFOTMP'
        times 24 db 0
self:   db 0,'ARGS    CMD'
        times 24 db 0
buffer: times 128 db 'x'
program_bytes
