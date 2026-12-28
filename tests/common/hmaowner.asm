; Check HMA ownership through the currently advertised XMS entry.
; h: DOS is the owner. l: DOS is low and a client can claim the HMA.
bits 16
cpu 8086
org 100h
    mov ax,4300h
    int 2fh
    cmp al,80h
    jne failed
    mov ax,4310h
    int 2fh
    mov [entry],bx
    mov [entry+2],es
    mov ax,58feh                ; actual DOS kernel residency
    int 21h
    jc failed
    cmp byte [82h],'h'
    jne low
    cmp ax,1
    jne failed
    call expect_busy            ; never release DOS's claim
    jmp short passed
low:
    cmp byte [82h],'l'
    jne failed
    test ax,ax
    jnz failed
    call claim
    call expect_busy
    call release
    call claim
    call release
passed:
    mov dx,ok
    mov ah,09h
    int 21h
    mov ax,4c00h
    int 21h
failed:
    mov ax,4c01h
    int 21h

expect_busy:
    call request
    test ax,ax
    jnz failed
    cmp bl,91h                  ; already allocated, not just unavailable
    jne failed
    ret
claim:
    call request
    cmp ax,1
    jne failed
    ret
release:
    mov ah,02h
    call far [entry]
    cmp ax,1
    jne failed
    ret
request:
    mov dx,0ffffh
    mov ah,01h
    call far [entry]
    ret
entry dd 0
ok db 'HMA ownership OK',13,10,'$'
