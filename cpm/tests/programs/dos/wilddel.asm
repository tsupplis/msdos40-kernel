; Delete PART.TXT and the read-only PROT.TXT with one wildcard.
%include "../cmd.inc"
start:  bdos 19,fcb
        say 'DELETED'
        jmp exit
fcb:    db 0,'P??T    TXT'
        times 24 db 0
program_bytes
