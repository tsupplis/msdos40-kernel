; The system data area: DMA address, drives, user number and clock.
;
; Handler contract: see entry.asm. Pointers are returned in BX:AX.
BDOS_COMPONENT  equ 1
include bdos.inc

BDOS segment word public 'BDOS'
assume cs:BDOS,ds:nothing,es:nothing,ss:nothing

public version_number,set_dma_offset,set_dma_segment,get_dma,user_number
public system_data,system_begin,set_dta,dma_pointer,current_user
public restore_drive

VERSION         equ 22h                 ; CP/M 2.2 API

; Returned by function 49
even
dma_off         dw 0                    ; the DMA address: a far pointer
dma_seg         dw 0
current_drive   db 0
user_code       db 0
                db 11h dup (0)
start_drive     db 0FFh                 ; offset 17h: default drive. FFh: no program
                db 8 dup (0)
clock_text      db 'mm/dd/yy,hh:mm:ss'  ; offset 20h
                db 0Fh dup (0)
                db 80                   ; offset 40h: console width

version_number proc near
        mov ax,VERSION
        ret
version_number endp

; A program starts with the base page DX.
system_begin proc near
        mov dma_seg,dx
        mov dma_off,BP_TAIL
        mov ah,19h
        int 21h
        mov start_drive,al
        jmp short set_dta
system_begin endp

; Select the drive that was current at program start.
restore_drive proc near
        mov dl,start_drive
        mov ah,0Eh
        int 21h
        ret
restore_drive endp

set_dma_offset proc near
        mov dma_off,dx
        jmp short set_dta
set_dma_offset endp

set_dma_segment proc near
        mov dma_seg,dx
; The DOS transfer address follows the DMA address except during a BDOS call.
set_dta:
        push ds
        lds dx,dword ptr dma_off
        mov ah,1Ah
        int 21h
        pop ds
        xor ax,ax
        ret
set_dma_segment endp

get_dma proc near
        mov ax,dma_off
        mov bx,dma_seg
        ret
get_dma endp

dma_pointer proc near                   ; ES:DI = the DMA address
        les di,dword ptr dma_off
        ret
dma_pointer endp

user_number proc near
        cmp dl,0FFh
        je get_user
        and dl,1Fh
        mov user_code,dl
        xor ax,ax
        ret
get_user:
        mov al,user_code
        xor ah,ah
        ret
user_number endp

current_user proc near                  ; CL = the user number
        mov cl,user_code
        ret
current_user endp

; Returns BX:AX = the area. This call refreshes the clock text and the current drive.
system_data proc near
        mov ah,19h
        int 21h
        mov current_drive,al
        push cs
        pop es
        mov ah,2Ah
        int 21h                         ; CX=year DH=month DL=day
        mov di,offset clock_text
        mov al,dh
        call two_digits
        mov al,dl
        call two_digits
        mov ax,cx
        mov cl,100
        div cl
        mov al,ah
        call two_digits
        mov ah,2Ch
        int 21h                         ; CH=hour CL=minute DH=second
        mov al,ch
        call two_digits
        mov al,cl
        call two_digits
        mov al,dh
        call two_digits
        mov ax,offset dma_off
        mov bx,cs
        ret
system_data endp

; Write AL as two digits at ES:DI and step over the separator.
two_digits proc near
        aam
        xchg al,ah
        add ax,'00'
        stosw
        inc di
        ret
two_digits endp

BDOS ends
end
