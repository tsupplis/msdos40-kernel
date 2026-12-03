; Test fixture for RAMDRIVE /A installation. Decline its first format write
; after the successful volume probe. All other EMS calls use the real manager.
bits 16
cpu 8086
org 0
        dd -1
        dw 8000h,strategy,entry
        db 'RAMFAIL '
request dd 0
old67 dd 0
old19 dd 0
pages dw 0
mappings dw 0
injected dw 0

; RAMDRIVE locates the EMS signature relative to the interrupt segment.
align 16, db 0
gateway:
        db 0eah
        dw service
gateway_cs dw 0
        times 10-($-gateway) db 0
        db 'EMMXXXX0'

service:
        pushf
        cmp ah,44h
        jne .chain
        inc word [cs:mappings]
        cmp word [cs:mappings],2
        jne .chain
        inc word [cs:injected]
        mov ah,80h                      ; EMS software malfunction
        popf
        iret
.chain: popf
        jmp far [cs:old67]

; Report whether installation restored free pages and the reboot vector.
check:  mov ah,42h
        int 67h
        or ah,ah
        jnz .bad
        cmp bx,[cs:pages]
        jne .bad
        cmp word [cs:injected],1
        jne .bad
        cmp word [cs:mappings],2        ; abort further format writes
        jne .bad
        mov ax,3519h
        int 21h
        cmp bx,[cs:old19]
        jne .bad
        mov ax,es
        cmp ax,[cs:old19+2]
        jne .bad
        xor ax,ax
        iret
.bad:   mov ax,1
        iret

strategy:
        mov [cs:request],bx
        mov [cs:request+2],es
        retf
entry:  push ds
        push cs
        pop ds
        les bx,[request]
        mov word [es:bx+3],100h
        cmp byte [es:bx+2],0
        jne .done
        mov word [es:bx+14],resident_end
        mov [es:bx+16],cs
        mov ax,3519h
        int 21h
        mov [old19],bx
        mov [old19+2],es
        mov ax,3567h
        int 21h
        mov [old67],bx
        mov [old67+2],es
        mov ah,42h
        int 67h
        or ah,ah
        jnz .failed
        mov [pages],bx
        mov dx,check
        mov ax,2560h
        int 21h
        mov ax,cs
        mov [gateway_cs],ax
        add ax,(gateway-$$)/16
        mov ds,ax
        xor dx,dx
        mov ax,2567h
        int 21h
.done:  pop ds
        retf
.failed:
        mov al,20h
        out 0f4h,al
        jmp $
resident_end:
