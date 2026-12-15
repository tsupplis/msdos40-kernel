; check_fat16 supplies a disposable XT disk with 1 KiB clusters.
; Fail the same read in both FATs and let DOS handle INT 24h Fail.
bits 16
cpu 8086
org 100h
    mov ax,3513h
    int 21h
    mov [old13],bx
    mov [old13+2],es
    mov dx,bios
    mov ax,2513h
    int 21h
    mov dx,critical
    mov ax,2524h
    int 21h

    ; The first cluster of this write exists. The next link is on a
    ; different FAT sector. A failed walk must not extend or write PAD.
    mov dx,pad
    mov ax,3d02h
    int 21h
    jc failed
    mov bx,ax
    mov cx,POSITION >> 16
    mov dx,POSITION & 0ffffh
    mov ax,4200h
    int 21h
    jc failed
    mov word [sector],FIRST_FAT+1
    call try_write

    ; The last free entry in the preceding FAT sector can be reserved.
    ; Fail the next sector read before the second cluster is allocated.
    mov dx,empty
    xor cx,cx
    mov ah,3ch
    int 21h
    jc failed
    mov bx,ax
    mov word [sector],FIRST_FAT+BOUNDARY
    call try_write
    mov ah,0dh
    int 21h
    mov ax,4c00h
    int 21h
try_write:
    mov byte [hit],0
    mov dx,buffer
    mov cx,2048
    mov ah,40h
    int 21h
    jc .rejected
    cmp word [sector],FIRST_FAT+1
    je failed                  ; a failed chain walk must return an error
    or ax,ax                   ; allocation failure can report zero bytes
    jnz failed
.rejected:
    mov word [sector],0
    cmp byte [hit],1
    jne failed
    mov ah,3eh
    int 21h
    jc failed
    ret
failed:
    mov ax,4c01h
    int 21h
critical:
    mov al,3
    iret
bios:
    pushf
    cmp dl,80h
    jne .chain
    cmp ah,2
    jne .chain
    cmp word [cs:sector],0
    je .chain
    push ax
    push bx
    ; Both selected FAT sectors are within the first two 68-sector cylinders.
    mov al,ch
    mov bl,4
    mul bl
    add al,dh
    mov bl,17
    mul bl
    add al,cl
    adc ah,0
    dec ax
    cmp ax,[cs:sector]
    je .reject
    sub ax,FAT_SECTORS
    cmp ax,[cs:sector]
    je .reject
    pop bx
    pop ax
.chain:
    popf
    jmp far [cs:old13]
.reject:
    pop bx
    pop ax
    mov byte [cs:hit],1
    popf
    mov ah,4
    stc
    retf 2
old13 dd 0
hit db 0
sector dw 0
pad db 'C:\PAD.BIN',0
empty db 'C:\EMPTY.BIN',0
buffer times 2048 db 05ah
