; Free 2 KiB blocks in the allocation map, then protect the drive and write.
%include "../cmd.inc"
start:  bdos 31
        mov di,[es:bx+5]                ; highest block
        inc di
        bdos 27
        xor si,si                       ; free blocks
        mov ch,8
        mov al,[es:bx]
next:   shl al,1
        jc used
        inc si
used:   dec ch
        jnz more
        inc bx
        mov al,[es:bx]
        mov ch,8
more:   dec di
        jnz next
        say 'free '
        mov ax,si
        mov al,ah
        call hex
        mov ax,si
        call hex
        newline
        bdos 28
        bdos 29
        call hex
        bdos 22,new
        say 'WRITTEN'
        jmp exit
new:    db 0,'NEW     $$$'
        times 24 db 0
program_bytes
