; A DOS client with its own CR3, GDT, IDT, TSS and 32-bit stack.
bits 16
cpu 386
org 100h
    mov ax,0de00h
    int 67h
%ifdef DISABLED
    cmp ah,84h
    jne bad
    jmp passed
%endif
    test ah,ah
    jnz bad
    cmp bx,0100h
    jne bad
    mov ax,4200h
    int 67h
    mov [ems_free],bx
    mov ax,0de03h
    int 67h
    test ah,ah
    jnz bad
    cmp edx,4
    jb bad
    mov [free],edx
    ; A non-VCPI address must not enter the LIM free list, even if aligned.
    mov edx,100000h              ; HMA, owned by HIMEM
    mov ax,0de05h
    int 67h
    cmp ah,8ah
    jne bad
    mov ax,0de04h
    int 67h
    test ah,ah
    jnz bad
    test dx,0fffh
    jnz bad
    mov [page],edx
    mov ax,4200h
    int 67h
    inc bx
    cmp bx,[ems_free]
    jne bad
    mov ax,0de03h
    int 67h
    inc edx
    cmp edx,[free]
    jne bad
    mov ax,0de02h
    int 67h
    cmp edx,[page]
    jb bad
    mov ax,0de06h
    mov cx,256
    int 67h
    cmp ah,8bh
    jne bad
    mov ax,0de07h
    int 67h
    and ebx,80000001h
    cmp ebx,80000001h
    jne bad
    ; A disabled breakpoint address can be changed without arming a trap.
    mov di,debug_regs
    mov ax,0de08h
    int 67h
    test ah,ah
    jnz bad
    mov ebx,[di]
    mov dword [di],12345000h
    mov ax,0de09h
    int 67h
    test ah,ah
    jnz bad
    mov dword [di],0
    mov ax,0de08h
    int 67h
    cmp dword [di],12345000h
    jne bad
    cmp dword [di+16],-1        ; reserved DR4/DR5 slots left alone
    jne bad
    mov [di],ebx
    mov ax,0de09h
    int 67h
    test ah,ah
    jnz bad
    mov ax,0de0ah
    int 67h
    cmp bx,8
    jne bad
    cmp cx,70h
    jne bad
    ; Move the actual master PIC. A PIT tick must reach our V86 ISR via
    ; the new IDT gate, not merely appear to work in DE0Ah readback.
    mov ax,3588h
    int 21h
    mov [old88],bx
    mov [old88+2],es
    mov ax,3508h
    int 21h
    mov [old08],bx
    mov [old08+2],es
    mov dx,timer
    mov ax,2588h
    int 21h
    cli
    in al,21h
    mov [irq_mask],al
    mov bx,88h
    call program_master
    mov al,0feh                  ; only timer interrupts during the check
    out 21h,al
    mov cx,70h
    mov ax,0de0bh
    int 67h
    test ah,ah
    jnz restore_pic
    mov ax,0de0ah
    int 67h
    cmp bx,88h
    jne restore_pic
    cmp cx,70h
    jne restore_pic
    sti
wait_tick:
    cmp byte [ticked],0
    je wait_tick
    cli
restore_pic:
    mov bx,8
    call program_master
    mov cx,70h
    mov ax,0de0bh
    int 67h
    push ax
    mov al,[irq_mask]
    out 21h,al
    sti
    push ds
    lds dx,[old88]
    mov ax,2588h
    int 21h
    pop ds
    push cs
    pop es
    pop ax
    test ah,ah
    jnz bad
    cmp byte [ticked],0
    je bad

    ; All client tables live in this conventional allocation. The GDT and
    ; switch block need linear addresses; the two paging structures need
    ; DE06h physical addresses, even if they happen to match on this boot.
    xor ebp,ebp
    mov bp,cs
    mov [real_seg],bp
    shl ebp,4
    lea eax,[ebp+gdt]
    mov [gdtr+2],eax
    lea eax,[ebp+gdtr]
    mov [state+4],eax
    lea eax,[ebp+idtr]
    mov [state+8],eax
    lea eax,[ebp+tss]
    mov [task_desc+2],ax
    shr eax,16
    mov [task_desc+4],al
    mov eax,ebp
    mov [code_desc+2],ax
    mov [data_desc+2],ax
    shr eax,16
    mov [code_desc+4],al
    mov [data_desc+4],al
    lea edi,[ebp+tables+4095]
    and edi,0fffff000h
    mov ecx,edi
    sub edi,ebp
    mov [pd],di
    shr ecx,12
    mov ax,0de06h
    int 67h
    test ah,ah
    jnz bad
    mov [state],edx
    inc cx
    mov ax,0de06h
    int 67h
    test ah,ah
    jnz bad
    or dl,7
    mov [di],edx
    add di,4096
    mov si,server_desc
    mov ax,0de01h
    int 67h
    test ah,ah
    jnz bad
    mov [pm_api],ebx
    mov ax,di
    sub ax,[pd]
    cmp ax,4096+1024
    jne bad
    mov eax,[page]
    or al,7
    mov [di],eax                 ; test page at linear 1 MiB
    mov [dos_sp],sp
    lea esi,[ebp+state]
    cli
    mov ax,0de0ch
    int 67h
bad:
    sti
    mov ax,4c01h
    int 21h

program_master:
    mov al,11h                  ; cascaded PIC, ICW4 follows
    out 20h,al
    mov al,bl                   ; ICW2: base vector
    out 21h,al
    mov al,4                    ; slave attached at IRQ2
    out 21h,al
    mov al,1                    ; 8086 mode
    out 21h,al
    ret
timer:
    mov byte [cs:ticked],1
    jmp far [cs:old08]          ; BIOS maintains its tick count and sends EOI

bits 32
protected:
    mov ax,10h
    mov ds,ax
    mov ss,ax
    mov esp,pm_top
    mov ax,38h
    mov fs,ax
    mov eax,cr3
    cmp eax,[state]
    jne back
    mov dword [fs:100000h],0a5b6c7d8h
    mov ax,0de04h
    call far [pm_api]
    test ah,ah
    jnz back
    cmp edx,[page]
    je back
    mov ax,0de05h
    call far [pm_api]
    test ah,ah
    jnz back
    mov ax,0de05h
    call far [pm_api]            ; double free must fail
    cmp ah,8ah
    jne back
    cmp dword [fs:100000h],0a5b6c7d8h
    jne back
    inc byte [trips]
back:
    ; The protected far call pushes two more DWORDs. DE0Ch discards them
    ; before consuming this V86 IRET frame; the flags word is the server's.
    movzx eax,word [real_seg]
    times 5 push eax             ; GS, FS, DS, ES, SS
    movzx ecx,word [dos_sp]
    push ecx
    push dword 0
    push eax
    push dword resumed
    mov ax,38h
    mov ds,ax
    mov ax,0de0ch
    call far [ss:pm_api]
bits 16
resumed:
    pushf
    pop ax
    test ah,2
    jnz bad
    sti
    cmp byte [trips],0
    je bad
    cmp byte [trips],2
    je release
    lea esi,[ebp+state]          ; reenter with an already-busy client TSS
    cli
    mov ax,0de0ch
    int 67h
    jmp bad
release:
    mov edx,[page]
    mov ax,0de05h
    int 67h
    test ah,ah
    jnz bad
    mov ax,0de03h
    int 67h
    cmp edx,[free]
    jne bad
    mov ax,4200h
    int 67h
    cmp bx,[ems_free]
    jne bad
    ; Drain the actual pool: DE03h must predict exactly when DE04h fails.
    ; Keep addresses so every grant is returned and LIM accounting recovers.
    mov ecx,[free]
    cmp ecx,4096                 ; storage below assumes the driver limit of 16 MiB
    ja bad
    mov di,grants
drain:
    mov ax,0de04h
    int 67h
    test ah,ah
    jnz bad
    mov [di],edx
    add di,4
    loop drain
    mov ax,0de03h
    int 67h
    test edx,edx
    jnz bad
    mov ax,0de04h
    int 67h
    cmp ah,88h
    jne bad
    ; VCPI exhaustion must leave the exchange bank available to LIM.
    ; Use two of its pages for a real DMA transfer with two live aliases.
    call dma_aliases
    mov ecx,[free]
refill:
    sub di,4
    mov edx,[di]
    mov ax,0de05h
    int 67h
    test ah,ah
    jnz bad
    loop refill
    mov ax,4200h
    int 67h
    cmp bx,[ems_free]
    jne bad
    jmp passed

dma_aliases:
    pushad
    push es
    ; Channel 0 is passed through. A mode change must preserve its address.
    mov al,4
    out 0ah,al                  ; keep the channel masked throughout
    mov al,40h
    out 0bh,al                  ; single, increment, verify
    mov al,2
    out 87h,al                  ; page
    out 0ch,al                  ; low byte first
    mov al,56h
    out 0,al
    mov al,34h
    out 0,al
    mov al,60h
    out 0bh,al                  ; change only the direction
    out 0ch,al
    in al,0
    cmp al,56h
    jne bad
    in al,0
    cmp al,34h
    jne bad
    in al,87h
    cmp al,2
    jne bad
    mov ax,4100h
    int 67h
    test ah,ah
    jnz bad
    mov [frame],bx
    xor si,si
    and bh,0fh
    cmp bh,0ch                  ; windows 0-1 would cross a 64 KiB bank
    jne .pair
    mov si,2
.pair:
    mov bx,2
    mov ah,43h
    int 67h
    test ah,ah
    jnz bad
    mov [dma_handle],dx
    mov ah,47h
    int 67h
    test ah,ah
    jnz bad
    ; Both controllers use a descending span across the two EMS frames.
    ; Test their programmed mappings with spare, masked channels; the
    ; existing BIOS sector read below still exercises a real disk transfer.
    call .descending_pair
    mov bp,0                    ; channel 3, byte addressing
    call .reverse
    call .descending_pair
    mov bp,1                    ; channel 5, word addressing
    call .reverse
    call .descending_pair
    call .segment
    mov es,ax
    mov bx,3f00h                ; one scratch floppy sector across both frames
    mov ax,0201h
    mov cx,1
    mov dx,1
    int 13h
    jc bad
    mov ax,si
    call .physical
    mov edi,edx
    mov ax,si
    xor ax,2
    call .physical
    cmp edi,edx                 ; first alias followed the exchange
    jne bad
    mov ax,si
    inc ax
    call .physical
    add edi,4000h
    cmp edi,edx                 ; DMA now sees physically contiguous pages
    jne bad
    mov ax,si
    inc ax
    xor ax,2
    call .physical
    cmp edi,edx                 ; second alias followed it too
    jne bad
    mov dx,[dma_handle]
    mov ah,48h
    int 67h
    test ah,ah
    jnz bad
    mov ah,45h
    int 67h
    test ah,ah
    jnz bad
    pop es
    popad
    ret
.descending_pair:
    xor bx,bx
    call .map_pair
    mov ax,si
    call .physical
    mov edi,edx
    mov ax,si
    inc ax
    call .physical
    cmp edi,edx
    ja .ordered
    mov bx,1
    call .map_pair
.ordered:
    ret
.segment:
    mov ax,si
    shl ax,10
    add ax,[frame]
    ret
.reverse:
    call .segment
    movzx edi,ax
    shl edi,4
    add edi,40feh               ; last word (or byte) in the upper frame
    mov cx,01ffh                ; 512 byte units
    test bp,bp
    jnz .word
    mov al,7
    out 0ah,al                  ; mask channel 3
    mov al,63h                  ; single, decrement, verify
    out 0bh,al
    out 0ch,al
    mov dx,7                    ; count
    mov bx,6                    ; base
    jmp short .program
.word:
    mov al,5
    out 0d4h,al                 ; mask local channel 1 on controller 2
    mov al,61h
    out 0d6h,al
    out 0d8h,al
    mov cx,00ffh                ; 256 words
    mov dx,0c6h
    mov bx,0c4h
.program:
    mov ax,cx
    out dx,al
    mov al,ah
    out dx,al
    mov eax,edi
    shr eax,16
    test bp,bp
    jnz .word_page
    out 82h,al
    jmp short .base
.word_page:
    out 8bh,al
    shr edi,1
.base:
    mov ax,di
    mov dx,bx
    out dx,al
    mov al,ah
    out dx,al
    mov ax,si
    call .physical
    mov edi,edx
    add edi,4000h
    mov ax,si
    inc ax
    call .physical
    cmp edi,edx
    jne bad
    ret
.map_pair:
    mov cx,4
    mov di,si
.window:
    mov ax,di
    and al,3
    mov ah,44h
    mov dx,[dma_handle]
    int 67h
    test ah,ah
    jnz bad
    xor bx,1
    inc di
    loop .window
    ret
.physical:
    shl ax,2                    ; four VCPI pages per LIM window
    mov cx,[frame]
    shr cx,8
    add cx,ax
    mov ax,0de06h
    int 67h
    test ah,ah
    jnz bad
    ret
passed:
    mov dx,ok
    mov ah,9
    int 21h
    mov ax,4c00h
    int 21h
ok db 'VCPI guest OK',13,10,'$'
align 4
state dd 0,0,0
      dw 0,18h
      dd protected
      dw 8
gdtr dw gdt_end-gdt-1
     dd 0
idtr dw 0
     dd 0
gdt dq 0
code_desc dw 0ffffh,0,9a00h,0040h
data_desc dw 0ffffh,0,9200h,0040h
task_desc dw 103,0,8900h,0
server_desc times 3 dq 0
    dq 00cf92000000ffffh       ; client's flat selector
gdt_end:
tss times 104 db 0
pm_api dd 0
       dw 20h
page dd 0
free dd 0
pd dw 0
dos_sp dw 0
real_seg dw 0
ems_free dw 0
frame dw 0
dma_handle dw 0
trips db 0
irq_mask db 0
ticked db 0
old08 dd 0
old88 dd 0
debug_regs times 8 dd -1
times 256 db 0
pm_top:
tables times (3*4096) db 0
grants equ tables               ; tables are no longer live after the last return
times 4096 db 0
