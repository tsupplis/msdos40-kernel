; Scratch probe for SMARTDRV on a disposable IDE disk.
; Optional "chs" argument checks multi-track reads on a 255-head disk.
bits 16
cpu 8086
org 100h
        cld
        mov si,81h
.skip:  lodsb
        cmp al,' '
        je .skip
        mov [mode],al
        cmp word [si],' c'              ; second argument: chs
        jne .dispatch
        inc byte [chs]
.dispatch:
        cmp al,'h'
        je pool
        cmp al,'p'
        je passed
        cmp al,'f'
        je failed
        cmp al,'r'
        je ram_absent
        cmp al,'a'
        je ems_abort
        mov ax,3d00h
        cmp byte [mode],'s'
        jne .open
        mov al,2                        ; resize test reads and writes IOCTLs
.open:
        mov dx,device
        int 21h
        jc no_cache
        cmp byte [mode],'b'             ; BIOS control requires SMARTDRV absent
        je failed
        cmp byte [mode],'n'
        je failed
        mov bx,ax
        call read_status
        cmp word [status+2],1
        jne failed
        cmp byte [mode],'s'
        je check_resize
        cmp byte [chs],0
        jne .backend
        cmp word [status+26],4          ; four 63-sector tracks in 128 KiB
        jne failed
.backend:
        cmp byte [mode],'e'
        je .ems
        cmp word [status+34],0
        jne failed
        jmp short .data
.ems:   cmp word [status+34],8          ; current 16 KiB EMS pages
        jne failed
.data:  cmp byte [chs],0
        jne check_chs
read_test:
        mov bx,buffer
        mov ax,ds
        mov cl,4
        shl ax,cl
        add ax,bx
        cmp ax,0fe00h
        jbe .aligned
        add bx,512
.aligned:
        xor dh,dh
        mov ah,2
        call sector
        mov al,35h
        call verify
        mov dh,1
        mov ah,2
        call sector
        mov al,76h
        call verify
        int 61h
        mov [reads],ax
        cmp byte [mode],'b'
        jne .reread
        inc word [reads]                 ; BIOS control reads the disk again
.reread:
        lea di,[bx-512]
        mov ax,0cccch
        mov cx,513                       ; guard, destination, trailing word
        rep stosw
        xor dh,dh
        mov ah,2
        std
        call sector
        pushf
        cld
        pop ax
        test ah,4                        ; caller's DF survived INT 13h
        jz failed
        mov al,35h
        call verify
        lea di,[bx-512]
        mov ax,0cccch
        mov cx,256
        repe scasw
        jne failed
        cmp [bx+512],ax
        jne failed
        int 61h
        cmp ax,[reads]                   ; cached reread made no BIOS read
        jne failed
        mov di,bx
        mov al,0a7h
        mov cx,512
        rep stosb
        mov ah,3
        call sector
        mov di,bx
        xor ax,ax
        mov cx,256
        rep stosw
        mov ah,2
        call sector
        mov al,0a7h
        call verify
passed: mov al,10h
        jmp short quit
no_cache:
        cmp byte [mode],'b'
        je read_test
        cmp byte [mode],'n'
        jne failed
        cmp byte [chs],0
        je passed
        jmp check_chs
failed: mov al,20h
quit:
%ifdef PCE
        incbin "result.bin"
%else
        out 0f4h,al
%endif
        int 20h

; cacheio h verifies the drop in free XMS, in units of 128 KiB.
pool:   inc si
        mov al,[si]
        sub al,'0'
        mov ah,128
        mul ah
        push ax
        int 60h
        push ax
        mov [entry],bx
        mov [entry+2],es
        mov ah,08h
        call far [entry]
        pop ax
        sub ax,dx
        pop cx
        cmp ax,cx
        jne failed
        mov ax,4c00h
        int 21h

ems_abort:
        int 60h                        ; RAMFAIL checks EMS and reboot ownership
        or ax,ax
        jnz failed
ram_absent:
        mov dl,3                       ; no IDE disk in RAMDRIVE tests
        mov ah,36h
        int 21h
        cmp ax,0ffffh
        je passed
        jmp failed

read_status:
        mov ax,4402h
        mov cx,40
        mov dx,status
        int 21h
        jc failed
        cmp ax,40
        jne failed
        ret

; A full shrink makes room for the grow, so either short command would be
; observable. Check the driver's page count and the EMS manager's free pages.
check_resize:
        mov bp,16                       ; 256 KiB installed
        cmp [status+34],bp
        jne failed
        call free_pages
        add ax,bp
        mov [page_total],ax
        call short_packets
        dec bp
        call full_packet
        inc byte [resize_packet]        ; grow by the page just released
        call short_packets
        inc bp
        call full_packet
        jmp passed

short_packets:
        xor si,si                       ; declared lengths 0, 1, 2
.next:  mov cx,si
        xor di,di                       ; expected bytes transferred
        call resize
        inc si
        cmp si,3
        jb .next
        ret
full_packet:
        mov cx,3
        mov di,cx
resize: mov dx,resize_packet
        mov ax,4403h
        int 21h
        jc failed
        cmp ax,di
        jne failed
        call read_status
        cmp [status+34],bp
        jne failed
        call free_pages
        add ax,bp
        cmp ax,[page_total]
        jne failed
        ret
free_pages:
        push bx                         ; preserve SMARTDRV handle
        mov ah,42h
        int 67h
        or ah,ah
        jnz failed
        mov ax,bx
        pop bx
        ret

sector: mov cx,2                       ; cylinder 0, sector 2, selected head
        mov dl,80h
        mov al,1
        int 13h
        jc failed
        ret
verify: mov di,bx
        mov cx,512
        repe scasb
        jne failed
        ret

check_chs:
        mov dl,80h
        mov ah,8
        int 13h
        jc failed
        and cl,63
        cmp cl,17
        jne failed
        cmp dh,254
        jne failed
        ; Put the largest read wholly within an owned physical 64 KiB window.
        mov ax,cs
        add ax,2000h
        and ax,0f000h
        mov es,ax
        add ax,51*512/16
        cmp ax,[2]
        ja failed

        ; Cache the third track before reading two misses followed by a hit.
        mov cx,0301h                    ; cylinder 3, sector 1
        mov dx,0180h                    ; head 1
        mov ax,0201h
        xor bx,bx
        int 13h
        jc failed
        mov cx,0201h                    ; cylinder 2, sector 1
        mov ax,0233h                    ; three complete tracks
        mov si,(2*255+254)*17           ; expected starting LBA
        call read_tracks

        mov cx,1                        ; cylinder 0, sector 1
        mov ax,0223h                    ; two tracks and one trailing sector
        mov si,254*17
        call read_tracks
        jmp passed

; Each sector contains 256 copies of its 16-bit LBA.
read_tracks:
        push si
        push ax
        mov dx,0fe80h                   ; head 254, drive 80h
        xor bx,bx
        int 13h
        jc failed
        pop dx
        pop ax
        xor di,di
.sector:
        mov cx,256
        repe scasw
        jne failed
        inc ax
        dec dl
        jnz .sector
        ret
device db 'SMARTAAR',0
mode db 0
chs db 0
reads dw 0
resize_packet db 0bh,1,0
page_total dw 0
status times 40 db 0
entry dd 0
        times 512 db 0                   ; room for a backwards sector copy
buffer times 1026 db 0                   ; DMA alignment slack and trailing guard
