; Wait for a key without reading it.
%include "../cmd.inc"
start:  say 'key:'
wait_key:
        bdos 11
        or al,al
        jz wait_key
        jmp exit
program_bytes
