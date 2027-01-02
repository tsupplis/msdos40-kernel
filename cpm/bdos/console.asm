; Character input and output, and the errors shown on the console.
;
; Handler contract: see entry.asm. An error ends the program: it sets a request
; that the entry module acts on when the handler returns.
BDOS_COMPONENT  equ 1
include bdos.inc

BDOS segment word public 'BDOS'
assume cs:BDOS,ds:nothing,es:nothing,ss:nothing

extrn screen_reset:near,screen_write:near,special_key:near

public con_read,con_write,con_direct,con_string,con_line,con_status,bios_call
public console_begin,break_to_key,critical_error,report_select
public report_read_only,report_file_read_only,end_requested,clear_request

msg_error       db CR,LF,'Bdos Err On '
error_drive     db 'A: $'
msg_bad_sector  db 'Bad Sector$'
msg_select      db 'Select$'
msg_file_read_only db 'File '
msg_read_only   db 'R/O$'

pending         db 0                    ; next key: ^C taken by DOS, or the rest of a key
aborting        db 0                    ; end the program after this call

console_begin proc near                 ; a program starts
        mov pending,0
        mov aborting,0
        jmp screen_reset
console_begin endp

; AL = FFh if a key is waiting, else 0. Unlike function 0Bh, IOCTL does not
; act on ^C, which a CP/M program reads as data.
key_waiting proc near
        cmp pending,0
        jne key_ready
        mov ax,4406h
        xor bx,bx
        int 21h
        ret
key_ready:
        mov al,0FFh
        ret
key_waiting endp

; Wait for a key in AL, without echo.
get_key proc near
        xor ax,ax
        xchg al,pending
        or al,al
        jnz got_key
        mov ah,7
        int 21h
        or al,al
        jnz got_key
        mov ah,7                        ; the scan code
        int 21h
        call special_key
        jc get_key
        mov pending,ah
got_key:
        xor ah,ah
        ret
get_key endp

con_write proc near
        mov ah,2
        call screen_write
        xor ax,ax
        ret
con_write endp

con_read proc near
        call get_key
        cmp al,' '
        jae echo_key
        cmp al,CR
        je echo_key
        cmp al,LF
        je echo_key
        cmp al,TAB
        je echo_key
        cmp al,BACKSPACE
        jne read_done
echo_key:
        push ax
        mov dl,al
        call con_write
        pop ax
read_done:
        ret
con_read endp

con_direct proc near
        cmp dl,0FEh
        je direct_status
        ja direct_input
direct_output:
        mov ah,6
        call screen_write
        xor ax,ax
        ret
direct_input:
        call key_waiting
        or al,al
        jz direct_result
        jmp get_key
direct_status:
        call key_waiting
direct_result:
        xor ah,ah
        ret
con_direct endp

con_status proc near
        call key_waiting
        and ax,1
        ret
con_status endp

; One character per call: DOS restarts function 9 from the start of the
; string when break_key returns.
con_string proc near
        mov si,dx
next_char:
        lodsb
        cmp al,'$'
        je string_done
        mov dl,al
        call con_write
        jmp next_char
string_done:
        xor ax,ax
        ret
con_string endp

con_line proc near
        cmp pending,CTRL_C
        je line_break
        mov pending,0                   ; DOS cannot take the rest of a key
        mov ah,10
        int 21h
        xor ax,ax
        ret
line_break:
        jmp end_program
con_line endp

break_to_key proc near                  ; ^C becomes the next key
        mov pending,CTRL_C
        ret
break_to_key endp

; DS:DX = BIOS function byte, CX, DX. Only character devices exist; a null
; drive table and failing transfers stand for the sector functions.
bios_call proc near
        mov bx,dx
        mov al,[bx]
        mov dl,[bx+1]                   ; character, from CL
        cmp al,2
        jb bios_exit                    ; 0, 1 cold and warm start
        je bios_status
        cmp al,3
        je bios_input
        cmp al,4
        je bios_output
        cmp al,7
        ja bios_other
        mov ah,10                       ; 5-7 are DOS 5, 4, 3
        sub ah,al
        int 21h
        xor ah,ah
        ret
bios_exit:
        jmp end_program
bios_status:
        jmp direct_status
bios_input:
        jmp get_key
bios_output:
        cmp dl,0FFh                     ; an input request for DOS function 6
        je output_ff
        jmp direct_output
output_ff:
        jmp con_write
bios_other:
        cmp al,13
        jb bios_ignored
        cmp al,15
        jb bios_fail                    ; 13, 14 read and write a sector
        je list_ready
bios_ignored:
        xor ax,ax
        ret
bios_fail:
        mov ax,1
        ret
list_ready:
        mov ax,0FFh
        ret
bios_call endp

;---------------------------------------------------------------- errors

; INT 24h. As on CP/M, a key continues after a bad sector and ^C ends the
; program. Protected disks and missing drives always end it, by failing the
; DOS call first.
critical_error proc far
        push bx
        push cx
        push dx
        push si
        push di
        push bp
        push ds
        push es
        cld
        cmp aborting,0                  ; the first error has been reported
        jne fail_call
        mov si,offset msg_bad_sector
        test ah,80h
        jz disk_error
        mov al,'?'-'A'                  ; character device
        jmp short report
disk_error:
        and di,0FFh
        jnz not_read_only
        mov si,offset msg_read_only
not_read_only:
        cmp di,1
        jne report
        mov si,offset msg_select
report:
        push si
        call error_prompt
        pop si
        cmp si,offset msg_bad_sector
        jne fail_call
        cmp al,CTRL_C
        je fail_call
        xor al,al                       ; ignore
        jmp short error_done
fail_call:
        mov aborting,1
        mov al,3
error_done:
        pop es
        pop ds
        pop bp
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        iret
critical_error endp

; AL = drive (0 = A), SI = message. Returns the key in AL.
error_prompt proc near
        add al,'A'
        mov error_drive,al
        push cs
        pop ds
        push si
        mov dx,offset msg_error
        call con_string
        pop dx
        call con_string
        call get_key
        mov pending,0                   ; not the rest of an arrow key
        ret
error_prompt endp

; Report an error on drive AL and end the program.
report_select:
        mov si,offset msg_select
        jmp short report_error
report_read_only:
        mov si,offset msg_read_only
        jmp short report_error
report_file_read_only:
        mov si,offset msg_file_read_only
report_error proc near
        cmp aborting,0                  ; the first error has been reported
        jne end_program
        call error_prompt
end_program:
        mov aborting,1
        xor ax,ax
        ret
report_error endp

end_requested proc near                 ; ZF=0 if the program must end
        cmp aborting,0
        ret
end_requested endp

clear_request proc near                 ; DL = 1 if there was a request, else 0
        xor dl,dl
        xchg dl,aborting
        ret
clear_request endp

BDOS ends
end
