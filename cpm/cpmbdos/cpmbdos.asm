; CPMBDOS [/U] - install or remove the resident CP/M-86 BDOS.
;
; The BDOS is the first segment, directly above the PSP. This code follows it
; and does not stay resident.
include bdos.inc

INIT segment para public 'INIT'
assume cs:INIT,ds:INIT,es:nothing,ss:nothing

PSP_PARAGRAPHS  equ 10h

start:
        cld
        mov bx,es                       ; PSP
        push cs
        pop ds
        mov si,P_TAIL+1
next_char:
        mov al,es:[si]
        inc si
        cmp al,' '
        je next_char
        cmp al,9
        je next_char
        cmp al,13
        je install
        cmp al,'/'
        jne usage
        mov al,es:[si]
        and al,0DFh
        cmp al,'U'
        jne usage
skip_blank:
        inc si
        cmp byte ptr es:[si],' '
        je skip_blank
        cmp byte ptr es:[si],13
        jne usage

        call far ptr bdos_detect
        mov dx,offset msg_absent
        jc failed
        push es
        call far ptr bdos_remove
        pop ax
        sub ax,PSP_PARAGRAPHS
        mov es,ax
        mov ah,49h
        int 21h
        mov dx,offset msg_removed
        mov ah,9
        int 21h
        mov ax,4C00h
        int 21h

install:
        mov psp,bx
        call far ptr bdos_detect
        mov dx,offset msg_present
        jnc failed
        mov es,psp
        mov es,es:[P_ENVIRONMENT]
        mov ah,49h
        int 21h
        call far ptr bdos_install
        mov dx,offset msg_installed
        mov ah,9
        int 21h
        mov dx,cs                       ; keep the PSP and the BDOS
        sub dx,psp
        mov ax,3100h
        int 21h

usage:
        mov dx,offset msg_usage
failed:
        mov ah,9
        int 21h
        mov ax,4C01h
        int 21h

msg_installed   db 'CP/M-86 BDOS installed',13,10,'$'
msg_removed     db 'CP/M-86 BDOS removed',13,10,'$'
msg_present     db 'CP/M-86 BDOS already installed',13,10,'$'
msg_absent      db 'CP/M-86 BDOS not installed',13,10,'$'
msg_usage       db 'Usage: CPMBDOS [/U]',13,10
                db 'Installs the CP/M-86 BDOS at INT E0h. /U removes it.',13,10,'$'
psp             dw 0
INIT ends

STACK segment para stack 'STACK'
        dw 128 dup (0)
STACK ends
end start
