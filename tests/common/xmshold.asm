; Test-only INIT driver. Claim an XMS block before the disk drivers load.
; INT 60h returns the baseline free KiB and the XMS service entry in ES:BX.
bits 16
org 0
        dd -1
        dw 8000h,strategy,entry
        db 'XMSHOLD '
request dd 0
xms     dd 0
free_kb dw 0
old13 dd 0
reads dw 0
disk:   pushf
        test dl,80h
        jz .chain
        cmp ah,2
        jne .chain
        inc word [cs:reads]
.chain: popf
        jmp far [cs:old13]
counter: mov ax,[cs:reads]
        iret
query:  les bx,[cs:xms]
        mov ax,[cs:free_kb]
%ifdef WATCH_EMS
        mov si,[cs:old67]
        mov di,[cs:old67+2]
%endif
%ifdef CHECK_DATA
        mov dx,[cs:held]
        mov cx,[cs:bios_kb]
%endif
%ifdef FAIL_INSTALL
        mov si,[cs:injections]
%endif
%ifdef TABLE_MOVE_GDT
        mov si,[cs:move_refusals]
%endif
        iret
%ifdef WATCH_EMS
old67 dd 0
%endif
%ifdef CHECK_DATA
held dw 0
bios_kb dw 0
%endif
%ifdef FAIL_INSTALL
old2f dd 0
injections dw 0
multiplex:
        cmp ax,4310h
        jne .chain
        push cs
        pop es
        mov bx,xms_fault
        iret
.chain: jmp far [cs:old2f]
xms_fault:
%ifdef FAIL_XMS_COPY
        cmp ah,0bh              ; first XMS move after XMSHOLD installed its hook
        jne .chain
        inc word [cs:injections]
        xor ax,ax
        mov bl,0a7h
        retf
%else
        ; Perform the real lock, then report an extent crossing 16 MiB.
        cmp ah,0ch
        jne .chain
        call far [cs:xms]
        cmp ax,1
        jne .done
        mov dx,00ffh
        xor bx,bx
        inc word [cs:injections]
.done:  retf
%endif
.chain: jmp far [cs:xms]
%endif
%ifdef TABLE_MOVE_GDT
; Decline only SHIPHI's BIOS relocation copy. MOVEB issues INT 15h
; with ES:SI = its own CS:gdt_mb. All other BIOS calls chain normally.
old15 dd 0
move_refusals dw 0
block_move:
        pushf
        cmp ah,87h
        jne .chain
        cmp si,TABLE_MOVE_GDT
        jne .chain
        cmp word [cs:move_refusals],0
        jne .chain
        push bp
        mov bp,sp
        push ax
        mov ax,es
        cmp ax,[bp+6]           ; interrupted CS, above BP, FLAGS and IP
        pop ax
        jne .other
        inc word [cs:move_refusals]
        mov ah,2                ; BIOS move error, no bytes copied
        or word [bp+8],1        ; CF on IRET
        pop bp
        popf
        iret
.other: pop bp
.chain: popf
        jmp far [cs:old15]
%endif
strategy:
        mov [cs:request],bx
        mov [cs:request+2],es
        retf
entry:  push ax
        push bx
        push dx
        push ds
        push es
        push cs
        pop ds
        les bx,[request]
        mov word [es:bx+3],0100h
        cmp byte [es:bx+2],0
        jne .done
        mov word [es:bx+14],resident_end
        mov [es:bx+16],cs
        mov ax,4300h
        int 2fh
        cmp al,80h
        jne .bad
        mov ax,4310h
        int 2fh
        mov [xms],bx
        mov [xms+2],es
        mov ah,09h
        mov dx,8
        call far [xms]
        cmp ax,1
        jne .bad
%ifdef CHECK_DATA
        mov [held],dx
        mov [dest_handle],dx
        mov [source_seg],cs
        mov si,move_packet
        mov ah,0bh
        call far [xms]
        cmp ax,1
        jne .bad
        mov ah,88h
        int 15h
        jc .bad
        mov [bios_kb],ax
        ; Claim the HMA before EMM386 and leave an offset-dependent
        ; pattern throughout FFFF:0010..FFFF. Do not retain an A20 hold.
        mov dx,0ffffh
        mov ah,01h
        call far [xms]
        cmp ax,1
        jne .bad
        mov ah,05h
        call far [xms]
        cmp ax,1
        jne .bad
        push di
        mov ax,0ffffh
        mov es,ax
        mov di,10h
.fill_hma:
        mov ax,di
        xor ax,05aa5h
        mov [es:di],ax
        add di,2
        jnz .fill_hma
        pop di
        mov ah,06h
        call far [xms]
        cmp ax,1
        jne .bad
%endif
        mov ah,08h
        call far [xms]
        mov [free_kb],dx
%ifdef WATCH_EMS
        mov ax,3567h
        int 21h
        mov [old67],bx
        mov [old67+2],es
%endif
        mov ax,3513h
        int 21h
        mov [old13],bx
        mov [old13+2],es
        mov dx,disk
        mov ax,2513h
        int 21h
        mov dx,counter
        mov ax,2561h
        int 21h
        mov ax,2560h
        mov dx,query
        int 21h
%ifdef FAIL_INSTALL
        mov ax,352fh
        int 21h
        mov [old2f],bx
        mov [old2f+2],es
        mov dx,multiplex
        mov ax,252fh
        int 21h
%endif
%ifdef TABLE_MOVE_GDT
        mov ax,3515h
        int 21h
        mov [old15],bx
        mov [old15+2],es
        mov dx,block_move
        mov ax,2515h
        int 21h
%endif
        jmp short .done
.bad:   mov al,22h
%ifdef PCE
        incbin "result.bin"
%else
        out 0f4h,al
%endif
.done:  pop es
        pop ds
        pop dx
        pop bx
        pop ax
        retf
resident_end:
%ifdef CHECK_DATA
; Initialization-only source: each word identifies its offset in the held block.
move_packet dd 8192
        dw 0,pattern
source_seg dw 0
dest_handle dw 0
        dd 0
pattern:
%rep 4096
        dw ($-pattern) ^ 0xa55a
%endrep
%endif
