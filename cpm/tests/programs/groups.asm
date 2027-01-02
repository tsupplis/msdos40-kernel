; Separate code, data, extra and stack groups, the data group larger in memory
; than in the file.
cpu 8086
%macro group 4
        db %1
        dw %2,0,%3,%4
%endmacro
section header start=0
        group 1,CODE_P,CODE_P,0
        group 2,DATA_P,DATA_P,DATA_P+30h
        group 3,EXTRA_P,EXTRA_P,0
        group 4,0,20h,0
        times 128-($-$$) db 0

section .text start=128 vstart=0
start:  mov [entry_es],es               ; the BDOS may change ES
        mov dx,intro
        call print
        mov si,0                        ; the first five base page entries
        mov cx,5
each:   push cx
        mov al,[si+2]
        call hex
        mov al,[si+1]
        call hex
        mov al,[si]
        call hex
        mov al,[si+5]
        call hex
        mov ax,[si+3]
        or ax,ax
        mov al,0
        jz nobase
        inc ax
        mov al,1
nobase: call hex
        mov dx,crlf
        call print
        add si,6
        pop cx
        loop each
        mov ax,ds
        cmp ax,[9]
        jne bad
        mov es,[entry_es]
        mov ax,es
        cmp ax,[15]
        jne bad
        mov ax,cs
        cmp ax,[3]
        jne bad
        cmp word [es:0],4558h
        jne bad
        mov dx,good
        jmp short last
bad:    mov dx,wrong
last:   call print
        retf
print:  mov cl,9
        int 0E0h
        ret
hex:    push ax
        mov cl,4
        shr al,cl
        call digit
        pop ax
        and al,15
        call digit
        mov al,' '
        jmp short out1
digit:  add al,'0'
        cmp al,'9'
        jbe out1
        add al,7
out1:   push si
        mov dl,al
        mov cl,2
        int 0E0h
        pop si
        ret
        align 16,db 0
CODE_P  equ ($-$$)/16
code_bytes equ $-$$

section .data follows=.text vstart=0
        times 256 db 0
intro:  db 'groups',13,10,'$'
crlf:   db 13,10,'$'
good:   db 'good$'
wrong:  db 'bad$'
entry_es: dw 0
        align 16,db 0
DATA_P  equ ($-$$)/16

section .extra follows=.data vstart=0 progbits
        db 'XE'
        align 16,db 0
EXTRA_P equ ($-$$)/16
