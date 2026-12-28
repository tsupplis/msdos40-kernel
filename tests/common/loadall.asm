; Disposable QEMU 486 guest. Both input formats request the same four
; register values so the host can check the monitor's final 386 image.
bits 16
cpu 386
org 100h

; In this disposable VM only, point the 386 interrupt gate for #UD at
; our observer using the monitor's unused first debugger selector.
; No instruction, TSS or operand in EMM386 is patched. Both descriptor
; tables must be in conventional memory on these boots.
observer equ 88h
        cli
        o32 sgdt [gdtr]
        o32 sidt [idtr]
        cmp word [gdtr],observer+7
        jb bad
        cmp word [idtr],7*8-1
        jb bad
        mov eax,[gdtr+2]
        cmp eax,0a0000h
        jae bad
        shr eax,4
        mov es,ax
        mov di,[gdtr+2]
        and di,15
        add di,observer
        cmp byte [es:di+5],0
        jne bad
        mov eax,[idtr+2]
        cmp eax,0a0000h
        jae bad
        shr eax,4
        mov fs,ax
        mov si,[idtr+2]
        and si,15
        add si,6*8
        cmp dword [fs:si+4],00008e00h
        jne bad
        mov eax,[fs:si]
        mov [chain],eax

        xor eax,eax
        mov ax,cs
        shl eax,4
        mov word [es:di],0ffffh
        mov word [es:di+2],ax
        shr eax,16
        mov byte [es:di+4],al
        mov byte [es:di+5],09ah ; present, ring 0, 16-bit code
        mov word [es:di+6],0
        mov word [fs:si],handle
        mov word [fs:si+2],observer

%ifdef INPUT286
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

gdtr:   times 6 db 0
idtr:   times 6 db 0
chain:  dd 0

; The 386 exception frame starts with EIP, CS and EFLAGS. Chain the
; original virtual-8086 fault without disturbing the monitor's inputs.
; Leave the nested ring-0 frame, ES, EDI, CR0 and TR intact for the host.
handle:
        push bp
        mov bp,sp
        test byte [bp+12],2     ; saved EFLAGS.VM
        pop bp
        jz .ring0
        push ax
        mov al,'V'
        out 0e9h,al
        pop ax
        jmp far [cs:chain]
.ring0:
        mov al,'K'
        out 0e9h,al
.halt:  hlt
        jmp .halt

bad:    mov al,'!'
        out 0e9h,al
        jmp $
