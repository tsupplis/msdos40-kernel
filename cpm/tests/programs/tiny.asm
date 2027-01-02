; Code and data groups of one paragraph. The base page does not fit in the data.
cpu 8086
        db 1
        dw 1,0,1,1
        db 2
        dw 1,0,1,1
        times 128-($-$$) db 0
        mov dl,'k'
        mov cl,2
        int 0E0h
        mov cl,0
        int 0E0h
        align 16,db 0
        times 16 db 0
