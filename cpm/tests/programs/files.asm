; FCB functions, on the current drive.
%include "cmd.inc"
%macro use 1                            ; select an FCB, clear its position
        mov si,%1
        call clear
%endmacro
%macro fcb 1
        mov dx,si
        bdos %1
%endmacro
start:  bdos 26,dma
        bdos 19,wild
        say 'make '
        use f1
        fcb 22
        call code
        mov al,'1'
write3: call fill
        push ax
        fcb 21
        call hex
        pop ax
        inc ax
        cmp al,'4'
        jb write3
        fcb 16
        call code
        newline

        say 'read '
        use f1
        fcb 15
        call code
        mov cx,4
read4:  push cx
        fcb 20
        call hex
        pop cx
        loop read4
        mov al,[dma]
        call hex
        mov al,[si+32]
        call hex
        newline

        say 'random '
        mov word [si+33],1
        mov byte [si+35],0
        fcb 33
        call show
        say 'then '
        fcb 20
        call show
        fcb 20
        call show
        fcb 36
        mov al,[si+33]
        call hex
        newline
        say 'past the end '
        mov word [si+33],9
        fcb 33
        call failed
        newline

        say 'extend '
        mov word [si+33],5
        mov al,'6'
        call fill
        fcb 34
        call hex
        fcb 16
        call code
        use f1
        fcb 35
        mov al,[si+33]
        call hex
        newline

        say 'after close '
        use f1
        fcb 15
        fcb 16
        call code
        fcb 20
        call show
        newline

        say 'big '
        use f2
        fcb 22
        call code
        mov word [count],0
wbig:   mov ax,[count]
        mov [dma],ax
        fcb 21
        or al,al
        jnz big_bad
        inc word [count]
        cmp word [count],300
        jb wbig
        mov al,[si+12]
        call hex
        mov al,[si+32]
        call hex
        fcb 16
        call code
        use f2
        fcb 35
        mov al,[si+34]
        call hex
        mov al,[si+33]
        call hex
        newline
        say 'verify '
        use f2
        fcb 15
        mov word [count],0
rbig:   fcb 20
        or al,al
        jnz big_end
        mov ax,[dma]
        cmp ax,[count]
        jne big_bad
        inc word [count]
        jmp rbig
big_bad: say 'BAD '
big_end: mov al,[count+1]
        call hex
        mov al,[count]
        call hex
        newline
        say 'extent 2 '
        use f2
        mov byte [si+12],2
        fcb 15
        call code
        mov al,[si+12]
        call hex
        fcb 20
        call hex
        mov al,[dma+1]
        call hex
        mov al,[dma]
        call hex
        say 'extent 4 '                 ; 3 may share a directory entry with 2
        use f2
        mov byte [si+12],4
        fcb 15
        call code
        newline

        say 'search '
        bdos 17,wild1
        call entry
        bdos 18
        call code
        newline

        say 'rename '
        bdos 23,rn
        call code
        use f1
        fcb 15
        call code
        use f3
        fcb 15
        call code
        newline

        say 'protect '
        use f3
        or byte [si+9],80h
        fcb 30
        call code
        bdos 17,wild1
        call entry
        use f3
        and byte [si+9],7Fh
        fcb 30
        call code
        bdos 17,wild1
        call entry
        newline

        say 'delete '
        bdos 19,wild
        call code
        bdos 19,wild
        call code
        use f3
        fcb 15
        call code
        newline
        bdos 0,0

clear:  push ax                         ; from the extent to the end
        push ds
        pop es                          ; the BDOS may change ES
        lea di,[si+12]
        mov cx,24
        xor al,al
        cld
        rep stosb
        pop ax
        ret
fill:   push cx
        push ds
        pop es
        mov di,dma
        mov cx,128
        cld
        rep stosb
        pop cx
        ret
show:   call hex                        ; status and data
        mov al,[dma]
        call hex
        ret
failed: or al,al                        ; the error number differs: 1 or 4
        jz hex
        say 'error'
        ret
entry:  call code                       ; directory entry: name, extent, records
        cmp al,4
        jae entry_end
        mov cl,5
        shl al,cl
        xor ah,ah
        add ax,dma+1
        mov si,ax
        mov cx,11
name:   push cx
        lodsb
        test al,80h
        jz plain
        push ax
        mov al,'*'
        call character
        pop ax
        and al,7Fh
plain:  call character
        pop cx
        loop name
        mov al,' '
        call character
        mov al,[si]
        call hex
        mov al,[si+3]
        call hex
entry_end: ret

wild:   db 0,'T?      $$$',0
        times 24 db 0
wild1:  db 0,'T?      $$$',0
        times 24 db 0
f1:     db 0,'TA      $$$'
        times 24 db 0
f2:     db 0,'XBIG    $$$'
        times 24 db 0
f3:     db 0,'TC      $$$'
        times 24 db 0
rn:     db 0,'TA      $$$',0,0,0,0,0,'TC      $$$'
        times 8 db 0
count:  dw 0
dma:    times 128 db 0
program_bytes
