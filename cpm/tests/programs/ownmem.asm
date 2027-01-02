; Free the program's own image, then allocate a block and free everything.
%include "cmd.inc"
start:  mov ax,cs
        mov [image],ax
        bdos 53,before
        say 'free own '
        bdos 57,image
        call hex
        bdos 55,block
        call hex
        bdos 57,rest
        call hex
        bdos 53,after
        mov ax,[after+2]
        cmp ax,[before+2]
        jb lost
        say 'all free'
        jmp exit
lost:   say 'still allocated'
        jmp exit
image:  dw 0,(program_end+15)/16+16
        db 0
before: dw 0,0FFFFh
        db 0
after:  dw 0,0FFFFh
        db 0
block:  dw 0,1000h
        db 0
rest:   dw 0,0
        db 0FFh
program_bytes
