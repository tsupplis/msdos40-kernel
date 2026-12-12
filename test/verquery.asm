bits 16
org 100h
        mov ah,30h
        int 21h
        mov bx,ax
        mov di,digits
        mov cx,4
next_digit:
        rol bx,1
        rol bx,1
        rol bx,1
        rol bx,1
        mov al,bl
        and al,15
        add al,'0'
        cmp al,'9'
        jbe store
        add al,7
store:  stosb
        loop next_digit
        mov dx,message
        mov ah,9
        int 21h
        mov ax,4c00h
        int 21h
message db 'AX='
digits  db '0000',13,10,'$'
