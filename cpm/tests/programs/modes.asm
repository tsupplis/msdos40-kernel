; Video memory after an erase in a graphics mode and after a mode change, with a
; blue background.
%include "cmd.inc"
start:  say 27,'c1',27,'a6',27,'E'
        call cell
        push ax
        say 27,'a3'
        call cell
        mov bx,ax
        pop ax
        push bx
        push ax
        say 27,'c0',27,'E','modes: '
        pop ax
        call hex
        pop ax
        mov al,ah
        call hex
        bdos 1
        jmp exit
cell:   mov ax,0B800h
        mov es,ax
        mov ax,[es:160*20]
        ret
program_bytes
