; One shot on COPY's next in-place destination. R splits the first backup
; read and fails the first data write. C delivers Ctrl+C after that write.
; F rejects commits on the destination until it closes.
bits 16
cpu 8086
org 100h
    jmp install
previous dd 0
handle dw -1
mode db 0

hook:
    cmp ax,6c00h
    jne check_io
    cmp dx,101h                 ; open the existing destination
    jne chain
    cmp bx,2                    ; read/write
    jne chain
    cmp byte [cs:mode],0
    je chain
    pushf
    call far [cs:previous]
    jc done
    mov [cs:handle],ax
    clc
done:
    retf 2
chain:
    jmp far [cs:previous]

check_io:
    cmp bx,[cs:handle]
    jne chain
    cmp byte [cs:mode],'F'
    jne check_read
    cmp ah,68h
    je write_fault
    cmp ah,3eh
    jne chain
    mov byte [cs:mode],0
    mov word [cs:handle],-1
    jmp chain
check_read:
    cmp ah,3fh
    jne check_write
    cmp cx,256
    jne chain
    cmp byte [cs:mode],'R'
    jne chain
    mov byte [cs:mode],'W'
    push cx
    mov cx,16
    pushf
    call far [cs:previous]
    pop cx
    retf 2
check_write:
    cmp ah,40h
    jne chain
    jcxz chain
    cmp byte [cs:mode],'C'
    je interrupt_write
    cmp byte [cs:mode],'W'
    jne chain
    mov byte [cs:mode],0
    mov word [cs:handle],-1
write_fault:
    mov ax,29                   ; DOS write fault
    stc
    retf 2
interrupt_write:
    mov byte [cs:mode],0
    mov word [cs:handle],-1
    pushf
    call far [cs:previous]
    jc done
    int 23h
    clc
    retf 2
install:
    mov al,[82h]                ; batch supplies a single uppercase letter
    mov [mode],al
    mov ax,3521h
    int 21h
    mov [previous],bx
    mov [previous+2],es
    mov dx,hook
    mov ax,2521h
    int 21h
    mov dx,(resident_end-$$+100h+15)/16
    mov ax,3100h
    int 21h
resident_end:
