; Redirect REPLACE's installation rename to an unformatted B: so DOS invokes
; INT 24h after the original on A: has been saved. Both Abort and Fail must
; let that rename return an error before REPLACE rolls back.
bits 16
cpu 8086
org 100h
        mov sp,stacktop
        mov bx,(stacktop-$$+100h+15)/16
        mov ah,4ah
        int 21h
        jc failed
        cmp byte [82h],'A'
        jne install
        mov byte [reply],2
install:
        mov dx,critical
        mov ax,2524h
        int 21h
        mov ax,3521h
        int 21h
        mov [old21],bx
        mov [old21+2],es
        mov dx,dos
        mov ax,2521h
        int 21h
        mov [params+4],cs
        mov [params+8],cs
        mov [params+12],cs
        push ds
        pop es
        mov bx,params
        mov dx,program
        mov ax,4b00h
        int 21h
        cli
        mov bx,cs
        mov ss,bx
        mov sp,stacktop
        sti
        mov ds,bx
        pushf
        lds dx,[cs:old21]
        mov ax,2521h
        int 21h
        popf
        jc failed
        mov ah,4dh
        int 21h
        cmp ax,1                ; ordinary REPLACE error exit
        jne failed
        cmp byte [cs:hit],1
        jne failed
        cmp byte [cs:returned],1
        jne failed
        mov ax,4c00h
        int 21h
failed: mov ax,4c01h
        int 21h

dos:    pushf
        cmp ah,56h
        jne chain
        inc byte [cs:renames]
        cmp byte [cs:renames],2
        jne chain
        popf
        push ds
        push es
        push dx
        push di
        push cs
        pop ds
        push cs
        pop es
        mov dx,oldname
        mov di,newname
        pushf
        call far [cs:old21]
        pop di
        pop dx
        pop es
        pop ds
        jnc rename_done
        mov byte [cs:returned],1
rename_done:
        retf 2
chain:  popf
        jmp far [cs:old21]

critical:
        mov byte [cs:hit],1
        mov al,[cs:reply]
        iret
old21   dd 0
reply   db 3
renames db 0
hit     db 0
returned db 0
params  dw 0,tail,0,5ch,0,6ch,0
program db 'A:\REPLACE.EXE',0
oldname db 'B:\OLD.TMP',0
newname db 'B:\NEW.DAT',0
tail    db tailend-tail-1,' A:\FULL.DAT A:\DEST'
tailend db 13
        times 128-($-tail) db 0
        times 512 db 0
stacktop:
