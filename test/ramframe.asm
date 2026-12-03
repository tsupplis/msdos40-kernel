; Read a RAMDRIVE boot sector into an EMS page owned by the caller.
; The driver must also restore the other window it uses for the transfer.
bits 16
cpu 8086
org 100h
        cld
        mov bx,sector
        call read_boot
        jc failed
        cmp word [sector+11],512
        jne failed

        mov ah,41h                       ; physical page frame
        int 67h
        or ah,ah
        jnz failed
        mov [frame],bx
        mov bx,2
        mov ah,43h                       ; two private logical pages
        int 67h
        or ah,ah
        jnz failed
        mov [handle],dx
        mov ah,47h                       ; preserve the incoming page map
        int 67h
        or ah,ah
        jnz failed
        mov ax,4400h                     ; logical zero in physical window zero
        xor bx,bx
        mov dx,[handle]
        int 67h
        or ah,ah
        jnz failed
        mov ax,4403h                     ; logical one in physical window three
        mov bx,1
        mov dx,[handle]
        int 67h
        or ah,ah
        jnz failed
        mov es,[frame]
        mov word [es:0c000h],0a75ch      ; window three must survive the read
        xor di,di
        mov ax,0a5a5h
        mov cx,256
        rep stosw

        push ds
        mov ds,[frame]
        xor bx,bx
        call read_boot
        pop ds
        jc failed
        mov es,[frame]
        cmp word [es:0c000h],0a75ch
        jne failed
        mov si,sector
        xor di,di
        mov cx,256
        repe cmpsw
        jne failed

        mov dx,[handle]
        mov ah,48h
        int 67h
        or ah,ah
        jnz failed
        mov dx,[handle]
        mov ah,45h
        int 67h
        or ah,ah
        jnz failed
        mov al,10h
        jmp short quit
failed: mov al,20h
quit:   out 0f4h,al
        int 20h

read_boot:
        mov al,2                         ; C:, one sector into DS:BX
        xor dx,dx
        mov cx,1
        int 25h
        pop dx                           ; saved flags, retain returned CF
        ret

frame   dw 0
handle  dw 0
sector  times 512 db 0
