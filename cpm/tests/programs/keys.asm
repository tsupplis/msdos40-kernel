; Console input. The harness types each answer after the text before it.
%include "cmd.inc"
start:  say 'read:'
        bdos 1
        push ax
        newline
        pop ax
        call hex
        newline
        say 'line:'
        bdos 10,buffer
        newline
        mov al,[buffer+1]
        call hex
        mov bl,[buffer+1]
        xor bh,bh
        mov byte [bx+buffer+2],'$'
        bdos 9,buffer+2
        newline
        say 'poll:'
wait1:  bdos 11
        or al,al
        jz wait1
        call hex
        bdos 1                          ; function 6 would not see this key on CP/M
        call hex
        newline
        say 'break1:'                   ; ^C is data for functions 6, 11 and 1
wait2:  bdos 6,0FFh
        or al,al
        jz wait2
        call hex
        newline
        say 'break2:'
wait3:  bdos 11
        or al,al
        jz wait3
        bdos 1
        call hex
        newline
        say 'end:'                      ; but ends the program in function 10
        bdos 10,buffer
        say 'NOT ENDED'
        jmp exit
buffer: db 20,0
        times 21 db 0
program_bytes
