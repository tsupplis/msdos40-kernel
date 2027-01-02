; BIOS sector functions through function 50 must fail without touching a disk.
%include "../cmd.inc"
%macro bios 1-2 0
        mov byte [packet],%1
        mov word [packet+1],%2
        bdos 50,packet
        call hex
%endmacro
start:  say 'select '
        bios 9
        mov al,bh
        call hex
        say 'home, track, sector '
        bios 8
        bios 10,1
        bios 11,1
        say 'read '
        bios 13
        say 'write '
        bios 14
        say 'unknown '
        bios 99
        jmp exit
packet: times 5 db 0
program_bytes
