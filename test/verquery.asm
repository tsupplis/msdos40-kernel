bits 16
org 100h
        cmp byte [80h],0
        je version
        mov ax,58feh            ; kernel residency: zero for low DOS, one for HMA
        int 21h
        jc failed
        jmp short print_ax
version:
        mov ah,30h
        int 21h
print_ax:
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
failed: mov ax,4c01h
        int 21h
message db 'AX='
digits  db '0000',13,10,'$'
