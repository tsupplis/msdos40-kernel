; End through DOS instead of the BDOS.
%include "../cmd.inc"
start:  say 'leaving'
        mov ax,4C00h
        int 21h
program_bytes
