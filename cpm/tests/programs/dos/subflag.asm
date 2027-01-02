; SUBMIT ends by setting the submit flag of the CCP, at 805h in the segment of
; the initial stack. That byte must be reserved for it.
%include "../cmd.inc"
start:  mov ax,ss
        mov es,ax
        mov si,800h
next:   mov al,[es:si]
        call hex
        inc si
        cmp si,806h
        jb next
        mov byte [es:805h],0FFh
        jmp exit
program_bytes
