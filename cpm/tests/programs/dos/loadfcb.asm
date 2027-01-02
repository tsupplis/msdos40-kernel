; Function 59 leaves no file open, and does not touch drive A when the file is
; missing. B is the current drive.
%include "../cmd.inc"
start:  call references
        mov [before],ax
        bdos 59,program
        inc ax
        jz exit
        call references
        sub ax,[before]
        push ax
        say 'left open '
        pop ax
        call hex
        call swap_vector
        bdos 59,missing
        call swap_vector
        push ax
        say 'missing '
        pop ax
        call hex
        mov al,ah
        call hex
        say 'drive A calls '
        mov al,[calls]
        call hex
        jmp exit

; AX = references to all files that DOS opened through FCBs.
references:
        mov ah,52h
        int 21h
        les bx,[es:bx+1Ah]              ; the FCB file table
        mov cx,[es:bx+4]
        add bx,6
        xor ax,ax
.next:  add ax,[es:bx]
        add bx,3Bh                      ; entry size in DOS 4
        loop .next
        ret

; Exchange the INT 13h vector and HOOK. Preserves AX.
swap_vector:
        push ax
        xor ax,ax
        mov es,ax
        cli
        mov ax,[hook]
        xchg ax,[es:4Ch]
        mov [hook],ax
        mov ax,[hook+2]
        or ax,ax
        jnz .known
        mov ax,cs
.known: xchg ax,[es:4Eh]
        mov [hook+2],ax
        sti
        pop ax
        ret
count:  or dl,dl
        jnz .pass
        inc byte [cs:calls]
.pass:  jmp far [cs:hook]
hook:   dw count,0
before: dw 0
calls:  db 0
program: db 0,'WHOAMI  CMD'
        times 24 db 0
missing: db 0,'NOTHERE CMD'
        times 24 db 0
program_bytes
