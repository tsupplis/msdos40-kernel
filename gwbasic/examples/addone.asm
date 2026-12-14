; CALL P%(X%) passes the offset of X% in DS.
code segment
    assume cs:code
    org 100h
start:
    push bp
    mov bp,sp
    push bx
    mov bx,[bp+6]
    inc word ptr [bx]
    pop bx
    pop bp
    retf 2
code ends
end start
