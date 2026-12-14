; CALL P%(A%(0),N%,S%) passes three offsets, last argument nearest.
; The caller supplies N% consecutive words. The sum wraps at 16 bits.
code segment
    assume cs:code
    org 100h
start:
    push bp
    mov bp,sp
    push ax
    push bx
    push cx
    push si
    mov si,[bp+10]
    mov bx,[bp+8]
    mov cx,[bx]
    xor ax,ax
    or cx,cx
    jle store
again:
    add ax,[si]
    add si,2
    loop again
store:
    mov bx,[bp+6]
    mov [bx],ax
    pop si
    pop cx
    pop bx
    pop ax
    pop bp
    retf 6
code ends
end start
