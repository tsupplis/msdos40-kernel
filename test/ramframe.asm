; Exercise RAMDRIVE reads, writes and error counts through a caller's EMS page.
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

        call partial_transfers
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

; Sectors 31 and 32 are data sectors on the scratch disk, in different EMS
; pages. Decline the second mapping and inspect the DOS request packet itself.
partial_transfers:
        mov dl,3
        mov ah,32h                      ; C: drive parameter block
        int 21h
        test al,al
        jnz failed
        les si,[bx+13h]                 ; DOS 4 DPB driver address
        push cs
        pop ds
        mov ax,[es:si+6]
        mov [strategy],ax
        mov ax,[es:si+8]
        mov [interrupt],ax
        mov [strategy+2],es
        mov [interrupt+2],es
        push ds
        pop es
        mov di,sector
        mov ax,1234h
        mov cx,512
        rep stosw
        mov al,2
        mov bx,sector
        mov cx,2
        mov dx,31
        int 26h                         ; independent write from conventional memory
        pop dx
        jc failed

        mov es,[frame]
        mov [buffer_seg],es
        xor di,di
        mov ax,0a55ah
        mov cx,512
        rep stosw
        call partial_request            ; read one sector before the map error
        mov es,[frame]
        xor di,di
        mov ax,1234h
        call check_sector
        mov ax,0a55ah
        call check_sector

        xor di,di
        mov cx,256
        rep stosw                       ; both source sectors now hold A55Ah
        mov byte [command],8            ; write
        call partial_request
        mov al,2
        mov bx,sector
        mov cx,2
        mov dx,31
        int 25h                         ; check the resulting disk independently
        pop dx
        jc failed
        push ds
        pop es
        mov di,sector
        mov ax,0a55ah
        call check_sector
        mov ax,1234h
check_sector:
        mov cx,256
        repe scasw
        jne failed
        ret

partial_request:
        mov ax,3567h
        int 21h
        mov [old67],bx
        mov [old67+2],es
        mov dx,fail_map
        mov ax,2567h
        int 21h
        mov byte [maps_left],2
        mov word [count],2
        mov word [status],0
        push ds
        pop es
        mov bx,packet
        call far [strategy]
        call far [interrupt]
        push ds
        lds dx,[old67]
        mov ax,2567h
        int 21h
        pop ds
        cmp word [status],8102h         ; done, drive not ready
        jne failed
        cmp word [count],1
        jne failed
        mov es,[frame]
        cmp word [es:0c000h],0a75ch     ; caller's other mapping was restored
        jne failed
        ret

fail_map:
        pushf
        cmp ah,44h
        jne .chain
        dec byte [cs:maps_left]
        jnz .chain
        mov ah,80h                      ; EMS software malfunction
        popf
        iret
.chain: popf
        jmp far [cs:old67]

packet  db 22,0                         ; packet length and unit
command db 4                            ; read
status  dw 0
        times 8 db 0
        db 0f8h                         ; media descriptor
        dw 0                            ; offset in the caller's page frame
buffer_seg dw 0
count   dw 2
        dw 31                           ; starting sector
strategy dd 0
interrupt dd 0
old67   dd 0
maps_left db 0
frame   dw 0
handle  dw 0
sector  times 1024 db 0
