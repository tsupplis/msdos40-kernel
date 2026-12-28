; Check FAT capacity and multi-segment absolute I/O on a disposable RAM disk.
bits 16
cpu 8086
org 100h
sectors equ 257
first_sector equ 16
        cld
        mov al,2                        ; C:
        mov bx,sector
        xor dx,dx
        mov cx,1
        int 25h
        pop dx                          ; DOS leaves the original flags on stack
        jc failed
        cmp word [sector+11],512
        jne failed
        cmp byte [sector+13],1          ; one sector per cluster in these cases
        jne failed
        cmp byte [sector+16],1
        jne failed
        mov ax,[sector+17]              ; root entries, 16 per sector
        add ax,15
        mov cl,4
        shr ax,cl
        add ax,[sector+14]
        add ax,[sector+22]
        cmp ax,first_sector             ; only write data sectors
        ja failed
        mov dx,[sector+19]
        cmp dx,first_sector+sectors
        jb failed
        sub dx,ax
        add dx,2                        ; include the two reserved FAT entries
        mov ax,3
        mul dx
        inc ax
        shr ax,1
        mov cl,9
        mov dx,[sector+22]
        shl dx,cl
        cmp ax,dx
        ja failed

        ; Start three bytes into a paragraph. The equivalent pointer with
        ; offset FFF3h exercises segment crossing even on the first sector.
        mov ax,cs
        add ax,100fh
        mov [start_seg],ax
        add ax,sectors*32+1
        jc failed
        cmp ax,[2]                      ; end of the program's DOS block
        ja failed
        mov es,[start_seg]
        xor bp,bp
.fill:  mov ax,bp
        mov di,3
        mov cx,256
.words: stosw
        inc ax
        loop .words
        call next_sector
        jb .fill

        mov bp,26h
        call bulk_io
        ; Verify the write through individual reads so a matching read-side
        ; addressing defect cannot conceal a misplaced write.
        xor bp,bp
.single:
        mov dx,first_sector
        add dx,bp
        mov cx,1
        mov bx,sector
        mov al,2
        int 25h
        pop dx
        jc failed
        push cs
        pop es
        mov di,sector
        call check_sector
        inc bp
        cmp bp,sectors
        jb .single

        mov es,[start_seg]
        xor bp,bp
.clear: mov ax,0a5a5h
        mov di,3
        mov cx,256
        rep stosw
        call next_sector
        jb .clear
        mov bp,25h
        call bulk_io
        mov es,[start_seg]
        xor bp,bp
.verify:
        mov di,3
        call check_sector
        call next_sector
        jb .verify
        mov al,10h
        jmp short quit
failed: mov al,20h
quit:
%ifdef PCE
        incbin "result.bin"
%else
        out 0f4h,al
%endif
        int 20h

check_sector:
        mov ax,bp
        mov cx,256
.word:  scasw
        jne failed
        inc ax
        loop .word
        ret

next_sector:
        mov ax,es
        add ax,32
        mov es,ax
        inc bp
        cmp bp,sectors
        ret

bulk_io:
        mov ax,cs
        add ax,10h
        mov ds,ax
        mov bx,0fff3h
        mov cx,sectors
        mov dx,first_sector
        mov al,2
        cmp bp,25h
        je .read
        int 26h
        jmp short .done
.read:  int 25h
.done:  pop dx
        push cs
        pop ds
        jc failed
        ret

start_seg dw 0
sector times 512 db 0
