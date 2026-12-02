; One-shot DOS failure on XCOPY's current output. Track only a file opened
; by Create New (the staged replacement); fault its timestamp, close or publish.
bits 16
cpu 8086
org 100h
        jmp install
old     dd 0
mode    db 0
handle  dw -1
renames db 0
hook:
        cmp byte [cs:mode],0
        je chain
        cmp ah,5bh
        jne check_timestamp
        pushf
        call far [cs:old]
        jc returned
        mov [cs:handle],ax
returned:
        retf 2
check_timestamp:
        cmp ax,5701h
        jne check_close
        cmp byte [cs:mode],'T'
        jne chain
        cmp bx,[cs:handle]
        je fault
check_close:
        cmp ah,3eh
        jne check_rename
        cmp byte [cs:mode],'C'
        jne chain
        cmp bx,[cs:handle]
        jne chain
        pushf
        call far [cs:old]       ; DOS may already have released a failed close
        jmp short fault
check_rename:
        cmp ah,56h
        jne chain
        cmp byte [cs:mode],'R'
        jne chain
        inc byte [cs:renames]
        cmp byte [cs:renames],2 ; the old destination is now under its backup name
        jne chain
fault:
        mov byte [cs:mode],0
        push ds
        push dx
        push cs
        pop ds
        mov dx,marker
        mov ah,09h
        int 21h
        pop dx
        pop ds
        mov ax,29
        stc
        retf 2
chain:  jmp far [cs:old]
marker  db 'Injected XCOPY failure',13,10,'$'
install:
        mov al,[82h]
        mov [mode],al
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
