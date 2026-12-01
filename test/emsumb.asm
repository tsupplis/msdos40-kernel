; QEMU guest probe. Exercise the public XMS UMB entry, or verify DOS loaded
; this program and XMSHOLD's resident interrupt handler into upper memory.
bits 16
cpu 386
org 100h
    mov ah,41h
    int 67h
    test ah,ah
    jnz failed
    mov [frame],bx
%ifdef DOS_UMB
    mov ax,cs
    call check_segment
    mov ax,3560h                ; DEVICEHIGH=XMSHOLD.SYS owns INT 60h
    int 21h
    mov ax,es
    call check_segment
%else
    mov ax,4310h
    int 2fh
    mov [entry],bx
    mov [entry+2],es
    mov ah,08h                  ; ordinary XMS calls still reach HIMEM
    call far [entry]
    test ax,ax
    jz failed
    mov dx,0ffffh
    call request
    test ax,ax
    jnz failed
    cmp bl,0b0h                 ; DX must be the largest available region
    jne failed
    cmp dx,400h                 ; the fixture leaves one 16 KiB window
    jne failed
    mov [largest],dx

    mov dx,101h                 ; multiple 4 KiB pages in a single grant
    call allocate
    mov [first],bx
    mov word [es:0],1234h
    mov word [es:1000h],0abcdh
    mov dx,31h
    call allocate
    mov [second],bx
    mov word [es:0],5678h
    call remap_ems
    mov es,[second]
    cmp word [es:0],5678h
    jne failed
    mov es,[first]
    cmp word [es:0],1234h
    jne failed
    cmp word [es:1000h],0abcdh
    jne failed
    mov dx,[first]
    add dx,100h                 ; page-aligned but inside the first grant
    call release
    test ax,ax
    jnz failed
    cmp bl,0b2h
    jne failed
    mov dx,[first]
    call release_ok
    mov dx,[second]
    call release_ok
    mov dx,[second]             ; releasing the same block twice must fail
    call release
    test ax,ax
    jnz failed
    cmp bl,0b2h
    jne failed
    mov dx,[largest]            ; both freed blocks can be reused as one grant
    call allocate
    push bx
    call check_windows
    mov dx,1
    call request
    test ax,ax
    jnz failed
    cmp bl,0b1h                 ; the full window is in use
    jne failed
    test dx,dx
    jnz failed
    pop dx
    call release_ok
%endif
    mov dx,ok
    mov ah,09h
    int 21h
    mov ax,4c00h
    int 21h
failed:
    mov ax,4c01h
    int 21h

; AX = segment. Exclude video, system ROM, C000-CBFF and the four frame
; pages. Device and process segments use the same test.
check_segment:
    cmp ax,0cc00h
    jb failed
    cmp ax,0e000h
    jae failed
    sub ax,[frame]
    cmp ax,1000h
    jb failed
    ret
%ifndef DOS_UMB
; Write two logical EMS pages through the same frame while both UMBs are
; live. Restore the original mapping before returning to DOS.
remap_ems:
    mov ah,43h
    mov bx,2
    int 67h
    test ah,ah
    jnz failed
    mov [handle],dx
    mov ah,47h
    int 67h
    test ah,ah
    jnz failed
    mov es,[frame]
    xor bx,bx
.map:
    mov ax,4400h
    mov dx,[handle]
    int 67h
    test ah,ah
    jnz failed
    mov [es:0],bx
    inc bx
    cmp bx,2
    jb .map
    mov dx,[handle]
    mov ah,48h
    int 67h
    test ah,ah
    jnz failed
    mov ah,45h
    mov dx,[handle]
    int 67h
    test ah,ah
    jnz failed
    ret

; BX:DX = grant segment and size in paragraphs. None of the 16 KiB
; windows advertised by LIM 58h may intersect even part of this grant.
check_windows:
    mov [first],bx
    add bx,dx
    mov [limit],bx
    push ds
    pop es
    mov di,windows
    mov ax,5800h
    int 67h
    test ah,ah
    jnz failed
    cmp cx,4
    jb failed
    mov si,windows
.next:
    lodsw                       ; segment followed by physical page number
    add si,2
    cmp ax,[limit]
    jae .disjoint
    add ax,400h
    cmp ax,[first]
    ja failed
.disjoint:
    loop .next
    ret

allocate:
    push dx
    call request
    pop cx
    cmp ax,1
    jne failed
    cmp dx,cx
    jb failed
    mov ax,bx
    call check_segment
    mov ax,bx
    add ax,dx
    dec ax
    call check_segment
    mov es,bx
    ret
request:
    mov ah,10h
    call far [entry]
    ret
release_ok:
    call release
    cmp ax,1
    jne failed
    ret
release:
    mov ah,11h
    call far [entry]
    ret
entry dd 0
first dw 0
second dw 0
largest dw 0
handle dw 0
limit dw 0
windows times 64 dd 0           ; at most 64 windows in the first MiB
%endif
%ifdef DOS_UMB
ok db 'DEVICEHIGH and LOADHIGH segments OK',13,10,'$'
%else
ok db 'XMS UMB grants and EMS isolation OK',13,10,'$'
%endif
frame dw 0
