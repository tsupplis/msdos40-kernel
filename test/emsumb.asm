; QEMU guest probe. Exercise the public XMS UMB entry, or verify DOS loaded
; this program and XMSHOLD's resident interrupt handler into upper memory.
bits 16
cpu 386
org 100h
%ifndef NOEMS
    mov ah,41h
    int 67h
    test ah,ah
    jnz failed
    mov [frame],bx
%ifdef EXPECT_FRAME
    cmp bx,EXPECT_FRAME
    jne failed
%endif
%endif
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
%ifdef NOEMS
    mov ax,1203h                ; BUFFERS /X must not use a nonexistent frame
    int 2fh
    cmp byte [BufEmsMode],0ffh
    push cs
    pop ds
    jne failed
    int 60h                     ; XMSHOLD captured these before EMM386
    push ax                     ; free XMS KiB with only XMSHOLD installed
    mov ax,3567h
    int 21h
    cmp bx,si
    jne failed
    mov ax,es
    cmp ax,di
    jne failed
    mov ah,08h
    call far [entry]
    pop ax
    sub ax,dx
    cmp ax,80
    jb failed
    cmp ax,80+128+42            ; fixed fixture: paging/TSS fit; no 8 KiB LIM reservation
    ja failed
%endif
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
%ifdef NOEMS
    cmp dx,1400h                ; includes all four former frame windows
%else
    cmp dx,400h                 ; the fixture leaves one 16 KiB window
%endif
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
%ifndef NOEMS
    call remap_ems
%endif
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
%ifdef NOEMS
    ; Distinct writable backing on both sides of the 64 KiB segment limit.
    mov word [es:0],1234h
    push es
    add bx,1000h
    mov es,bx
    mov word [es:0],5678h
    cmp word [es:0],5678h
    jne failed
    pop es
    cmp word [es:0],1234h
    jne failed
%else
    push es
    call check_windows
    pop es
%endif
    ; Read the same floppy sector into conventional and upper memory.
    ; A controller programmed with the guest segment instead of the
    ; backing address can report success without updating our UMB.
    push es
    push ds
    pop es
    mov bx,sector
    call read_sector
    pop es
    mov bx,0f00h                ; span two backed 4 KiB pages
    call read_sector
    mov si,sector
    mov di,0f00h
    mov cx,256
    cld
    repe cmpsw
    jne failed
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

; AX = segment. Check the fixture's eligible range and, in RAM, the
; additional frame exclusion. Device and process segments use the same test.
check_segment:
    cmp ax,0cc00h
    jb failed
%ifdef NOEMS
%ifdef DOS_UMB
    cmp ax,0d400h
    jae failed
%endif
%endif
    cmp ax,0e000h
    jae failed
%ifndef NOEMS
    sub ax,[frame]
    cmp ax,1000h
    jb failed
%endif
    ret
%ifndef DOS_UMB
read_sector:
    mov ax,0201h
    mov cx,1
    mov dx,1                    ; B: scratch disk, cylinder/head 0, sector 1
    int 13h
    jc failed
    ret
%ifndef NOEMS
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
%endif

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
sector times 512 db 0
%ifndef NOEMS
handle dw 0
limit dw 0
windows times 64 dd 0           ; at most 64 windows in the first MiB
%endif
%endif
%ifdef DOS_UMB
ok db 'DEVICEHIGH and LOADHIGH segments OK',13,10,'$'
%elifdef NOEMS
ok db 'NOEMS 80 KiB UMB OK',13,10,'$'
%else
ok db 'XMS UMB grants and EMS isolation OK',13,10,'$'
%endif
frame dw 0
