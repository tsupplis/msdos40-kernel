; Disposable QEMU 486 guest. Both input formats request the same four
; register values so the host can check the monitor's final 386 image.
bits 16
cpu 386
org 100h
%ifdef INPUT286
        cli
        mov ax,80h              ; fixed 286 LOADALL input at physical 800h
        mov es,ax
        mov word [es:06h],4     ; MSW.EM
        mov word [es:18h],203h  ; FLAGS
        mov word [es:1ah],1234h ; IP
        mov word [es:26h],5678h ; DI
        db 0fh,05h
%else
        push ds
        pop es
        mov edi,state
        db 0fh,07h
align 4
state:  dd 4,203h,1234h,5678h   ; CR0.EM, EFLAGS, EIP, EDI
        times 512-($-state) db 0
%endif
