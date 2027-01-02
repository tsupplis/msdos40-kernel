; Leave interrupt vectors changed, as a debugger does when its program ends.
%include "../cmd.inc"
start:  xor ax,ax
        mov es,ax
        mov word [es:1*4],1234h
        mov word [es:3*4],1234h
        mov word [es:60h*4],1234h
        mov word [es:0E1h*4],1234h
        say 'hooked'
        jmp exit
program_bytes
