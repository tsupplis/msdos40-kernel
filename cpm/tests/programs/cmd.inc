; Frame of a CP/M-86 test program in the 8080 model: one group, base page
; first. Output goes through the BDOS under test.
;
; The programs print results that do not depend on the disk or memory layout.
; Directory codes 0-3 are printed as 00.
cpu 8086

section header start=0
        db 1                            ; code group
        dw (program_end+15)/16
        dw 0
        dw (program_end+15)/16+16       ; minimum, with room for .bss
        dw (program_end+15)/16+16
        times 128-($-$$) db 0

section .text start=128 vstart=0
        times 256 db 0

%macro bdos 1-2
%if %0 = 2
        mov dx,%2
%endif
        mov cl,%1
        int 0E0h
%endmacro

%macro say 1+
        jmp short %%over
%%text: db %1,'$'
%%over: bdos 9,%%text
%endmacro

%macro newline 0
        say 13,10
%endmacro

        jmp start

; Print AL in hexadecimal and a blank. Preserves all registers.
hex:    push ax
        push bx
        push cx
        push dx
        push ax
        mov cl,4
        shr al,cl
        call digit
        pop ax
        and al,15
        call digit
        mov al,' '
        call character
        pop dx
        pop cx
        pop bx
        pop ax
        ret
digit:  add al,'0'
        cmp al,'9'
        jbe character
        add al,7
character:
        mov dl,al
        bdos 2
        ret

; Print a directory code. Preserves all registers.
code:   cmp al,4
        jae hex
        push ax
        xor al,al
        call hex
        pop ax
        ret

exit:   bdos 0,0

%macro program_bytes 0
        align 16,db 0
program_end equ $-$$
%endmacro
