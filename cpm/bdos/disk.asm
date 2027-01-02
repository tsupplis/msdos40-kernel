; Drive functions: selection, write protection, and the synthetic disk.
;
; Handler contract: see entry.asm. Pointers are returned in BX:AX.
BDOS_COMPONENT  equ 1
include bdos.inc

BDOS segment word public 'BDOS'
assume cs:BDOS,ds:nothing,es:nothing,ss:nothing

extrn restore_drive:near
extrn report_select:near

public disk_begin,disk_reset,select_disk,login_vector,protect_disk
public read_only_vector,reset_drives,disk_parameters,allocation_map
public drive_protected,drive_number

BLOCK_SHIFT     equ 11                  ; 2 KiB

disk_table      dw 32                   ; records per track
                db 4,15,0               ; block shift, block mask, extent mask
                dw DISK_BLOCKS-1             ; highest block
                dw DIRECTORY_BLOCKS*64-1 ; highest directory entry
                db 0FFh,0               ; DIRECTORY_BLOCKS bits
                dw 0,0                  ; checked entries, reserved tracks

even
read_only       dw 0                    ; drives protected by function 28
block_map       db DISK_BLOCKS/8 dup (0)

disk_begin proc near                    ; a program starts
        mov read_only,0
        ret
disk_begin endp

disk_reset proc near
        call disk_begin
        mov ah,0Dh
        int 21h
        call restore_drive
        xor ax,ax
        ret
disk_reset endp

; DOS ignores a drive that does not exist.
select_disk proc near
        mov ah,0Eh
        int 21h
        mov ah,19h
        int 21h
        cmp al,dl
        mov al,dl
        jne no_disk
        xor ax,ax
        ret
no_disk:
        jmp report_select
select_disk endp

; CF=1 if the drive of FCB byte AL is protected, and AL = its number. Preserves
; CX and DX.
drive_protected proc near
        cmp read_only,0                 ; CF=0
        je not_protected
        call drive_number
        push ax
        push cx
        call drive_bit
        pop cx
        test read_only,ax               ; CF=0
        pop ax
        jz not_protected
        stc
not_protected:
        ret
drive_protected endp

; AL = the drive of an FCB, 0 for the current one. Returns its number, 0 = A.
drive_number proc near
        dec al
        jns drive_known
        mov ah,19h
        int 21h
drive_known:
        ret
drive_number endp

; AX = vector with only the bit of drive AL set.
drive_bit proc near
        mov cl,al
        mov ax,1
        shl ax,cl
        ret
drive_bit endp

login_vector proc near
        mov ah,19h
        int 21h
        jmp drive_bit
login_vector endp

protect_disk proc near
        call login_vector
        or read_only,ax
        xor ax,ax
        ret
protect_disk endp

read_only_vector proc near
        mov ax,read_only
        ret
read_only_vector endp

reset_drives proc near
        not dx
        and read_only,dx
        xor ax,ax
        ret
reset_drives endp

disk_parameters proc near
        mov ax,offset disk_table
        mov bx,cs
        ret
disk_parameters endp

; Mark the first blocks used, so that the clear bits match the free space.
; More than 8 MiB is reported as 8 MiB.
allocation_map proc near
        xor dl,dl
        mov ah,36h
        int 21h                         ; AX=sectors/cluster BX=free CX=bytes
        inc ax
        jz space_known                  ; invalid drive: nothing free
        dec ax
        mul cx
        mul bx
        mov cx,BLOCK_SHIFT
to_blocks:
        shr dx,1
        rcr ax,1
        loop to_blocks
        or dx,dx
        jnz all_free
        cmp ax,DISK_BLOCKS
        jbe space_known
all_free:
        mov ax,DISK_BLOCKS
space_known:
        mov dx,DISK_BLOCKS
        sub dx,ax                       ; used blocks
        push cs
        pop es
        mov di,offset block_map
        mov bx,DISK_BLOCKS/8
        mov cl,3
        mov ax,dx
        shr ax,cl
        sub bx,ax
        mov cx,ax
        mov al,0FFh
        rep stosb
        mov cx,bx
        jcxz map_done
        xor al,al
        rep stosb
        mov cl,dl
        and cl,7
        mov ax,0FF00h
        shr ax,cl
        sub di,bx
        mov es:[di],al                  ; the partly used byte
map_done:
        mov ax,offset block_map
        mov bx,cs
        ret
allocation_map endp

BDOS ends
end
