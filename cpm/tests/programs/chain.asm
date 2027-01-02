; Chain to ARGS, which then shows its own command line.
%include "cmd.inc"
start:  say 'chaining',13,10
        bdos 26,line
        bdos 47
        say 'NOT CHAINED'
        jmp exit
line:   db 'ARGS ONE.X TWO',0
program_bytes
