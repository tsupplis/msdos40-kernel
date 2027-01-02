; Date, console width and drives from the system data area.
%include "../cmd.inc"
start:  bdos 49
        mov ah,[es:bx+40h]
        mov byte [es:bx+28h],'$'        ; end the clock text after the date
        push ax
        push ds
        mov dx,bx
        add dx,20h
        push es
        pop ds
        bdos 9
        pop ds
        say ' width '
        pop ax
        mov al,ah
        call hex
        say 'drives '
        call drives
        bdos 14,0                       ; only the current drive changes
        call drives
        jmp exit
drives: bdos 49
        mov al,[es:bx+4]
        call hex
        mov al,[es:bx+17h]
        jmp hex
program_bytes
