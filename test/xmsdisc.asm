; Discovery probe: exit 0 = absent, 1 = this driver, 2 = UMBS alone,
; 3 = this driver with UMB services, 4 = unexpected, 5 = PCEHIMEM.
; Offset all exit codes by 16 so a missing probe cannot mimic success.
bits 16
cpu 8086
org 100h
        mov ax,4300h
        int 2fh
        cmp al,80h
        jne absent
        mov ax,4310h
        int 2fh
        mov [entry],bx
        mov [entry+2],es
        xor ax,ax
        call far [entry]
        cmp ax,0300h
        je pce
        cmp ax,0200h
        jne bad
        or dx,dx
        jz standalone
        cmp bx,0401h              ; HIMEM compatibility revision, not XMS level
        jne bad
        cmp dx,1
        jne bad
        mov bx,0ffffh
        mov ax,4308h              ; works directly and through the UMB provider
        int 2fh
        cmp ax,4343h
        jne bad
        cmp bx,0101h              ; BH=no extra delay, BL=IBM AT 8042
        jne bad
        mov dx,0ffffh
        mov ah,8
        call far [entry]
        cmp ax,dx                 ; a fresh pool is one contiguous extent
        jne bad
        test ax,ax
        jz bad
        cmp bl,0
        jne bad
query_umb:
        mov ah,10h
        mov dx,0ffffh             ; ask for more than the largest UMB
        call far [entry]
        test ax,ax
        jnz bad
        cmp bl,80h
        je native
        cmp bl,0b0h
        jne bad
        ; With DOS low, the fixture's entire D000-D100 range is available.
        cmp dx,100h
        jne bad
        mov ah,10h
        call far [entry]
        cmp ax,1
        jne bad
        cmp bx,0d000h
        jne bad
        cmp dx,100h
        jne bad
        mov dx,1                  ; no block remains while the grant is live
        mov ah,10h
        call far [entry]
        or ax,ax
        jnz bad
        cmp bl,0b1h
        jne bad
        or dx,dx
        jnz bad
        mov dx,0d001h             ; only the start segment can be released
        call release
        call check_invalid
        mov dx,0d000h
        call release
        cmp ax,1
        jne bad
        call release
        call check_invalid
        mov dx,100h
        mov ah,10h
        call far [entry]
        cmp ax,1
        jne bad
        cmp bx,0d000h
        jne bad
        cmp dx,100h
        jne bad
        mov al,[umb_result]
        jmp done
standalone:
        or bx,bx                  ; standalone UMBS revision, no HMA
        jnz bad
        mov byte [umb_result],2
        jmp query_umb
release:
        mov ah,11h
        call far [entry]
        ret
check_invalid:
        or ax,ax
        jnz bad
        cmp bl,0b2h
        jne bad
        ret
pce:    cmp bx,0300h
        jne bad
        cmp dx,1
        jne bad
        mov al,5
        jmp done
native: mov al,1
        jmp done
absent: xor al,al
        jmp done
bad:    mov al,4
done:
        add al,10h
%ifdef QEMU
        mov dx,0f4h                ; host receives (AL * 2) + 1
        out dx,al
%endif
        mov ah,4ch
        int 21h
umb_result db 3                   ; native HIMEM through UMBS
entry dd 0
