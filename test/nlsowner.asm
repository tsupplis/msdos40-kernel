; Resolve the INT 2Fh handler to its owning DOS memory block after installation.
; The resident PSP must have released its environment and inherited handles.
bits 16
cpu 8086
org 100h
        mov ax,352fh
        int 21h
        mov dx,es
        mov ah,52h
        int 21h
        mov ax,[es:bx-2]
next:   mov es,ax
        inc ax
        cmp dx,ax
        jb failed
        add ax,[es:3]
        cmp dx,ax
        jb found
        cmp byte [es:0],'Z'
        jne next
failed: mov ax,4c01h
        int 21h
found:  mov es,[es:1]
        cmp word [es:0],20cdh
        jne failed
        cmp word [es:2ch],0
        jne failed
        mov di,18h
        mov cx,5
        mov al,0ffh
        cld
        repe scasb
        jne failed
        mov ax,4c00h
        int 21h
