; Terminal status for a scratch guest. Send AL on COM1, wait for the UART
; to drain, then request PCE's guest exit so dirty disks are flushed.
bits 16
cpu 8086
%ifdef BATCH
        push ax
%endif
        mov dx,03f8h
        out dx,al
        mov dx,03fdh
        mov cx,0ffffh
.wait:  in al,dx
        test al,40h
        loopz .wait
%ifdef BATCH
        ; A trailing + in the PSP command tail requests another probe.
        ; A failed assertion must stop here, even with a damaged stack.
        pop ax
        cmp al,20h
        jae .exit
        xor bx,bx
        mov bl,[cs:80h]
        cmp byte [cs:bx+80h],'+'
        jne .exit
        mov ah,4ch
        int 21h
.exit:
%endif
        mov ax,0101h
        xor bx,bx
        db 0d5h,00h
        hlt
