; RUNSUB 1 and RUNSUB 2 leave commands in $$$.SUB and set the submit flag, as
; SUBMIT does. RUNSUB FILES and RUNSUB END are two of these commands.
%include "cmd.inc"
SUBMIT_FLAG equ 805h                    ; in the segment of the initial stack
RECORD  equ 128

; A record of $$$.SUB. SUBMIT writes the last command first.
%macro  command 1
        %strlen length %1
%%at:   db length,%1,0,'$'
        times RECORD-($-%%at) db 0
%endmacro

start:  mov al,[82h]
        cmp al,'F'
        je files
        cmp al,'E'
        je last
        cmp al,'1'
        mov si,commands_1
        mov di,commands_2-commands_1
        je submit
        bdos 19,new_fcb
        mov bx,old_fcb
        mov dx,text
        mov cx,RECORD
        call write
        mov si,commands_2
        mov di,commands_end-commands_2
submit: mov bx,sub_fcb
        mov dx,si
        mov cx,di
        call write
        mov ax,ss
        mov es,ax
        mov byte [es:SUBMIT_FLAG],0FFh
        jmp exit

; Write CX bytes at DX to a new file with the FCB at BX.
write:  push cx
        push dx
        push bx
        bdos 19,bx
        pop dx
        push dx
        bdos 22
        pop bx
        pop dx
        pop cx
next:   push cx
        push dx
        push bx
        bdos 26
        pop dx
        push dx
        bdos 21
        pop bx
        pop dx
        pop cx
        add dx,RECORD
        sub cx,RECORD
        jnz next
        bdos 16,bx
        ret

files:  say 'old '
        bdos 17,old_fcb
        call code
        say 'new '
        bdos 17,new_fcb
        call code
        jmp exit

last:   say 'key:'
        bdos 1
        jmp exit

sub_fcb: db 0,'$$$     SUB'
        times 24 db 0
old_fcb: db 0,'OLD     TXT'
        times 24 db 0
new_fcb: db 0,'NEW     TXT'
        times 24 db 0
text:   db 'typed text',13,10
        times RECORD-($-text) db 1Ah

commands_1:
        command 'RUNSUB END'
        command 'CHAIN'
        command '; comment'
        command 'ARGS one B:TWO.*'
commands_2:
        command 'RUNSUB END'
        command 'RUNSUB FILES'
        command 'ERA NEW.TXT'
        command 'RUNSUB FILES'
        command 'REN NEW.TXT=OLD.TXT'
        command 'TYPE OLD.TXT'
commands_end:
program_bytes
