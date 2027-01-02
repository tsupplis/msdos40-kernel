; Screen codes in redirected output reach the file unchanged.
%include "../cmd.inc"
start:  say 27,'preverse',27,'q'
        bdos 2,27
        bdos 6,'E'
        jmp exit
program_bytes
