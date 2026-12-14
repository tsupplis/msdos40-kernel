; Exercise the public LIM 4.0 handle API without relying on DOS buffer internals.
bits 16
cpu 8086
org 100h
    mov ax,4300h
    int 2fh
    cmp al,80h
%ifdef NO_PROVIDER
    jne xms_ready
%else
    je xms_ready
%endif
    mov ax,4c03h
    int 21h
xms_ready:
%ifdef PRIOR_UMB
    mov ax,4310h                ; the original UMBS.SYS grant is still available
    int 2fh
    mov [xms],bx
    mov [xms+2],es
    mov dx,1
    mov ah,10h
    call far [xms]
    cmp ax,1
    jne bad
    cmp bx,0b8f0h
    jne bad
    cmp dx,10h
    jne bad
%endif
    mov dx,device
    mov ax,3d02h                ; allow both read and write control requests
    int 21h
    jnc opened
    cmp ax,2                    ; no EMS device in this boot
    jne bad
    mov ax,4c02h
    int 21h
opened:
    mov bx,ax
    ; A Windows import query must fail outside an enhanced-mode startup.
    ; A successful no-op would leave the caller with a bogus physical address.
    mov dx,import_query
    mov cx,6
    mov ax,4402h
    int 21h
    jnc ioctl_bad
    cmp ax,1                    ; invalid function
    jne ioctl_bad
    mov dx,import_query
    mov cx,6
    mov ax,4403h                ; control writes are also unsupported
    int 21h
    jnc ioctl_bad
    cmp ax,1
    jne ioctl_bad
    push ds
    pop es
    mov si,import_query
    mov di,original
    mov cx,6
    cld
    repe cmpsb
    jne ioctl_bad
    mov ah,3eh
    int 21h
    jc bad
    mov ah,46h
    int 67h
    cmp ax,0040h
    jne bad
%ifdef CHECK_RANGES
    push ds
    pop es
    mov di,windows
    mov ax,5800h
    int 67h
    test ah,ah
    jnz bad
    cmp cx,4
    jb bad
    mov si,windows
.window:
    lodsw
    add si,2
    cmp ax,0a000h               ; legacy X:4000-9FFF removes conventional LIM windows
    jb bad
    cmp ax,0cc00h               ; even a single excluded 4 KiB page invalidates the window
    je bad
    loop .window
%endif
    mov ah,42h
    int 67h
    test ah,ah
    jnz bad
    mov [free_pages],bx
    mov ah,43h
    mov bx,2
    int 67h
    test ah,ah
    jnz bad
    mov [handle],dx
    mov ax,5301h
    mov si,name
    int 67h
    test ah,ah
    jnz release_bad
    mov ax,5401h
    mov si,name
    int 67h
    test ah,ah
    jnz release_bad
    cmp dx,[handle]
    jne release_bad
    mov ax,5300h
    push ds
    pop es
    mov di,received
    int 67h
    test ah,ah
    jnz release_bad
    mov si,name
    mov di,received
    mov cx,8
    cld
    repe cmpsb
    jne release_bad
    call check_pages
    jc release_bad
    mov dx,[handle]
    mov ah,45h
    int 67h
    test ah,ah
    jnz bad
    mov ah,42h
    int 67h
    test ah,ah
    jnz bad
    cmp bx,[free_pages]
    jne bad
    mov ax,4c00h
    int 21h
release_bad:
    mov dx,[handle]
    mov ah,45h
    int 67h
bad:
    mov ax,4c01h
    int 21h
ioctl_bad:
    mov ax,4c04h
    int 21h

; Use the same physical window for both logical pages. Revisit each after
; writing the other so an aliased backing address cannot pass the test.
; Restore the original mapping before DOS makes another disk access.
check_pages:
    mov ah,41h                  ; page-frame segment
    int 67h
    test ah,ah
    jnz .bad
    mov es,bx
    mov dx,[handle]
    mov ah,47h                  ; save caller's mappings under this handle
    int 67h
    test ah,ah
    jnz .bad
    xor bx,bx
.write:
    call map_page
    jnz .restore_bad
    mov [es:0],bx
    inc bx
    cmp bx,2
    jb .write
    xor bx,bx
.read:
    call map_page
    jnz .restore_bad
    cmp [es:0],bx
    jne .restore_bad
    inc bx
    cmp bx,2
    jb .read
    call restore_map
    jnz .bad
    clc
    ret
.restore_bad:
    call restore_map
.bad:
    stc
    ret

; BX = logical page; physical window zero. ZF set on success.
map_page:
    mov dx,[handle]
    mov ax,4400h
    int 67h
    test ah,ah
    ret
restore_map:
    mov dx,[handle]
    mov ah,48h
    int 67h
    test ah,ah
    ret

device db 'EMMXXXX0',0
import_query db 1,0a5h,0a5h,0a5h,0a5h,0a5h
original db 1,0a5h,0a5h,0a5h,0a5h,0a5h
name db 'MEMMTEST'
received times 8 db 0
free_pages dw 0
handle dw 0
%ifdef CHECK_RANGES
windows times 64 dd 0
%endif
%ifdef PRIOR_UMB
xms dd 0
%endif
