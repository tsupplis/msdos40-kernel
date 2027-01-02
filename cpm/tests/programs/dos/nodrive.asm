; Select a drive that does not exist.
%include "../cmd.inc"
start:  bdos 14,25
        say 'SELECTED'
        jmp exit
program_bytes
