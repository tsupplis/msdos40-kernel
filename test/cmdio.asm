; One-shot append I/O faults for the reserved filenames in check_command.
bits 16
cpu 8086
org 100h
    jmp install
previous dd 0
handle dw -1
mode db 0

hook:
    cmp ax,6c00h
    jne check_handle
    cmp dx,11h                  ; open existing or create missing
    jne chain
    cmp word [si],'IO'
    jne chain
    cmp byte [si+3],'.'
    jne chain
    cmp byte [si+2],'0'
    je open_fault
    pushf
    call far [cs:previous]
    jc done
    mov [cs:handle],ax
    push ax
    mov al,[si+2]
    mov [cs:mode],al
    pop ax
    clc
done:
    retf 2
check_handle:
    cmp bx,[cs:handle]
    jne chain
    cmp ah,3eh
    jne check_io
    mov word [cs:handle],-1
chain:
    jmp far [cs:previous]
check_io:
    cmp ax,4202h
    jne check_back
    cmp byte [cs:mode],'1'
    je seek_fault
check_back:
    cmp ax,4201h
    jne check_read
    cmp byte [cs:mode],'2'
    je seek_fault
    cmp byte [cs:mode],'4'      ; second backwards seek replaces Ctrl-Z
    jne chain
    mov byte [cs:mode],'2'
    jmp chain
check_read:
    cmp ah,3fh
    jne chain
    cmp byte [cs:mode],'3'
    jne chain
    mov ax,30
    jmp short fail
open_fault:
    mov ax,32
    jmp short fail
seek_fault:
    mov ax,25
fail:
    stc
    retf 2
install:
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
