; Exercise the DOS side of the Windows 3.1 startup broadcasts on a clean boot.
bits 16
cpu 8086
org 100h

    mov ah,34h                  ; independent InDOS pointer
    int 21h
    mov [indos],bx
    mov [kernel],es
    mov dx,1                    ; Standard mode must leave the chain alone
    call startup
    call inactive
    xor dx,dx
    call startup
    or cx,cx
    jnz fail
    mov ax,es
    cmp ax,[kernel]
    jne fail
    cmp word [es:bx+2],previous
    jne fail
    mov ax,cs
    cmp [es:bx+4],ax
    jne fail
    call console_sessions

    xor cx,cx
    call dosmgr
    cmp cx,1
    jne fail
    mov ax,es
    cmp ax,[kernel]
    jne fail
    mov ax,[indos]
    cmp [es:bx+6],ax
    jne fail
    mov di,[es:bx+8]            ; machine ID managed by Windows
    mov cx,1
    mov dx,1fh                  ; UID and raw input are handled by DOS
    call dosmgr
    cmp ax,0b97ch
    jne fail
    cmp dx,0a2abh
    jne fail
    cmp bx,6
    jne fail

    ; Verify both ordinary DOS entry and server dispatch preserve the ID.
    mov word [es:di],1234h
    mov ah,19h
    int 21h
    cmp word [es:di],1234h
    jne fail
    push es
    push di
    mov dx,dpl
    mov ax,5d06h
    int 21h
    pop di
    pop es
    push cs
    pop ds
    jc fail
    cmp word [es:di],1234h
    jne fail
    mov bx,0fffeh               ; a bogus handle must still be rejected
    mov ah,40h
    mov cx,1
    mov dx,dpl
    int 21h
    jnc fail
    cmp ax,6
    jne fail

    mov cx,2                    ; explicit patch removal
    mov dx,2
    call dosmgr
    call local_id
    mov cx,1                    ; shutdown must also undo a pending patch
    mov dx,2
    call dosmgr
    call shutdown
    call local_id
    call inactive
    mov ax,4c00h
    int 21h

fail:
    call shutdown
    mov ax,4c01h
    int 21h

local_id:
    mov word [es:di],1234h
    mov ah,19h
    int 21h
    cmp word [es:di],0
    jne fail
    ret

inactive:
    xor cx,cx
    call dosmgr
    or cx,cx
    jnz fail
    ret

; Model two Windows sessions using only the ranges DOS asks to instance.
; Split different lines at different offsets, then resume both reads.
console_sessions:
    mov ax,[es:bx+14]           ; startup record's far pointer to instance list
    mov [ranges],ax
    mov ax,[es:bx+16]
    cmp ax,[kernel]
    jne fail
    mov dx,console
    mov ax,3d00h
    int 21h
    jc fail
    mov [handle],ax
    cld
    mov ax,40h                  ; queue BIOS keys as in editbuf.asm
    mov es,ax
    mov si,keys
    mov cx,(keys_end-keys)/2
    pushf
    cli
    mov di,1eh
    mov [es:1ah],di
    rep movsw
    mov [es:1ch],di
    popf

    mov es,[kernel]
    mov bp,1                    ; capture a clean second session
    call instance
    xor bp,bp                   ; subsequent calls swap sessions
    mov cx,1
    call read_con
    cmp byte [buf],'a'
    jne fail
    call instance
    mov cx,2
    call read_con
    cmp word [buf],'xy'
    jne fail
    call instance
    mov cx,4
    call read_con
    cmp word [buf],'bc'
    jne fail
    cmp word [buf+2],0a0dh
    jne fail
    call instance
    mov cx,3
    call read_con
    cmp byte [buf],'z'
    jne fail
    cmp word [buf+1],0a0dh
    jne fail
    call instance
    mov bx,[handle]
    mov ah,3eh
    int 21h
    jc fail
    ret

read_con:
    mov bx,[handle]
    mov dx,buf
    mov ah,3fh
    int 21h
    jc fail
    cmp ax,cx
    jne fail
    ret

instance:
    mov si,[ranges]
    mov di,saved
.range:
    mov bx,[es:si]
    mov ax,[es:si+2]
    mov cx,[es:si+4]
    add si,6
    jcxz .done
    cmp ax,[kernel]
    jne fail
    mov ax,saved_end
    sub ax,di
    cmp cx,ax
    ja fail
.byte:
    mov al,[es:bx]
    test bp,bp
    jnz .save
    mov ah,[di]
    mov [es:bx],ah
.save:
    mov [di],al
    inc bx
    inc di
    loop .byte
    jmp .range
.done:
    ret

dosmgr:
    mov ax,1607h
    mov bx,15h
    int 2fh
    ret

startup:
    push cs
    pop es
    mov bx,previous
    xor cx,cx
    mov di,030ah
    mov ax,1605h
    int 2fh
    ret

shutdown:
    xor dx,dx
    mov ax,1606h
    int 2fh
    ret

kernel dw 0
indos dw 0
previous dw 3
    times 8 dw 0
dpl times 11 dw 0
console db 'CON',0
keys dw 1e61h,3062h,2e63h,1c0dh,2d78h,1579h,2c7ah,1c0dh
keys_end:
handle dw 0
ranges dw 0
buf times 4 db 0
saved times 512 db 0
saved_end:
