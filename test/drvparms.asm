; The two unrepresentable configurations in d_driver.cfg must consume no letters.
; Check the recommended parameters of the three accepted aliases.
bits 16
cpu 8086
org 100h

        mov bl,2                ; PCE physical floppy B has no change line
        call get_parameters
        test byte [attributes],2
        jnz flag_error
        mov bl,3                ; C: /F:0 selects the 40-track default
        call get_parameters
        cmp word [cylinders],40
        jne geometry_error
        cmp word [sectors],720
        jne geometry_error
        cmp word [fat_sectors],2
        jne fat_error
        test byte [attributes],2
        jnz flag_error
        mov bl,4                ; D: explicitly requests 80 tracks and /C
        call get_parameters
        call check_80
        mov bl,5                ; E: default geometry, inherits the change line
        call get_parameters
        call check_80
        mov bx,5                ; select E for the batch file's media read
        mov ax,440fh            ; set logical drive mapping without a swap prompt
        int 21h
        jc mapping_error
        mov ax,4c00h
        int 21h

check_80:
        cmp word [cylinders],80
        jne geometry_error
        cmp word [sectors],1440
        jne geometry_error
        ; 720 KiB at two sectors per cluster needs three 512-byte FAT12 sectors.
        cmp word [bytes_per_sector],512
        jne fat_error
        cmp byte [sectors_per_cluster],2
        jne fat_error
        cmp word [fat_sectors],3
        jne fat_error
        test byte [attributes],2
        jz flag_error
        ret

get_parameters:
        xor bh,bh
        mov ax,440dh            ; generic block-device IOCTL
        mov cx,0860h            ; get recommended device parameters
        mov dx,parameters
        int 21h
        jc ioctl_error
        ret

ioctl_error:
        mov dx,ioctl_msg
        jmp short fail
mapping_error:
        mov dx,mapping_msg
        jmp short fail
geometry_error:
        mov dx,geometry_msg
        jmp short fail
fat_error:
        mov dx,fat_msg
        jmp short fail
flag_error:
        mov dx,flag_msg
fail:   mov ah,09h
        int 21h
        mov ax,4c01h
        int 21h

ioctl_msg    db 'Get Device Parameters failed',13,10,'$'
mapping_msg  db 'Set Logical Drive Mapping failed',13,10,'$'
geometry_msg db 'Unexpected cylinder or sector count',13,10,'$'
fat_msg      db 'Unexpected sectors per FAT',13,10,'$'
flag_msg     db 'Unexpected change-line flag',13,10,'$'

; A_DEVICEPARAMETERS and its BPB (asminc/ioctl.inc).
parameters db 0,0               ; recommended BPB, device type
attributes dw 0
cylinders  dw 0
           db 0                 ; media type
bytes_per_sector dw 0
sectors_per_cluster db 0
           times 5 db 0         ; reserved sectors, FAT count and root entries
sectors    dw 0
           db 0                 ; media descriptor
fat_sectors dw 0
           times 29 db 0        ; remaining returned BPB fields
