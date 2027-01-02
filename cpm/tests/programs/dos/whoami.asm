; Print the user number and the one in a directory entry, then change it. The
; change must end with the program.
%include "../cmd.inc"
start:  say 'user '
        bdos 32,0FFh
        call hex
        bdos 26,buffer
        bdos 17,fcb
        mov al,[buffer]
        call hex
        bdos 32,9
        jmp exit
fcb:    db 0,'WHOAMI  CMD'
        times 24 db 0
buffer: times 128 db 0
program_bytes
