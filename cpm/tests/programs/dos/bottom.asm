; DOS echoes function 10 past row 24. The next output scrolls the text back.
%include "../cmd.inc"
start:  say 27,'E',27,'Y',32+23,32+75
        bdos 10,buffer
        say 'x',27,'j',27,'Y',32+10,32,'typed',27,'k'
key:    bdos 6,0FFh
        or al,al
        jz key
        say 27,'E'
        jmp exit
buffer: db 20,0
        times 21 db 0
program_bytes
