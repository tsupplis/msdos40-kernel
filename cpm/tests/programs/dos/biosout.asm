; BIOS console output of every kind of byte, with the key that follows unread.
%include "../cmd.inc"
%macro output 1
        mov byte [packet+1],%1
        bdos 50,packet
%endmacro
start:  output 'a'
        output 0FFh
        output 'b'
        jmp exit
packet: db 4,0,0,0,0
program_bytes
