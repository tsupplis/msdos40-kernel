; Scratch QEMU guest only. Hold all XMS until reboot and record mouse calls.
bits 16
org 100h
        jmp start
calls   db 0
mouse:
        cmp ax,24h
        jne .unexpected
        inc byte [cs:calls]
        mov bx,0800h
        mov cx,040ch
        iret
.unexpected:
        mov byte [cs:calls],80h
        iret

xms     dd 0
start:
        cmp byte [80h],0
        jne verify
        mov ax,4300h
        int 2fh
        cmp al,80h
        jne fail
        mov ax,4310h
        int 2fh
        mov [xms],bx
        mov [xms+2],es
        mov ah,08h
        call far [xms]
        or ax,ax
        jz fail
        cmp ax,dx               ; one contiguous free block
        jne fail
        mov ah,09h
        call far [xms]
        cmp ax,1
        jne fail
        mov ah,08h
        call far [xms]
        cmp bl,0a0h
        jne fail
        or ax,dx
        jnz fail

        mov dx,mouse
        mov ax,2533h
        int 21h
        ; Advertise a game port with no responding axes.
        mov ax,40h
        mov es,ax
        or word [es:10h],1000h
        mov dx,(start-$$+100h+15)/16
        mov ax,3100h
        int 21h

verify:
        mov ax,3533h
        int 21h
        cmp bx,mouse
        jne fail
        cmp byte [es:calls],1
        jne fail
        mov al,10h
        jmp exit
fail:   mov al,11h
exit:   out 0f4h,al             ; QEMU isa-debug-exit
        hlt
