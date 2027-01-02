; DOS program: print what a CP/M-86 run must leave unchanged. Vector E0h, a sum
; of all vectors, the BREAK flag, the current drive and the largest free block.
cpu 8086
        org 100h
        mov sp,stack_top
        mov bx,(stack_top-$$+100h+15)/16
        mov ah,4Ah
        int 21h
        mov al,0E0h
        call vector
        xor ax,ax
        mov ds,ax
        mov si,ax
        mov bx,ax
        mov cx,512
sum:    lodsw
        rol bx,1
        add bx,ax
        loop sum
        push cs
        pop ds
        mov ax,bx
        call word_out
        mov ax,3300h
        int 21h
        xor dh,dh
        mov ax,dx
        call word_out
        mov ah,19h
        int 21h
        xor ah,ah
        call word_out
        mov bx,0FFFFh
        mov ah,48h
        int 21h
        mov ax,bx
        call word_out
        mov ax,4C00h
        int 21h
vector: mov ah,35h
        int 21h
        push bx
        mov ax,es
        call word_out
        pop ax
word_out:
        mov cx,4
next:   push cx
        mov cl,4
        rol ax,cl
        push ax
        and al,15
        add al,'0'
        cmp al,'9'
        jbe print
        add al,7
print:  mov dl,al
        mov ah,2
        int 21h
        pop ax
        pop cx
        loop next
        mov dl,' '
        mov ah,2
        int 21h
        ret
        align 2
        times 128 db 0
stack_top:
