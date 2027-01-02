; Function 40 after a short last record must not show what the disk held there.
%include "../cmd.inc"
%macro dos 1
        mov ah,%1
        int 21h
%endmacro
start:  mov dx,path
        xor cx,cx
        dos 3Ch
        mov bx,ax
        mov dx,buffer
        mov cx,256
        dos 40h
        mov ax,4200h
        xor cx,cx
        mov dx,200
        int 21h
        xor cx,cx
        dos 40h
        dos 3Eh
        bdos 15,fcb
        bdos 26,buffer
        mov word [fcb+33],3
        bdos 40,fcb
        call hex
        mov word [fcb+33],1
        bdos 33,fcb
        call hex
        mov al,[buffer+71]
        call hex
        mov al,[buffer+72]
        call hex
        mov al,[buffer+127]
        call hex
        bdos 16,fcb
        bdos 19,fcb
        jmp exit
path:   db 'GAPZERO.TMP',0
fcb:    db 0,'GAPZERO TMP'
        times 24 db 0
buffer: times 256 db 'Z'
program_bytes
