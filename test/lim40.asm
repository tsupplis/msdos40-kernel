; Black-box LIM tests. Use only public INT 67h calls and memory owned by
; the guest; restore the caller's maps before returning to DOS.
bits 16
cpu 386
org 100h

%macro ems 1-2 0
    mov ax,%1
    mov word [operation],ax
    int 67h
    cmp ah,%2
    jne failed
%endmacro

    ems 4000h
    ems 4900h,84h
    ems 4a00h,84h
    ems 4200h
    mov [free],bx
    ems 4b00h
    mov [count],bx
    xor bx,bx
    ems 4300h,89h
    mov bx,2
    ems 43ffh                   ; AL is not a subfunction for 43h
    mov [handle],dx
    ems 4c00h
    cmp bx,2
    jne failed
    mov bx,3
    ems 5100h
    ems 4c00h
    cmp bx,3
    jne failed
    ems 5200h
    test al,al                  ; only volatile pages are advertised
    jnz failed
    ems 5202h
    test al,al
    jnz failed
    ems 5201h,91h
    ems 4100h
    mov [frame],bx
    mov [segments+2],bx
    ems 4700h
    ems 4700h,8dh
    ems 4500h,86h

    mov si,multi
    mov cx,2
    ems 5000h                   ; map logical pages 0 and 1 side by side
    mov es,[frame]
    mov word [es:0],1234h
    mov word [es:4000h],0abcdh
    mov bx,3
    ems 4400h,8ah
    xor bx,bx
    ems 44ffh,8bh
    push ds
    pop es
    ems 4e03h
    test al,al
    jz failed
    mov di,full
    ems 4e00h
    mov bx,1
    ems 4f02h
    test al,al
    jz failed
    mov si,segments
    mov di,partial
    ems 4f00h
    mov si,segments             ; logical 1 into first frame, by segment
    mov cx,1
    ems 5001h
    mov es,[frame]
    cmp word [es:0],0abcdh
    jne failed
    mov si,partial
    ems 4f01h
    cmp word [es:0],1234h
    jne failed
    mov bx,1
    ems 4400h
    mov si,full
    push ds
    pop es
    mov di,swapped
    ems 4e02h
    mov es,[frame]
    cmp word [es:0],1234h
    jne failed
    mov si,swapped
    ems 4e01h
    cmp word [es:0],0abcdh
    jne failed

    ; A five-byte transfer spans the boundary between the two EMS pages.
    mov [region_seg],ds
    mov [region_handle],dx
    mov si,region
    xor edx,edx                 ; not an input to 57h
    ems 5700h
    mov dword [bytes],04030201h
    mov byte [bytes+4],5
    ems 5701h
    cmp dword [bytes],44332211h
    jne failed
    cmp byte [bytes+4],55h
    jne failed
    mov dx,[handle]
    xor bx,bx
    ems 4400h
    cmp word [es:3ffeh],0201h
    jne failed
    cmp word [es:4000h],0403h
    jne failed
    cmp byte [es:4002h],5
    jne failed
    call check_intervals

    ; Map-and-jump lands at the supplied address instead of falling through.
    mov [jump_seg],cs
    mov [jump_list_seg],ds
    mov si,jump_desc
    mov [saved_sp],sp
    pushf
    pop word [caller_flags]
    ems 5500h
    jmp failed
after_jump:
    pushf
    pop ax
    xor ax,[caller_flags]
    test ax,0200h
    jnz flags_failed
    cmp sp,[saved_sp]
    jne failed
    cmp word [es:0],0403h
    jne failed
    ; Map-and-call installs the new map for the callback, then the old map.
    ems 5602h
    test bx,bx
    jz failed
    mov [call_seg],cs
    mov [new_list_seg],ds
    mov [old_list_seg],ds
    mov si,call_desc
    ems 5600h
    cmp sp,[saved_sp]
    jne failed
    cmp word [seen],1234h
    jne failed
    mov ax,[call_flags]
    xor ax,[caller_flags]
    test ax,0200h
    jnz flags_failed
    cmp word [es:0],0403h
    jne failed
    ems 4800h
    ems 4800h,8eh
    push ds
    pop es

    mov di,table
    ems 4d00h
    mov cx,bx
    mov si,table
.find_handle:
    lodsw
    cmp ax,[handle]
    lodsw
    je .found
    loop .find_handle
    jmp failed
.found:
    cmp ax,3
    jne failed
    call check_retirement
    ems 4c00h,83h
    ems 5801h
    mov [windows],cx
    mov di,table
    ems 5800h
    cmp cx,[windows]
    jne failed
    mov di,info
    ems 5900h
    cmp word [info],400h
    jne failed
    ems 5901h
    cmp bx,[free]
    jne failed
    xor bx,bx
    ems 5a00h
    ems 4c00h
    test bx,bx
    jnz failed
    ems 4500h
    mov bx,1
    ems 5a01h
    ems 4500h
    ems 5a02h,8fh
    ems 4b00h
    cmp bx,[count]
    jne failed
    ems 4200h
    cmp bx,[free]
    jne failed
    ems 5b02h
    cmp dx,[info+4]
    jne failed
    ems 5b03h
    test bl,bl
    jz failed
    mov [alt_set],bl
    ems 5b01h
    ems 5b00h
    cmp bl,[alt_set]
    jne failed
    xor bx,bx
    mov es,bx
    xor di,di
    ems 5b01h                   ; return to default map, no external context
    push ds
    pop es
    mov bl,[alt_set]
    ems 5b04h
    ems 5b05h,9eh
    ems 5c00h
    ems 5d01h                   ; disable OS/E functions with the issued key
    mov di,info
    ems 5900h,0a4h
    ems 5b02h,0a4h
    ems 5d00h
    ems 5900h
    ems 5d02h                   ; relinquish key
    ; Fill every remaining slot without consuming EMS pages. Exercise the
    ; last name/handle/save-map records and then restore the caller's count.
    ems 5402h
    sub bx,[count]
    jbe failed
    mov cx,bx
    mov bp,cx
.fill_handles:
    xor bx,bx
    ems 5a00h
    push dx
    loop .fill_handles
    ems 5a00h,85h
    pop dx
    push dx
    mov si,last_name
    ems 5301h
    mov di,table
    ems 5300h
    mov cx,8
    mov si,last_name
    repe cmpsb
    jne failed
    ems 4700h
    ems 4800h
    mov cx,bp
.free_handles:
    pop dx
    ems 4500h
    loop .free_handles
    ems 4b00h
    cmp bx,[count]
    jne failed
    mov dx,ok
    mov ah,09h
    int 21h
    mov ax,4c00h
    int 21h

in_call:
    pushf
    pop word [call_flags]
    mov ax,[es:0]
    mov [seen],ax
    retf

; The destination is an invalid EMS handle. A valid conventional source
; therefore reports 83h; no transfer can take place, even on an old driver.
check_intervals:
    mov si,bounds
    mov ax,[frame]
    dec ax
    mov [bound_seg],ax          ; last byte below the frame
    ems 5700h,83h
    inc dword [bounds]          ; one byte now overlaps the frame
    ems 5701h,94h
    mov ax,[frame]
    mov [bound_seg],ax
    mov word [bound_off],0
    movzx eax,ax
    shl eax,4
    mov ebx,0f0000h
    sub ebx,eax
    mov [bounds],ebx            ; spans the frame, ends above E0000h
    ems 5700h,94h
    mov ax,[frame]
    add ax,1000h                ; first byte beyond the four windows
    mov [bound_seg],ax
    mov dword [bounds],1
    ems 5701h,83h
    mov word [bound_seg],0ffffh
    mov word [bound_off],0fh    ; last byte below 1 MiB
    ems 5700h,83h
    inc dword [bounds]
    ems 5700h,0a2h
    ret

check_retirement:
    mov di,full
    ems 4e00h                   ; preserve the caller's original map
    mov bx,0ffffh
    ems 4400h
    ems 4401h
    ems 4402h
    mov di,partial
    call capture                ; expected after releasing the whole handle
    xor bx,bx
    ems 4400h
    mov di,swapped
    call capture                ; expected after shrinking to logical page 0
    mov bx,2
    ems 4401h
    ems 4402h                   ; two live aliases of the tail page
    ems 5b03h                   ; inactive set inherits both aliases
    mov [alt_set],bl
    xor bx,bx
    ems 5a00h
    mov [keeper],dx
    ems 4700h                   ; another handle saves the aliases

    mov dx,[handle]
    mov word [call_desc],shrink_callback
    mov word [other],0          ; valid old-map list: page 0 into window 0
    mov si,call_desc
    ems 5600h
    ems 4c00h
    cmp bx,1
    jne failed
    mov si,swapped
    call check_capture
    mov dx,[keeper]
    ems 4800h
    mov si,swapped
    call check_capture
    ems 4700h                   ; save surviving page for the release check
    mov bl,[alt_set]
    ems 5b01h
    mov si,swapped
    call check_capture

    mov dx,[handle]
    ems 4500h
    mov si,partial
    call check_capture
    mov dx,[keeper]
    ems 4800h
    mov si,partial
    call check_capture
    xor bx,bx
    mov es,bx
    xor di,di
    ems 5b01h                   ; reactivate default set, no external map
    push ds
    pop es
    mov si,partial
    call check_capture
    mov bl,[alt_set]
    ems 5b04h
    ems 4500h                   ; discard context keeper
    mov si,full
    ems 4e01h
    mov dx,[handle]
    ret

shrink_callback:
    mov bx,1
    ems 5100h
    retf

; Compare opaque LIM map bytes and all twelve live 4 KiB translations for
; windows 0..2 in this LIM+VCPI guest. Never dereference a retired window.
check_capture:
    mov di,table
    call capture
    mov cx,di
    sub cx,table
    mov di,table
    cld
    repe cmpsb
    jne failed
    ret
capture:
    push dx
    ems 4e03h
    movzx bx,al
    ems 4e00h
    add di,bx
    mov cx,[frame]
    shr cx,8
    mov bx,12
.translation:
    ems 0de06h
    mov [di],edx
    add di,4
    inc cx
    dec bx
    jnz .translation
    pop dx
    ret

flags_failed:
    push word [caller_flags]     ; allow DOS to print the mismatch
    popf
failed:
    mov bl,ah
    mov ax,[operation]
    mov di,fn_hex
    call hexbyte_high
    mov al,bl
    mov di,status_hex
    call hexbyte
    mov dx,diagnostic
    mov ah,9
    int 21h
    mov ax,4c01h
    int 21h
hexbyte_high:
    push ax
    mov al,ah
    call hexbyte
    pop ax
hexbyte:
    push ax
    shr al,4
    call nibble
    pop ax
    and al,15
nibble:
    add al,'0'
    cmp al,'9'
    jbe .store
    add al,'A'-'9'-1
.store:
    mov [di],al
    inc di
    ret

ok db 'LIM 4.0 API OK',13,10,'$'
diagnostic db 'LIM AX='
fn_hex db '0000, AH='
status_hex db '00',13,10,'$'
operation dw 0
count dw 0
last_name db 'LASTSLOT'
free dw 0
handle dw 0
keeper dw 0
frame dw 0
seen dw 0
saved_sp dw 0
caller_flags dw 0
call_flags dw 0
alt_set db 0
windows dw 0
multi dw 0,0,1,1
other dw 1,0
jump_desc dw after_jump
jump_seg dw 0
    db 1
    dw other
jump_list_seg dw 0
call_desc dw in_call
call_seg dw 0
    db 1
    dw multi
new_list_seg dw 0
    db 1
    dw other
old_list_seg dw 0
    times 8 db 0
segments dw 1,0
region dd 5
    db 0
    dw 0,bytes
region_seg dw 0
    db 1
region_handle dw 0
    dw 3ffeh,0
bytes db 11h,22h,33h,44h,55h
bounds dd 1
    db 0
    dw 0
bound_off dw 0fh
bound_seg dw 0
    db 1
    dw 0ffffh,0,0
info times 5 dw 0
partial times 256 db 0
full times 256 db 0
swapped times 256 db 0
table times 256 dd 0
