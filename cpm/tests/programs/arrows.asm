; Special keys. The harness types each answer after the text before it.
%include "cmd.inc"
start:  say 'keys:'                     ; function 6, until q
        mov di,keys
next:   bdos 6,0FFh                     ; no output here: it would read a key ahead
        or al,al
        jz next
        mov [di],al
        inc di
        cmp al,'q'
        jne next
        newline
        mov si,keys
print:  lodsb
        call hex
        cmp si,di
        jb print
        newline
        say 'read:'                     ; status between the two codes of a key
        bdos 1
        call hex
        bdos 11
        call hex
        bdos 1
        call hex
        newline
        jmp exit
keys:   times 32 db 0
program_bytes
