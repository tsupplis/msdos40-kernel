; The fixture leaves CC00 and CE00-CFFF available, with CD00 excluded.
bits 16
cpu 8086
org 100h
%ifndef NOEMS
    mov ah,41h
    int 67h
    test ah,ah
    jnz bad
    cmp bx,0d000h               ; the explicit CC00 UMB displaced the frame
    jne bad
%endif
    mov ax,4310h
    int 2fh
    mov [entry],bx
    mov [entry+2],es
    mov dx,200h
    call grant
    cmp bx,0ce00h
    jne bad
    mov es,bx
    mov word [es:1ffeh],55aah
    mov dx,100h
    call grant
    cmp bx,0cc00h
    jne bad
    mov es,bx
    mov word [es:0ffeh],0aa55h
    mov dx,1
    mov ah,10h
    call far [entry]
    test ax,ax
    jnz bad
    cmp bl,0b1h                 ; no grant in the hole, ROM or video space
    jne bad
    test dx,dx
    jnz bad
    cmp word [es:0ffeh],0aa55h
    jne bad
    mov ax,0ce00h
    mov es,ax
    cmp word [es:1ffeh],55aah
    jne bad
    mov dx,0cc00h
    call release
    mov dx,0ce00h
    call release
    mov dx,ok
    mov ah,9
    int 21h
    mov ax,4c00h
    int 21h
bad:
    mov ax,4c01h
    int 21h
grant:
    push dx
    mov ah,10h
    call far [entry]
    pop cx
    cmp ax,1
    jne bad
    cmp dx,cx
    jne bad
    ret
release:
    mov ah,11h
    call far [entry]
    cmp ax,1
    jne bad
    ret
entry dd 0
ok db 'I/X page ranges OK',13,10,'$'
