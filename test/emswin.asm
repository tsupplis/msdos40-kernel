; Exercise Windows 3.1's two V86 handoffs without a Windows installation.
; Access the held pages only through physical BIOS moves while paging is off.
bits 16
cpu 386
org 100h
    mov ax,3567h
    int 21h
    mov [old67],bx
    mov [old67+2],es
%ifndef NOEMS
    call header
%endif
    mov ax,4310h
    int 2fh
    mov [xms],bx
    mov [xms+2],es
    call active
%ifdef UMB
    ; The partial fixture excludes the first 8 KiB of CC00-DFFF.
%ifdef PARTIAL
    %define first_umb 0ce00h
%elifdef NOEMS
    %define first_umb 0cc00h
%else
    %define first_umb 0dc00h    ; RAM uses the first 64 KiB for EMS
%endif
    mov dx,0e000h-first_umb
    mov ah,10h
    call far [xms]
    cmp ax,1
    jne fail
    cmp bx,first_umb
    jne fail
    cmp dx,0e000h-first_umb
    jne fail
.fill:
    mov es,bx
    mov [es:0],bx               ; distinct signature in each 4 KiB page
    mov word [es:2],0cafeh
    add bx,100h
    cmp bx,0e000h
    jb .fill
    call startup
    call denied                 ; no import read yet
    call shutdown               ; cancelled startup must undo discovery
%endif
%ifndef NOEMS
    call refused                ; no Windows startup
    call live_allocations
%endif
    call cycle
    call cycle                  ; stale TSS or startup state breaks re-entry
%ifdef UMB
    mov dx,first_umb
    mov ah,11h
    call far [xms]
    cmp ax,1
    jne fail
%endif
    mov dx,ok
    mov ah,9
    int 21h
    mov ax,4c00h
    int 21h

header:
    cmp dword [es:0ah],'EMMX'
    jne fail
    cmp dword [es:0eh],'XXX0'
    jne fail
    mov ax,[es:12h]
    mov [entry],ax
    mov [entry+2],es
    ret

%ifndef NOEMS
live_allocations:
    mov ah,43h                  ; a live LIM allocation blocks OFF
    mov bx,1
    int 67h
    test ah,ah
    jnz fail
    push dx
    call busy
    pop dx
    mov ah,45h
    int 67h
    test ah,ah
    jnz fail

    mov ax,0de04h               ; a VCPI page has no LIM handle
    int 67h
    test ah,ah
    jnz fail
    push edx
    call busy
    pop edx
    mov ax,0de05h
    int 67h
    test ah,ah
    jnz fail

    ret
busy:
    call startup
    call refused
%ifdef UMB
    call read_import
    call denied                 ; live EMS or VCPI still prevents the switch
%endif
    jmp shutdown
%endif

cycle:
    call startup
%ifdef UMB
    call refused                ; legacy entry cannot transfer UMB mappings
    call read_import
    call refused
    cli
    mov [saved_sp],sp
    xor ax,ax
    call far [callback]
    jc fail
    call check_return
    smsw ax
    test al,1
    jnz fail
    call inspect_import         ; BIOS reads physical memory while EMM386 is off
    setc byte [bad_import]
    cli
    mov ax,1
    call far [callback]
    jc fail
    call check_return
    sti
    cmp byte [bad_import],0
    jne fail
    call active
%else
    mov ax,0101h
    call far [entry]
    jc fail
    smsw ax
    test al,1
    jnz fail
    mov ah,7
    call far [xms]
    cmp ax,1                    ; the HMA must remain accessible while off
    jne fail
    mov ax,0100h                ; no ON until Windows announces shutdown
    call far [entry]
    jnc fail
    xor ax,ax
    call far [entry]
    cmp ah,1
    jne fail
    mov ah,40h
    int 67h
    cmp ah,81h                  ; real-mode clients may not touch paging
    jne fail
%endif
    call shutdown
    call active
%ifdef UMB
    call denied                 ; a cached callback is no longer valid
    ret
%endif
refused:
    mov ax,0101h
    call far [entry]
    jnc fail
active:
    smsw ax
    test al,1
    jz fail
    mov ah,7
    call far [xms]              ; DOS=HIGH still needs A20
    cmp ax,1
    jne fail
%ifndef NOEMS
    mov ah,40h
    int 67h
    test ah,ah
    jnz fail
%endif
    ret

startup:
    xor bx,bx
    mov es,bx
    mov ds,bx
    xor si,si
    xor cx,cx
    xor dx,dx
    mov di,030ah
    mov ax,1605h
    int 2fh
%ifdef UMB
    mov [cs:callback],si
    mov [cs:callback+2],ds
%endif
    push cs
    pop ds
    test cx,cx
    jnz fail
%ifdef UMB
    cmp dword [callback],0
    je fail
    mov ax,3567h
    int 21h
    call header
    mov [vector],bx
    mov [vector+2],es
%endif
    ret
shutdown:
    xor dx,dx
    mov ax,1606h
    int 2fh
    mov ax,3567h
    int 21h
    cmp bx,[old67]
    jne fail
    mov ax,es
    cmp ax,[old67+2]
    jne fail
%ifdef UMB
    mov bx,first_umb
.check:
    mov es,bx
    cmp [es:0],bx
    jne fail
    cmp word [es:2],0cafeh
    jne fail
    add bx,100h
    cmp bx,0e000h
    jb .check
%endif
    ret
%ifdef UMB
check_return:
    pushf
    pop ax
    test ax,200h                ; Windows enters both callbacks with IF clear
    jnz fail
    mov ax,ss
    mov dx,cs                   ; this COM uses its original stack
    cmp ax,dx
    jne fail
    mov ax,sp
    add ax,2                    ; this near call
    cmp ax,[saved_sp]
    jne fail
    ret

denied:
    xor ax,ax
    cli
    call far [callback]
    sti
    jnc fail
    jmp active

read_import:
    mov dx,device
    mov ax,3d00h
    int 21h
    jc fail
    mov bx,ax
    mov dx,query
    mov byte [query],1
    mov cx,5                    ; reject truncated requests
    mov ax,4402h
    int 21h
    jnc fail
    push bx
    call denied
    pop bx
    mov dx,query
    mov cx,6
    mov ax,4402h
    int 21h
    jc fail
    cmp ax,6
    jne fail
    cmp word [query+4],0a01h
    jne fail
    cmp dword [query],110000h
    jb fail
    cmp dword [query],800000h-table_size
    ja fail
    mov ah,3eh
    int 21h
    jc fail
    ret
; GEMMIS 1.10. Follow each frame's descriptor index, independently of
; the order in which the driver stored descriptors. No DOS calls while
; the monitor is suspended. Report failures only after resuming V86.
inspect_import:
    mov eax,[query]
    mov bx,table
    mov cx,table_size/2
    call physical_read
    jc .bad
    cmp word [table+2],table_size
    jne .bad
    cmp word [table+4],010ah
    jne .bad
    cmp byte [table+18bh],8
    jne .bad
    cmp byte [table+20ch],0     ; no EMS handles
    jne .bad
    mov eax,[vector]
    cmp [table+20dh],eax
    jne .bad
    ; No UMB descriptors may cover conventional RAM, video, ROM or EMS.
    xor bx,bx
.frame:
    imul si,bx,6
    cmp bx,first_umb >> 10
    jb .outside
    cmp bx,0e000h >> 10
    jb .next
.outside:
    test byte [table+0ah+si],3ch
    jnz .bad
.next:
    inc bx
    cmp bx,64
    jb .frame
    mov di,first_umb
.page:
    mov si,di
    shr si,10                   ; one frame per 16 KiB
    imul si,si,6
    add si,table+0ah
%ifdef PARTIAL
    cmp di,0d000h
    jae .full
    cmp byte [si],30h           ; only CE00 and CF00 are mapped
    jne .bad
    cmp byte [si+5],5ah         ; identity, identity, UMB, UMB
    jne .bad
    jmp short .descriptor
.full:
%endif
    cmp byte [si],3ch           ; all four pages are UMBs
    jne .bad
    cmp byte [si+5],55h
    jne .bad
.descriptor:
    movzx si,byte [si+1]
    cmp si,8
    jae .bad
    shl si,4
%ifdef PARTIAL
    cmp di,first_umb
    jne .mapped
    mov eax,[table+18ch+si]
    or eax,[table+190h+si]     ; excluded pages have no backing
    jnz .bad
.mapped:
%endif
    mov ax,di
    shr ax,6
    and ax,0ch                  ; dword for this page within the frame
    add si,ax
    mov eax,[table+18ch+si]
    cmp eax,110h
    jb .bad
    cmp eax,800h                ; end of the QEMU guest's 8 MiB
    jae .bad
    shl eax,12
    mov bx,signature
    mov cx,2
    call physical_read
    jc .bad
    cmp [signature],di
    jne .bad
    cmp word [signature+2],0cafeh
    jne .bad
    add di,100h
    cmp di,0e000h
    jb .page
    clc
    ret
.bad:
    stc
    ret

; BIOS INT 15h/87h copies CX words from physical EAX to CS:BX.
physical_read:
    push di
    push cs
    pop es
    mov [source+2],eax
    mov byte [source+5],93h
    movzx eax,bx
    mov bx,cs
    movzx ebx,bx
    shl ebx,4
    add eax,ebx
    mov [dest+2],eax
    mov byte [dest+5],93h
    mov si,gdt
    mov ah,87h
    int 15h
    pop di
    ret

align 2
gdt times 16 db 0
source dw 0ffffh,0,9300h,0
dest dw 0ffffh,0,9300h,0
    times 16 db 0
table_size equ 218h
table times table_size db 0
signature dd 0
vector dd 0
saved_sp dw 0
bad_import db 0
callback dd 0
device db 'EMMXXXX0',0
query times 6 db 0
%endif
fail:
    sti
    mov ax,4c01h
    int 21h
entry dd 0
old67 dd 0
xms dd 0
ok db 'Windows handoff OK',13,10,'$'
