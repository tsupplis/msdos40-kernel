; Output functions and status without input. Ends by a far return.
%include "cmd.inc"
start:  say 'print',13,10
        bdos 2,'c'
        bdos 6,'d'
        mov word [packet+1],'b'
        bdos 50,packet
        newline
        say 'ab',9,'tab8',9,'tab16',13,10
        say 'status '
        bdos 11
        call hex
        bdos 6,0FEh
        call hex
        bdos 6,0FFh
        call hex
        newline
        say 'user '
        bdos 32,0FFh
        call hex
        bdos 32,3
        bdos 32,0FFh
        call hex
        bdos 32,0
        newline
        say 'iobyte '
        bdos 7
        call hex
        newline
        say 'unknown '
        bdos 200
        call hex
        mov al,ah
        call hex
        newline
        say 'dma '
        bdos 52
        mov ax,es
        mov cx,ds
        sub ax,cx
        call hex
        mov al,bl
        call hex
        newline
        say 'drives '                   ; current and default, as function 25
        bdos 25
        push ax
        bdos 49
        pop ax
        mov ah,[es:bx+17h]
        sub ah,al
        sub al,[es:bx+4]
        call hex
        mov al,ah
        call hex
        newline
        say 'registers '
        mov si,1111h
        mov di,2222h
        mov bp,3333h
        bdos 25
        cmp si,1111h
        jne changed
        cmp di,2222h
        jne changed
        cmp bp,3333h
        jne changed
        say 'kept'
        retf
changed: say 'changed'
        retf
packet: db 4
        dw 0,0
program_bytes
