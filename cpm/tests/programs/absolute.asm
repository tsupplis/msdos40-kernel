; Absolute memory: functions 54 and 56, and freeing either end of a block.
; Only status codes and relations are printed.
%include "cmd.inc"
%macro at 2                             ; set M to paragraphs %1 of free memory
        mov ax,[all]
        add ax,%1
        mov [m],ax
        mov word [m+2],%2
        mov byte [m+4],0
%endmacro
%macro memory 1
        bdos %1,m
        call hex
%endmacro
start:  bdos 53,all
        say 'at the start '
        at 0,100h
        memory 56
        call moved
        memory 57
        say 'inside '
        at 200h,100h
        memory 56
        call moved
        say 'taken '
        memory 56
        at 2FFh,100h
        memory 56
        say 'free '
        at 200h,100h
        memory 57
        memory 57
        newline
        say 'largest at '
        at 200h,0FFFFh
        memory 54
        call moved
        mov ax,[all+2]
        sub ax,[m+2]
        cmp ax,200h
        je short1
        say 'LENGTH '
short1: at 200h,10h
        memory 54
        mov al,[m+2]
        call hex
        say 'not free '
        mov word [m],40h
        memory 54
        memory 56
        say 'no length '
        at 0,0
        memory 54
        memory 56
        newline
        say 'ends '                     ; free the start, the end, the middle
        at 0,400h
        memory 56
        mov es,[m]
        mov word [es:1000h],1234h       ; paragraph 100h
        at 0,100h
        memory 57
        mov ax,[all]
        add ax,100h
        mov es,ax
        cmp word [es:0],1234h
        je kept
        say 'CHANGED '
kept:   at 0,0F0h                       ; DOS needs a paragraph of the freed space
        memory 56
        at 380h,80h
        memory 57
        at 200h,80h
        memory 57
        at 100h,280h
        memory 57
        at 0,0F0h
        memory 57
        mov word [after+2],0FFFFh
        bdos 53,after
        mov ax,[after+2]
        cmp ax,[all+2]
        je same
        say 'LOST'
same:   newline
        jmp exit

moved:  mov ax,[m]                      ; the address must stay as requested
        sub ax,[all]
        mov al,ah
        jmp hex

all:    dw 0,0FFFFh
        db 0
after:  dw 0,0FFFFh
        db 0
m:      dw 0,0
        db 0
program_bytes
