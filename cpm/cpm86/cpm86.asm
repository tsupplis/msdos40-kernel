; CPM86 [d:]program [arguments] - run a CP/M-86 CMD program.
;
; Also does the work of the CP/M command processor (CCP) after that: it runs the
; command that a program chains to and the commands that SUBMIT leaves.
;
; Uses the resident BDOS if there is one. Otherwise the copy linked into this
; program serves until it ends. The BDOS is the last segment, so that it can be
; released when the resident one is used. The program is linked to get only the
; memory it needs, which leaves the rest to CP/M-86.
include bdos.inc

CODE segment para public 'CODE'
assume cs:CODE,ds:CODE,es:nothing,ss:nothing

P_TERMINATE     equ 0Ah                 ; far address in the PSP
LINE_SIZE       equ 127
VECTOR_WORDS    equ 512
DOS_LINE_SIZE   equ 126                 ; longest command tail for a DOS program

bdos_segment    dw seg bdos_install

start:
        cld
        push cs
        pop ds
        mov psp,es
        mov si,P_TAIL                   ; copy the command line, ending it with 0
        push es
        pop ds
        push cs
        pop es
        lodsb
        mov cl,al
        xor ch,ch
        mov di,offset line
        rep movsb
        xor al,al
        stosb
        push cs
        pop ds
        call parse_name
        jnc has_name
        mov dx,offset msg_usage
        mov ah,9
        int 21h
        mov ax,4C01h
        int 21h
has_name:
        call far ptr bdos_detect
        jc no_resident
        mov ax,psp                      ; release our copy of the BDOS
        mov es,ax
        mov bx,bdos_segment
        sub bx,ax
        mov ah,4Ah
        int 21h
        jmp short start_up
no_resident:
        mov own_bdos,1
start_up:
        call take_over
        mov cl,BDOS_BEGIN
        int BDOS_INT

run_command:
        mov exit_code,0
        call find_command
        call bx
        jnc next_command
failed:                                 ; DX = message
        mov exit_code,1
        mov cl,BDOS_PRINT
        int BDOS_INT
next_command:
        mov cl,BDOS_FREE_ALL
        int BDOS_INT
        cmp chained,0
        mov chained,0
        jne have_line
        call read_submit
        jc finish
have_line:
        mov tail,offset line
        call first_argument
        or al,al
        jz next_command
        cmp al,';'                      ; comment
        je next_command
        call parse_name
        jnc run_command
        cmp program_fcb+1,' '
        jne unknown
        mov dl,program_fcb              ; only a drive
        dec dl
        js unknown
        mov ah,0Eh
        int 21h
        mov ah,19h
        int 21h
        cmp al,dl                       ; DOS ignores a missing drive
        je next_command
unknown:
        mov dx,offset msg_not_found
        jmp failed
finish:
        mov al,exit_code
        mov ah,4Ch                      ; continues at clean_up
        int 21h

; Install our BDOS if needed and turn off ^C checks outside the console
; functions. Undo this at the DOS terminate address, because a CP/M program may
; also end through DOS. Every interrupt vector is restored there: debuggers and
; clock programs leave theirs set, which is harmless only on CP/M.
take_over proc near
        xor si,si
        mov di,offset vectors
        push ds
        pop es
        push ds
        mov ds,si
        mov cx,VECTOR_WORDS
        rep movsw
        pop ds
        mov ax,3300h
        int 21h
        mov old_break,dl
        xor dl,dl
        mov ax,3301h
        int 21h
        mov es,psp
        mov ax,es:[P_TERMINATE]
        mov parent,ax
        mov ax,es:[P_TERMINATE+2]
        mov parent+2,ax
        mov word ptr es:[P_TERMINATE],offset clean_up
        mov word ptr es:[P_TERMINATE+2],cs
        cmp own_bdos,0
        je installed
        call far ptr bdos_install
installed:
        ret
take_over endp

; DOS comes here after ending the process, on the parent's stack. The memory
; is free but still intact. Every register belongs to the parent.
clean_up:
        pushf
        push ax
        push bx
        push cx
        push dx
        push si
        push di
        push ds
        push es
        push cs
        pop ds
        mov dl,old_break
        mov ax,3301h
        int 21h
        mov si,offset vectors
        xor di,di
        mov es,di
        mov cx,VECTOR_WORDS
        cld
        cli
        rep movsw
        sti
        pop es
        pop ds
        pop di
        pop si
        pop dx
        pop cx
        pop bx
        pop ax
        popf
        jmp dword ptr cs:parent

; Parse the program name in the command line and leave TAIL at the rest of it.
; CF=1 if there is no name or it has a type other than CMD.
parse_name proc near
        push cs
        pop es
        mov si,offset line              ; CP/M command lines are upper case
fold_next:
        lodsb
        cmp al,'a'
        jb not_lower
        cmp al,'z'
        ja not_lower
        and byte ptr [si-1],0DFh
not_lower:
        or al,al
        jnz fold_next
        mov di,offset program_fcb
        mov cx,FCB_BYTES/2
        xor ax,ax
        rep stosw
        mov si,offset line
        mov di,offset program_fcb
        mov ax,2901h
        int 21h
        mov tail,si
        or al,al
        jnz bad_name                    ; wildcard or invalid drive
        cmp program_fcb+1,' '
        je bad_name
        mov di,offset program_fcb+F_TYPE
        cmp byte ptr [di],' '
        jne check_type
        mov si,offset command_type
        mov cx,3
        rep movsb
        clc
        ret
check_type:
        mov si,offset command_type
        mov cx,3
        repe cmpsb
        je name_done
bad_name:
        stc
name_done:
        ret
parse_name endp

; AX = base page. Set the default FCBs and the command tail, which keeps one
; leading blank as on CP/M-86.
fill_base_page proc near
        mov es,ax
        mov di,BP_FCB1
        mov cx,(BP_TAIL-BP_FCB1)/2
        xor ax,ax
        rep stosw
        mov si,tail
        mov di,BP_FCB1
        mov ax,2901h
        int 21h
        mov di,BP_FCB2
        mov ax,2901h
        int 21h
        call first_argument
        mov di,BP_TAIL+1
        or al,al
        jz tail_done
        mov byte ptr es:[di],' '
        inc di
copy_tail:
        stosb
        lodsb
        or al,al
        jnz copy_tail
tail_done:
        stosb                           ; AL=0
        mov ax,di
        sub ax,BP_TAIL+2
        mov es:[BP_TAIL],al
        ret
fill_base_page endp

; AL = first character of the command tail that is not blank, SI = the next one.
first_argument proc near
        mov si,tail
skip_blanks:
        lodsb
        cmp al,' '
        je skip_blanks
        cmp al,9
        je skip_blanks
        ret
first_argument endp

;---------------------------------------------------------------- commands

; BX = routine for the command in PROGRAM_FCB. A routine returns CF=1 and
; DX=message if the command failed.
find_command proc near
        mov bx,offset run_program
        cmp program_fcb,0
        jne command_found               ; a drive: not a built-in command
        push cs
        pop es
        mov si,offset built_in
next_built_in:
        mov di,offset program_fcb+1
        mov cx,NAME_SIZE
        repe cmpsb
        je is_built_in
        add si,cx
        add si,2
        cmp si,offset built_in_end
        jb next_built_in
        ret
is_built_in:
        mov bx,[si]
command_found:
        ret
find_command endp

run_program proc near
        mov dx,offset program_fcb
        mov cl,BDOS_OPEN
        int BDOS_INT
        mov dx,offset msg_not_found
        cmp al,0FFh
        je run_failed
        mov dx,offset program_fcb
        mov cl,BDOS_LOAD
        int BDOS_INT
        mov dx,offset msg_cannot_load
        cmp ax,-1
        je run_failed
        push ax
        call fill_base_page
        mov dl,user
        mov cl,BDOS_USER
        int BDOS_INT
        pop dx
        mov cl,BDOS_RUN
        int BDOS_INT
        push ax
        or ah,ah
        jz no_submit
        mov submit,1
        mov cl,BDOS_DRIVE
        int BDOS_INT
        add al,'A'
        mov submit_file,al
no_submit:
        pop ax
        cmp al,RUN_CHAIN
        jne program_done
        mov chained,1
        call read_chain
program_done:
        clc
        ret
run_failed:
        stc
        ret
run_program endp

; DOS has no list of system files only, so DIRS is DIR.
list_system_files:
        mov byte ptr program_fcb+4,' '
        jmp short run_dos_command
; ERA is DEL on DOS.
erase_files:
        mov word ptr program_fcb+1,'ED'
        mov byte ptr program_fcb+3,'L'
; Let COMMAND.COM run the command in PROGRAM_FCB with its tail.
run_dos_command proc near
        push cs
        pop es
        mov si,offset program_fcb+1
        mov di,offset dos_command
        mov cx,NAME_SIZE-1
        rep movsb
        mov si,tail
copy_arguments:
        lodsb
        stosb
        or al,al
        jnz copy_arguments
        dec di
        mov byte ptr [di],13
        sub di,offset dos_line+1
        mov dx,offset msg_invalid
        cmp di,DOS_LINE_SIZE
        ja dos_failed
        mov ax,di
        mov dos_line,al
        mov es,psp
        mov es,es:[P_ENVIRONMENT]
        xor di,di
        mov dx,offset msg_no_command
next_variable:
        cmp byte ptr es:[di],0
        je dos_failed
        mov si,offset comspec
        mov cx,COMSPEC_SIZE
        repe cmpsb
        je have_comspec
        dec di                          ; the character that differs
        xor al,al
        mov cx,-1
        repne scasb
        jmp next_variable
have_comspec:
        push es
        pop ds
        mov dx,di
        push cs
        pop es
        mov bx,offset exec_block
        mov ax,4B00h
        int 21h                         ; keeps SS:SP since DOS 3
        push cs
        pop ds
        mov dx,offset msg_no_command
        ret
dos_failed:
        stc
        ret
run_dos_command endp

; REN new=old. Not for COMMAND.COM, which takes the names in the other order.
rename_file proc near
        push cs
        pop es
        mov si,tail
        mov di,offset program_fcb+F_NEW_NAME
        mov ax,2901h
        int 21h
        mov bl,al
        mov di,offset program_fcb
        mov ax,2901h
        int 21h
        mov dx,offset msg_invalid
        or al,bl
        jnz rename_failed               ; wildcard or invalid drive
        cmp program_fcb+F_NEW_NAME+1,' '
        je rename_failed
        cmp program_fcb+1,' '
        je rename_failed
        mov al,program_fcb+F_NEW_NAME
        or al,al
        jz have_drive
        xchg al,program_fcb
        or al,al
        jz have_drive
        cmp al,program_fcb
        jne rename_failed               ; two drives
have_drive:
        mov dx,offset program_fcb
        mov cl,BDOS_RENAME
        int BDOS_INT
        mov dx,offset msg_not_renamed
        cmp al,0FFh
        je rename_failed
        clc
        ret
rename_failed:
        stc
        ret
rename_file endp

; USER n: the user number that the next programs start with.
set_user proc near
        call first_argument
        mov dl,0
next_digit:
        sub al,'0'
        cmp al,10
        jae user_failed
        xchg al,dl
        mov ah,10
        mul ah
        add dl,al
        cmp dl,USERS
        jae user_failed
        lodsb
        or al,al
        jz number_done
        cmp al,' '
        jne next_digit
number_done:
        mov user,dl
        clc
        ret
user_failed:
        mov dx,offset msg_invalid
        stc
        ret
set_user endp

;---------------------------------------------------------------- next command line

; Copy the next command line from the DMA buffer of the program that ended.
read_chain proc near
        mov cl,BDOS_GET_DMA
        int BDOS_INT
        mov si,bx
        mov ax,es
        push cs
        pop es
        push ds
        mov ds,ax
        mov di,offset line
        mov cx,LINE_SIZE
copy_line:
        lodsb
        cmp al,13
        je line_done
        or al,al
        je line_done
        stosb
        loop copy_line
line_done:
        xor al,al
        stosb
        pop ds
        ret
read_chain endp

; Take the last record of the submit file, which holds the next command: length,
; text. Show it after a prompt. CF=1 if there is none or ^C was pressed. The
; file is then deleted. A program may also delete it to end the run.
read_submit proc near
        cmp submit,0
        je no_command
        mov dx,offset submit_file
        mov ax,3D02h
        int 21h
        jc end_submit
        mov bx,ax
        call seek_last_record
        mov dx,offset submit_record
        mov cx,RECORD_BYTES
        mov ah,3Fh
        int 21h
        cmp ax,cx
        jne close_submit                ; CF=1: the file is empty
        call seek_last_record
        xor cx,cx                       ; truncate the file here
        mov ah,40h
        int 21h
        jnc close_submit
        mov exit_code,1                 ; reported by INT 24h
close_submit:
        pushf
        mov ah,3Eh
        int 21h
        popf
        jc end_submit
        mov bl,submit_record
        and bx,LINE_SIZE
        mov line[bx],0
        mov cl,BDOS_DRIVE
        int BDOS_INT
        add al,'A'
        mov prompt_drive,al
        mov si,offset prompt
        call show
        mov si,offset line
        call show
        mov si,offset line_end
        call show
        mov dl,0FFh
        mov cl,BDOS_DIRECT
        int BDOS_INT
        cmp al,CTRL_C
        je end_submit
        clc
        ret
end_submit:
        mov submit,0
        mov dx,offset submit_file
        mov ah,41h
        int 21h
no_command:
        stc
        ret
read_submit endp

seek_last_record proc near              ; BX = handle
        mov cx,-1
        mov dx,-RECORD_BYTES
        mov ax,4202h
        int 21h
        ret
seek_last_record endp

show proc near                          ; SI = string that ends with 0
        lodsb
        or al,al
        jz shown
        mov dl,al
        mov cl,BDOS_WRITE
        int BDOS_INT
        jmp show
shown:
        ret
show endp

msg_usage       db 'Usage: CPM86 [d:]program [arguments]',13,10
                db 'Runs a CP/M-86 .CMD program from the current directory.',13,10,'$'
msg_not_found   db 'Program not found',13,10,'$'
msg_cannot_load db 'Cannot load program',13,10,'$'
msg_invalid     db 'Invalid command',13,10,'$'
msg_not_renamed db 'Cannot rename',13,10,'$'
msg_no_command  db 'Cannot run COMMAND.COM',13,10,'$'
command_type    db 'CMD'

; Commands of the CCP
NAME_SIZE       equ 5                   ; with a blank
built_in        db 'DIR  '
                dw run_dos_command
                db 'DIRS '
                dw list_system_files
                db 'TYPE '
                dw run_dos_command
                db 'ERA  '
                dw erase_files
                db 'REN  '
                dw rename_file
                db 'USER '
                dw set_user
built_in_end    label byte
USERS           equ 16

comspec         db 'COMSPEC='
COMSPEC_SIZE    equ $-comspec
exec_block      dw 0                    ; the same environment
                dw dos_line,CODE,program_fcb,CODE,program_fcb,CODE
dos_line        db 0,'/C '
dos_command     db NAME_SIZE-1+LINE_SIZE+1 dup (0)

prompt          db 13,10
prompt_drive    db 'A>',0
line_end        db 13,10,0
submit_file     db 'A:$$$.SUB',0

psp             dw 0
parent          dw 0,0
tail            dw 0
old_break       db 0
own_bdos        db 0
exit_code       db 0                    ; 1 if the last command failed
chained         db 0                    ; LINE holds the command to chain to
submit          db 0                    ; commands come from the submit file
user            db 0
program_fcb     db FCB_BYTES dup (0)
submit_record   db 0                    ; length, then the text in LINE
line            db LINE_SIZE+1 dup (0)
even
vectors         dw VECTOR_WORDS dup (0)
CODE ends

STACK segment para stack 'STACK'
        dw 256 dup (0)
STACK ends
end start
