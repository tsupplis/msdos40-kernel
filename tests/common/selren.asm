; Fail SELECT's rename to C:CONFIG.400 on a disposable installation disk.
; R fails publication once. B also fails the following restoration.
bits 16
cpu 8086
org 100h
        jmp install
old     dd 0
left    db 1
target  db 'C:CONFIG.400',0
target_len equ $-target

hook:
        pushf
        cmp ah,56h
        jne chain
        cmp byte [cs:left],0
        je chain
        push si
        push di
        push cx
        push ds
        push cs
        pop ds
        mov si,target
        mov cx,target_len
        cld
        repe cmpsb               ; ES:DI is the new DOS name
        pop ds
        pop cx
        pop di
        pop si
        jne chain
        push dx
        mov dx,03f8h             ; record each injected fault on COM1
        mov al,'F'
        out dx,al
        pop dx
        dec byte [cs:left]
        popf
        mov ax,5
        stc
        retf 2
chain:
        popf
        jmp far [cs:old]

install:
        cmp byte [82h],'B'
        jne set_hook
        inc byte [left]
set_hook:
        mov ax,3521h
        int 21h
        mov [old],bx
        mov [old+2],es
        mov dx,hook
        mov ax,2521h
        int 21h
        mov dx,(install-$$+100h+15)/16
        mov ax,3100h
        int 21h
