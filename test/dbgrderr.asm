; Inject DOS results for the reserved file sizes and names in test/check_debug.
bits 16
cpu 8086
org 100h
    jmp install
previous dd 0
handle dw -1
mode db 0
short_read db 0

hook:
    cmp ah,3dh
    je named_open
    cmp bx,[cs:fault_handle]
    jne sized_io
    cmp ah,3eh
    je named_close
    cmp ax,4200h
    jne named_write
    cmp byte [cs:fault_mode],'1'
    je seek_error
named_write:
    cmp ah,40h
    jne named_read
    jcxz sized_io
    cmp byte [cs:fault_mode],'2'
    je write_fault
named_read:
    cmp ah,3fh
    jne sized_io
    cmp byte [cs:fault_mode],'0'
    je read_error
sized_io:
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

; Match B:\FAIL0.HEX and the existing B:\FAIL[1-3].BIN destinations.
named_open:
    push si
    mov si,dx
    cmp word [si],'B:'
    jne other_name
    cmp word [si+2],'\F'
    jne other_name
    cmp word [si+4],'AI'
    jne other_name
    cmp byte [si+6],'L'
    jne other_name
    pushf
    call far [cs:previous]
    jc open_done
    mov [cs:fault_handle],ax
    push ax
    mov al,[si+7]
    mov [cs:fault_mode],al
    pop ax
    clc
open_done:
    pop si
    retf 2
other_name:
    pop si
    jmp chain
named_close:
    mov word [cs:fault_handle],-1
    cmp byte [cs:fault_mode],'3'
    jne chain
    pushf
    call far [cs:previous]       ; release the actual DOS handle first
write_fault:
    mov ax,29
    stc
    retf 2
fault_handle dw -1
fault_mode db 0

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
