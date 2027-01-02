; Files that CP/M could not have written, and multi-extent files.
%include "../cmd.inc"
%macro open 1
        mov si,%1
        bdos 15,si
%endmacro
start:  bdos 26,dma
        say 'short file '
        open part
        call code
        bdos 20,si
        call hex
        bdos 20,si
        call hex
        mov al,[dma+71]
        call hex
        mov al,[dma+72]
        call hex
        mov al,[dma+127]
        call hex
        bdos 20,si
        call hex
        bdos 35,si
        mov al,[si+33]
        call hex
        newline
        say 'extents '
        bdos 17,every
        call entries
        say 'empty '
        bdos 17,empty
        call entries
        newline
        say 'blocks '                   ; STAT rejects a block used twice
        bdos 17,all
blocks: cmp al,4
        jae counted
        mov si,dma+16
        mov cx,8
block:  lodsw
        or ax,ax
        jz unused
        mov di,ax
        inc byte [di+usage]
        cmp byte [di+usage],1
        je unused
        inc byte [twice]
unused: loop block
        bdos 18
        jmp blocks
counted: mov al,[twice]
        call hex
        newline
        say 'make extent 1 '
        mov si,big1
        bdos 22,si
        call code
        mov al,[si+12]
        call hex
        bdos 35,si
        mov al,[si+34]
        call hex
        mov al,[si+33]
        call hex
        newline
        say 'protected file '
        open prot
        call code
        bdos 20,si
        call hex
        bdos 21,si
        say 'WRITTEN'
        jmp exit
entries: call code
        cmp al,4
        jae done
        mov al,[dma+12]
        call hex
        mov al,[dma+15]
        call hex
        bdos 18
        jmp entries
done:   ret
all:    db 0,'???????????','?'
        times 23 db 0
twice:  db 0
part:   db 0,'PART    TXT'
        times 24 db 0
every:  db 0,'BIG     DAT?'
        times 23 db 0
empty:  db 0,'EMPTY   TXT?'
        times 23 db 0
big1:   db 0,'BIG     DAT',1
        times 23 db 0
prot:   db 0,'PROT    TXT'
        times 24 db 0
dma:    times 128 db 0
usage:  times 4096 db 0
program_bytes
