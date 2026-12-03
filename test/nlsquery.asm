; Read country/code-page word pairs from stdin. Write the DOS error word
; (zero on success) and the AH=65h country information for each query.
bits 16
cpu 8086
org 100h
next:
        mov ah,3fh
        xor bx,bx
        mov cx,4
        mov dx,pair
        int 21h
        jc failed
        or ax,ax
        jz done
        cmp ax,4
        jne failed
        mov ax,6501h
        mov dx,[pair]
        mov bx,[pair+2]
        mov cx,41
        mov di,info
        int 21h
        jc result
        xor ax,ax
result: mov [error],ax
        mov bx,1
        mov ah,40h
        mov dx,error
        mov cx,43
        int 21h
        jc failed
        cmp ax,cx
        je next
failed: mov ax,4c01h
        int 21h
done:   mov ax,4c00h
        int 21h
pair    times 2 dw 0
error   dw 0
info    times 41 db 0
