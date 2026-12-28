; /S selects Japan. /U checks its lead bytes and switches back to the US.
; Without a switch, return the Japanese CP932 collating table.
bits 16
cpu 8086
org 100h
        xor cx,cx
        mov cl,[80h]
        mov di,81h
        mov al,'/'
        jcxz collate
        cld
        repne scasb
        jne collate
        cmp byte [di],'U'
        je back_to_us
        mov ax,3851h
        mov dx,0ffffh
        int 21h
        jc failed
        jmp short done
back_to_us:
        mov ax,6300h
        int 21h
        jc failed
        cmp word [si],9f81h
        jne failed
        cmp word [si+2],0fce0h
        jne failed
        mov ax,3801h
        mov dx,0ffffh
        int 21h
        jc failed
        mov ax,6300h
        int 21h
        jc failed
        cmp word [si],0
        jne failed
        jmp short done
collate:
        mov ax,6506h
        mov bx,932
        mov dx,81
        mov cx,5
        mov di,info
        int 21h
        jc failed
        cmp byte [info],6
        jne failed
        lds si,[info+1]
        cmp word [si],256
        jne failed
        mov dx,si
        mov cx,258
        mov bx,1
        mov ah,40h
        int 21h
        jc failed
        cmp ax,cx
        jne failed
done:   mov ax,4c00h
        int 21h
failed: mov ax,4c01h
        int 21h
info    times 5 db 0
