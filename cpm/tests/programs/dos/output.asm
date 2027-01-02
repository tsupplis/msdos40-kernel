; ^C during output must reach the program as a key and lose no output.
%include "../cmd.inc"
start:  say 'go:'
again:  mov di,30                       ; long enough for DOS to see the ^C first
line:   say '0123456789'
        dec di
        jnz line
        bdos 11
        or al,al
        jz again
        bdos 1
        push ax
        say 13,10,'key '
        pop ax
        call hex
        jmp exit
program_bytes
