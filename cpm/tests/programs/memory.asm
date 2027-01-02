; Memory allocation. Only status codes and relations are printed.
%include "cmd.inc"
start:  say 'largest '
        bdos 53,all
        call hex
        mov ax,[all+2]
        mov [before],ax
        say 'allocate '
        bdos 55,m1
        call hex
        bdos 55,m2
        call hex
        mov ax,[m2]                     ; they must not overlap
        sub ax,[m1]
        jnc above
        neg ax
above:  cmp ax,100h
        jae apart
        say 'OVERLAP '
apart:  say 'too much '
        bdos 55,huge
        call hex
        say 'nothing '
        bdos 55,zero
        call hex
        newline
        say 'free '
        bdos 57,m2
        call hex
        say 'again '
        bdos 57,m2
        call hex
        say 'end of block '
        mov ax,[m1]
        add ax,80h
        mov [part],ax
        bdos 57,part
        call hex
        say 'all '
        bdos 57,mine
        call hex
        mov word [all+2],0FFFFh
        bdos 53,all
        mov ax,[all+2]
        cmp ax,[before]
        je same
        say 'LOST'
same:   newline
        jmp exit
before: dw 0
all:    dw 0,0FFFFh
        db 0
m1:     dw 0,100h
        db 0
m2:     dw 0,200h
        db 0
huge:   dw 0,0FFF0h
        db 0
zero:   dw 0,0
        db 0
part:   dw 0,80h
        db 0
mine:   dw 0,0
        db 0FFh
program_bytes
