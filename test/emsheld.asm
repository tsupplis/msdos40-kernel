; Read back XMSHOLD's allocation through XMS, independent of INT 67h.
bits 16
cpu 8086
org 100h
    int 60h                     ; XMSHOLD built with CHECK_DATA
    mov [entry],bx
    mov [entry+2],es
    mov [handle],dx
%ifdef FAIL_INSTALL
    cmp si,1                    ; the selected XMS fault was injected
    jne bad
%endif
%ifdef TABLE_MOVE_GDT
    cmp si,1                    ; EMM386 installed despite the declined copy
    jne bad
%endif
    mov [baseline],ax
    push cx                     ; BIOS KiB after the 8 KiB allocation
    mov dx,bios_msg
    mov ah,9
    int 21h
    pop ax
    call hexword
    mov dx,xms_msg
    mov ah,9
    int 21h
    mov ax,[baseline]
    call hexword
    mov dx,newline
    mov ah,9
    int 21h

    mov ah,08h
    call far [entry]            ; DX = total free KiB now
%ifdef FAIL_INSTALL
    cmp dx,[baseline]           ; HIMEM cannot free a still-locked block
    jne bad
%else
    mov ax,[baseline]
    sub ax,dx
    jc bad
    cmp ax,1024                 ; EMS request, plus relocation workspace
    jbe bad
%endif

    mov [dest_seg],ds
    mov si,packet
    mov ah,0bh
    call far [entry]
    cmp ax,1
    jne bad
    xor bx,bx
.check:
    mov ax,bx
    xor ax,0xa55a
    cmp ax,[buffer+bx]
    jne bad
    add bx,2
    cmp bx,8192
    jb .check

    mov dx,0ffffh               ; XMSHOLD, not EMM386, still owns the HMA
    mov ah,01h
    call far [entry]
    test ax,ax
    jnz bad
    cmp bl,91h
    jne bad
    mov ah,05h
    call far [entry]
    cmp ax,1
    jne bad
    mov ax,0ffffh
    mov es,ax
    mov bx,10h
.check_hma:
    mov ax,bx
    xor ax,05aa5h
    cmp ax,[es:bx]
    jne .hma_done
    add bx,2
    jnz .check_hma
.hma_done:
    push bx                     ; zero only after checking every HMA word
    mov ah,06h
    call far [entry]
    pop bx
    cmp ax,1
    jne bad
    test bx,bx
    jnz bad
%ifdef CHECK_OUTS
    ; QEMU PC: 84h is the monitored delay/scratch port. Use only a
    ; neutral diagnostic byte (also for the high lane of word writes).
    cpu 386
    smsw ax
    test al,1
    jz outs_bad                 ; do not exercise native real-mode I/O
    mov dx,84h
    mov esi,12340000h+sample+4
    mov ecx,56780002h
    cld
    outsb
    cmp esi,12340000h+sample+5
    jne outs_bad
    std
    outsw
    pushf
    cld
    pop ax
    test ah,4                   ; IRET preserved guest DF
    jz outs_bad
    cmp esi,12340000h+sample+3
    jne outs_bad
    cmp ecx,56780002h           ; single forms do not consume CX
    jne outs_bad
    rep outsw
    cmp esi,12340000h+sample+7
    jne outs_bad
    cmp ecx,56780000h
    jne outs_bad
    mov cl,3
    std
    rep outsb
    cld
    cmp esi,12340000h+sample+4
    jne outs_bad
    cmp ecx,56780000h
    jne outs_bad
    rep outsw                   ; zero-count REP preserves SI
    cmp esi,12340000h+sample+4
    jne outs_bad
    mov dx,outs_ok
    mov ah,9
    int 21h
%endif
    mov ax,4c00h
    int 21h
%ifdef CHECK_OUTS
outs_bad:
    mov ax,4c02h
    int 21h
%endif
bad:
    mov ax,4c01h
    int 21h

hexword:
    mov bx,ax
    mov cx,4
.digit:
    rol bx,1
    rol bx,1
    rol bx,1
    rol bx,1
    mov dl,bl
    and dl,15
    add dl,'0'
    cmp dl,'9'
    jbe .print
    add dl,'A'-'9'-1
.print:
    mov ah,2
    int 21h
    loop .digit
    ret

bios_msg db 'Before EMM386 (KiB, hex): BIOS 88h=$'
xms_msg db ', free XMS=$'
newline db 13,10,'$'
%ifdef CHECK_OUTS
sample times 8 db 5ah
outs_ok db 'OUTS index OK',13,10,'$'
%endif
entry dd 0
baseline dw 0
packet dd 8192
handle dw 0
    dd 0
    dw 0,buffer
dest_seg dw 0
section .bss
buffer resb 8192
