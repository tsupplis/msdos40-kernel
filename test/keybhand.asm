; KEYB's install check returns ES:DI pointing into its resident COM segment.
bits 16
cpu 8086
org 100h
        mov ax,0ad80h
        int 2fh
        cmp al,0ffh
        jne failed
        cmp word [es:0],20cdh   ; PSP starts with INT 20h
        jne failed
        mov di,18h              ; inherited handles 0..4 in the resident PSP
        mov al,0ffh
        mov cx,5
        cld
        repe scasb
        jne failed
        mov ax,4c00h
        int 21h
failed: mov ax,4c01h
        int 21h
