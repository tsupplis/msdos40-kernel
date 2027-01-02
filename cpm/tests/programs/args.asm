; Version, command tail, default FCBs and base page.
%include "cmd.inc"
start:  mov [entry_es],es                ; the BDOS may change ES
        say 'version '
        bdos 12
        call hex
        mov al,bh
        call hex
        newline
        say 'tail '
        mov al,[80h]
        call hex
        mov bl,[80h]
        xor bh,bh
        mov byte [bx+81h],'$'
        mov dl,'['
        bdos 2
        bdos 9,81h
        say ']',13,10,'fcb1 '
        mov si,5Ch
        call fcb
        say 'fcb2 '
        mov si,6Ch
        call fcb
        say 'model '
        mov al,[5]
        call hex
        mov ax,cs                       ; code base = CS = DS = ES
        cmp ax,[3]
        jne bad
        mov bx,ds
        cmp ax,bx
        jne bad
        mov bx,[entry_es]
        cmp ax,bx
        jne bad
        mov ax,[0]                      ; length of both groups
        cmp ax,[6]
        jne bad
        say 'good'
        jmp exit
bad:    say 'bad'
        jmp exit
fcb:    lodsb
        call hex
        mov cx,11
next:   push cx
        lodsb
        call character
        pop cx
        loop next
        say '.',13,10
        ret
entry_es: dw 0
program_bytes
