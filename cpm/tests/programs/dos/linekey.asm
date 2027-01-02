; Function 10 after the first code of an arrow key drops the second code. DOS
; cannot put it into the line.
%include "../cmd.inc"
start:  say 'key:'
        bdos 1
        call hex
        say 'line:'
        bdos 10,buffer
        newline
        mov al,[buffer+2]
        call hex
        say 'next:'
        bdos 1
        jmp exit
buffer: db 20,0
        times 21 db 0
program_bytes
