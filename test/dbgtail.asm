; Launch DEBUG with a counted PSP tail and a single DBCS lead-byte range.
bits 16
cpu 8086
org 100h
    mov sp,stacktop
    mov bx,(stacktop-$$+100h+15)/16
    mov ah,4ah
    int 21h
    jc failed
    mov ax,3521h
    int 21h
    mov [previous],bx
    mov [previous+2],es
    mov dx,dbcs
    mov ax,2521h
    int 21h
    push cs
    pop es
    mov [params+4],cs
    mov [params+8],cs
    mov [params+12],cs
    mov bx,params
    mov dx,debug
    mov ax,4b00h
    int 21h
    mov bx,cs
    mov ss,bx
    mov sp,stacktop
    pushf
    lds dx,[cs:previous]
    mov ax,2521h
    int 21h
    popf
    jc failed
    mov ah,4dh
    int 21h
    mov ah,4ch
    int 21h
failed:
    mov ax,4c01h
    int 21h
dbcs:
    cmp ax,6300h
    jne chain
    push cs
    pop ds
    mov si,ranges
    xor ax,ax
    retf 2
chain:
    jmp far [cs:previous]
previous dd 0
ranges db 81h,81h,0,0
params dw 0,tail,0,5ch,0,6ch,0
debug db 'A:\DEBUG.COM',0
tail db boundary-tail-1,' B:\TAIL.COM "',81h,40h,'" ',81h,40h,'x',81h
boundary db 'Zpadding',13
    times 128-($-tail) db 0
    times 256 db 0
stacktop:
