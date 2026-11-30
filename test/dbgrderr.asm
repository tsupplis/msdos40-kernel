; Inject DOS results for the five file sizes reserved by test/check_debug.
bits 16
cpu 8086
org 100h
    jmp install
previous dd 0
handle dw -1
mode db 0
short_read db 0

hook:
    cmp ax,4202h
    je measure
    cmp bx,[cs:handle]
    jne chain
    cmp ah,3eh
    je closing
    cmp ax,4200h
    je rewind
    cmp ah,3fh
    jne chain
    ; Let a full chunk through, then return a short positive read.
    cmp cx,0fff0h
    je chain
    cmp byte [cs:short_read],0
    jne next_read
    cmp cx,32
    jbe chain
    inc byte [cs:short_read]
    push cx
    mov cx,32
    pushf
    call far [cs:previous]
    pop cx
    retf 2
next_read:
    cmp byte [cs:mode],2
    je read_error
    cmp byte [cs:mode],3
    jne chain
    xor ax,ax                   ; Premature EOF
    retf 2
read_error:
    mov ax,30                   ; Read fault
    stc
    retf 2
rewind:
    cmp byte [cs:mode],1
    jne chain
seek_error:
    mov ax,25                   ; Seek error
    stc
    retf 2
closing:
    mov word [cs:handle],-1
chain:
    jmp far [cs:previous]
measure:
    pushf
    call far [cs:previous]
    jc returned
    cmp dx,1
    ja normal
    cmp ax,2010h
    jb normal
    cmp ax,2014h
    ja normal
    mov [cs:handle],bx
    mov [cs:mode],al
    sub byte [cs:mode],10h
    mov byte [cs:short_read],0
    je seek_error               ; Failure of the size query itself
normal:
    clc
returned:
    retf 2

install:
    mov ax,3521h
    int 21h
    mov [previous],bx
    mov [previous+2],es
    mov dx,hook
    mov ax,2521h
    int 21h
    mov dx,(install-$$+100h+15)/16
    mov ax,3100h
    int 21h
