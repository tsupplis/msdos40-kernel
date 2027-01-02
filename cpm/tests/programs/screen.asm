; Screen codes of the IBM PC console. Each scene ends with a label and waits
; for a key. The harness compares characters, attributes and cursor.
%include "cmd.inc"
%define ESC 27
%define at(row,column) ESC,'Y',32+row,32+column

%macro scene 1                          ; the cursor stays where the scene left it
        say ESC,'j',at(21,20),'scene ',%1,ESC,'k'
        call key
%endmacro

start:  ; cursor movement and its limits
        say ESC,'E',ESC,'m','home',at(5,10),'at',ESC,'A','up',ESC,'B','down'
        say ESC,'C',ESC,'C','right',ESC,'D',ESC,'D','l'
        say at(3,79),ESC,'C','RN'       ; no movement past column 79, then wrap
        say at(23,5),ESC,'B','B',ESC,'j'
        say ESC,'H',ESC,'A',ESC,'D','H',ESC,'k','back'
        say ESC,'w',at(90,90),'X',ESC,'v'
        say ESC,'Y',1,1,'Y',at(2,0),ESC,'I','I'
        scene '1'

        ; erase, insert, delete on a full screen
        say ESC,'E',ESC,'w'
        mov bl,0
row:    mov bh,80
column: mov dl,'a'
        add dl,bl
        push bx
        bdos 6
        pop bx
        dec bh
        jnz column
        push bx
        newline
        pop bx
        inc bl
        cmp bl,23
        jb row
        say at(20,40),ESC,'J',at(2,10),ESC,'K',at(3,10),ESC,'l','_'
        say at(15,10),ESC,'o',at(16,0),ESC,'o',at(6,7),ESC,'L','_',at(9,3),ESC,'M','_'
        say at(12,5),'123',at(12,5),ESC,'N',at(13,79),ESC,'N',at(14,0),'1',at(14,0),ESC,'N'
        say at(23,0),'gone',ESC,'L',ESC,'H',ESC,'I',ESC,'v'
        scene '2'

        ; attributes
        say ESC,'E',ESC,'p','reverse',ESC,'q','normal',ESC,'r','bright',ESC,'u','normal'
        say ESC,'s','blink',ESC,'t','normal',13,10
        say ESC,'b',4,'red',ESC,'c',1,'on blue',ESC,'p','reverse',ESC,'r','bright'
        say ESC,'q','end',ESC,'b',7,ESC,'c',0,'normal',13,10
        say ESC,'p','0123456789',13,'01',ESC,'q','23',ESC,'N',13,10
        say ESC,'p','0123456789',8,8,ESC,'K',13,10,'line',ESC,'L',ESC,'q'
        scene '3'

        ; scrolling, wrapping, control characters, parameters
        say ESC,'E',8,'top',at(22,0),'bottom',10,'next',10,'last',13,10
        mov cx,90
        call digits
        say 13,10,ESC,'w'
        mov cx,90
        call digits
        say ESC,'v',13,10,8,8,'<',13,10,'a',9,'tab',13,10
        bdos 6,1
        bdos 6,9
        bdos 2,ESC
        bdos 2,'Z'
        say ESC,ESC,'x',13,10
        say ESC,'f',1,1,'aux ',ESC,'/',0,0,'palette ',ESC,':',3Bh,'AB',0,'key '
        say ESC,':',3Bh,0,'done',ESC,'n'
        scene '4'

        ; 40 columns
        say ESC,'a',1,'forty'
        mov cx,50
        call digits
        scene '5'
        say ESC,'y'                     ; the monochrome screen is not captured
        xor ax,ax
        mov es,ax
        mov al,[es:449h]                ; the BIOS video mode
        push ax
        say ESC,'x',ESC,'m','eighty '
        pop ax
        call hex
        scene '6'
        say ESC,'E'
        jmp exit

; Print CX digits.
digits: xor bl,bl
digit1: mov dl,bl
        add dl,'0'
        push bx
        push cx
        bdos 2
        pop cx
        pop bx
        inc bl
        cmp bl,10
        jb digit2
        xor bl,bl
digit2: loop digit1
        ret

key:    bdos 6,0FFh
        or al,al
        jz key
        ret
program_bytes
