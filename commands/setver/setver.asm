; Session-wide reported DOS version. No resident code or disk configuration.
code segment para public 'CODE'
assume cs:code,ds:code
org 100h
include setver.inc

start:
        cld
        mov sp,offset stack_top
        ; SI and DI delimit the PSP command tail, with DI one past its end.
        xor cx,cx
        mov cl,ds:[80h]
        mov si,81h
        mov di,si
        add di,cx
trim_end:
        cmp di,si
        jne trim_character
        jmp inspect
trim_character:
        mov al,[di-1]
        cmp al,' '
        je drop_last
        cmp al,9
        jne trim_start
drop_last:
        dec di
        jmp trim_end
trim_start:
        lodsb
        cmp al,' '
        je trim_start
        cmp al,9
        je trim_start
        dec si
        mov byte ptr [di],0

        cmp byte ptr [si],'/'
        jne version_arg
        cmp word ptr [si],'?/'
        jne default_arg
        cmp byte ptr [si+2],0
        jne invalid
        ; Release unused paragraphs so the help launcher can EXEC HELP.EXE.
        mov bx,(stack_top-start+100h+15)/16
        mov ah,4ah
        int 21h
        mov ax,offset topic
        push ax
        call _show_help          ; exits with the help status

default_arg:
        mov bx,offset def_name
next_letter:
        inc si
        mov al,[si]
        and al,0dfh
        cmp al,[bx]
        jne invalid
        inc bx
        cmp byte ptr [bx],0
        jne next_letter
        cmp byte ptr [si+1],0
        jne invalid
        xor dx,dx               ; /DEF clears the kernel override
        jmp short change

invalid:
        mov dx,offset syntax
        mov cx,syntax_len
        jmp error

; Build the DOS version word in BX (BL = major, BH = decimal hundredths).
version_arg:
        xor bx,bx
major_digit:
        lodsb
        sub al,'0'
        cmp al,9
        ja invalid
        xor ah,ah
        xchg ax,bx              ; AX = previous major, BX = new digit
        mov cx,10
        mul cx
        add bx,ax
        cmp bx,255
        ja invalid
        cmp byte ptr [si],'.'
        jne major_digit
        or bl,bl
        jz invalid
        inc si
        lodsb
        sub al,'0'
        cmp al,9
        ja invalid
        mov cl,10               ; a single minor digit is the tens place
        mul cl
        mov bh,al
        lodsb
        or al,al
        jz parsed
        sub al,'0'
        cmp al,9
        ja invalid
        add bh,al
        cmp byte ptr [si],0
        jne invalid
parsed:
        mov dx,bx

; Probe before setting. The query returns the previous override in DX.
change:
        push dx
        call query
        pop dx
        mov cx,SV_SET
        call service
        jmp short success

inspect:
        call query
        or dx,dx
        jnz show_override
        mov ah,30h              ; native reporting when the override is zero
        int 21h
        mov dx,offset native
        jmp short show
show_override:
        mov ax,dx
        mov dx,offset active

; AX has the DOS version. Print the major without padding and two minor digits.
show:
        push ax
        mov ah,9
        int 21h
        pop ax
        push ax
        xor ah,ah
        mov bl,10
        div bl
        push ax
        or al,al
        jz ones
        xor ah,ah
        div bl
        or al,al
        jz tens
        call digit
tens:
        mov al,ah
        call digit
ones:
        pop ax
        mov al,ah
        call digit
        mov dl,'.'
        mov ah,2
        int 21h
        pop ax
        mov al,ah
        xor ah,ah
        div bl
        call digit
        mov al,ah
        call digit
        mov dx,offset newline
        mov ah,9
        int 21h
success:
        mov ax,4c00h
        int 21h

; Emit one decimal digit from AL, preserving AX for the next digit.
digit:
        push ax
        mov dl,al
        add dl,'0'
        mov ah,2
        int 21h
        pop ax
        ret

; INT 2Fh returns the reply signature in BX and the version word in DX.
query:
        mov cx,SV_QUERY
service:
        mov ax,SV_FUNCTION
        mov bx,SV_REQUEST
        int 2fh
        cmp bx,SV_BAD_VERSION
        je out_of_range
        cmp bx,SV_REPLY
        jne unsupported
        ret

out_of_range:
        mov dx,offset limits
        mov cx,limits_len
        jmp short error
unsupported:
        mov dx,offset unavailable
        mov cx,unavailable_len
error:
        mov bx,2
        mov ah,40h
        int 21h
        mov ax,4c01h
        int 21h

def_name db 'DEF',0
topic db 'SETVER',0
native db 'Default DOS version: $'
active db 'Session DOS version: $'
newline db 13,10,'$'
syntax db 'Usage: SETVER [major.minor | /DEF | /?]',13,10
syntax_len equ $-syntax
limits db 'SETVER: Version must be from 2.00 through 4.00.',13,10
limits_len equ $-limits
unavailable db 'SETVER: Session version service unavailable.',13,10
unavailable_len equ $-unavailable

CR equ 13
LF equ 10
include showhelp.inc

        db 256 dup (0)             ; reserve the stack in the loaded COM image
stack_top label byte
code ends
end start
