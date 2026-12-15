; Exercise allocation, extended-open action codes and canonical paths on B:.
bits 16
cpu 8086
org 100h
    ; Child modes exercise termination and the built-in version overrides.
    cmp byte [80h],1
    jne parent
    mov al,[81h]
    cmp al,'0'
    jne try_int20
    xor ah,ah
    int 21h
try_int20:
    cmp al,'1'
    jne try_keep
    int 20h
try_keep:
    cmp al,'2'
    jne try_int27
    mov dx,20h
    mov ax,315ah
    int 21h
try_int27:
    cmp al,'3'
    jne version_child
    mov dx,1f1h
    int 27h
version_child:
    mov di,4                    ; WIN200.BIN reports 3.40 exactly four times
    cmp al,'4'
    je .version
    inc di                      ; IBMCACHE.COM still reports 3.40 on call five
.version:
    mov ah,30h
    int 21h
    cmp ax,2803h
    jne fail
    dec di
    jnz .version
    cmp byte [81h],'4'
    jne .done
    call check_native_version
.done:
    mov ax,4c00h
    int 21h

check_native_version:
    mov ah,30h
    int 21h
    cmp ax,0004h                ; kernel API version 4.00
    jne fail
    ret

parent:
    call check_native_version
    mov sp,stacktop
    mov bx,(stacktop-$$+100h+15)/16
    mov ah,4ah
    int 21h
    jc fail
    call check_unlinked
    call check_setdpb
    call check_drive_dpb
    call check_psp
    call check_drive_mapping
    call check_server
    ; GETSET must preserve a caller-owned DTA and return the original vector.
    mov dx,pathname
    mov ah,1ah
    int 21h
    mov ah,2fh
    int 21h
    cmp bx,pathname
    jne fail
    mov ax,es
    push ds
    pop bx
    cmp ax,bx
    jne fail
    mov dx,80h
    mov ah,1ah
    int 21h
    mov ax,3560h
    int 21h
    push es
    push bx
    mov dx,vector_handler
    mov ax,2560h
    int 21h
    mov ax,3560h
    int 21h
    cmp bx,vector_handler
    jne vector_wrong
    mov ax,es
    mov bx,cs
    cmp ax,bx
vector_wrong:
    pop dx
    pop ax
    pushf
    push ds
    mov ds,ax
    mov ax,2560h
    int 21h
    pop ds
    popf
    jne fail
    mov ah,54h
    int 21h
    push ax
    xor al,1
    xor dx,dx
    mov ah,2eh
    int 21h
    mov ah,54h
    int 21h
    pop bx
    xor al,1
    cmp al,bl
    pushf
    push bx
    mov al,bl
    mov ah,2eh
    int 21h
    mov ah,54h
    int 21h
    pop bx
    popf
    jne fail
    cmp al,bl
    jne fail
    mov bx,8
    mov ah,48h
    int 21h
    jc fail
    mov es,ax
    mov bx,4
    mov ah,4ah
    int 21h
    jc fail
    mov bx,0ffffh               ; failed growth returns the maximum in BX
    mov ah,4ah
    int 21h
    jnc fail
    cmp ax,8
    jne fail
    cmp bx,4
    jb fail
    cmp bx,0ffffh
    je fail
    mov ah,49h
    int 21h
    jc fail
    mov bx,0ffffh
    mov ah,48h
    int 21h
    jnc fail
    cmp ax,8
    jne fail
    mov dx,directory
    mov ah,39h
    int 21h
    jc fail
    mov ah,3bh                  ; change B:'s directory while A: is default
    mov dx,directory
    int 21h
    jc fail
    mov dl,2
    mov si,current_path
    mov ah,47h
    int 21h
    jc fail
    push ds
    pop es
    mov si,current_path
    mov di,directory+3          ; DOS returns SVCDIR without drive or slash
    mov cx,7                    ; include the terminating zero
    repe cmpsb
    jne fail
    mov dx,directory
    mov ah,3ah                  ; cannot remove a drive's current directory
    int 21h
    jnc fail
    cmp ax,16
    jne fail
    mov dx,broot
    mov ah,3bh
    int 21h
    jc fail
    ; Renaming a directory exercises RENAME's shared PATH length check.
    push ds
    pop es
    mov dx,directory
    mov di,renamed_dir
    mov ah,56h
    int 21h
    jc fail
    mov dx,renamed_dir
    mov di,directory
    mov ah,56h
    int 21h
    jc fail
    mov dx,10h                  ; create a missing file
    call xopen
    jc fail
    cmp cx,2
    jne fail
    mov bx,ax
    ; Commit-all must publish the size while this handle is still open.
    mov dx,flatname
    mov cx,7
    mov ah,40h
    int 21h
    jc fail
    cmp ax,7
    jne fail
    push bx
    mov dx,server_query
    mov ax,5d01h
    int 21h
    jc fail
    mov dx,flatname
    xor cx,cx
    mov ah,4eh
    int 21h
    jc fail
    cmp word [80h+1ah],7        ; default DTA, size of the directory entry
    jne fail
    cmp word [80h+1ch],0
    jne fail
    pop bx
    call check_handles
    call check_handle_limits
    mov ax,bx
    call close
    mov dx,1                    ; open an existing file
    call xopen
    jc fail
    cmp cx,1
    jne fail
    call close
    mov dx,2                    ; replace an existing file
    call xopen
    jc fail
    cmp cx,3
    jne fail
    call close
    mov dx,flatname
    mov ah,41h
    int 21h
    jc fail
    mov dx,1
    call xopen
    jnc fail
    cmp ax,2
    jne fail
    mov dl,2                    ; freshly formatted B: has 512-byte sectors
    mov ah,36h
    int 21h
    cmp cx,512
    jne fail
    or ax,ax
    jz fail
    cmp bx,dx
    ja fail
    mov dx,flatname
    xor cx,cx
    mov ah,5bh
    int 21h
    jc fail
    call close
    mov dx,flatname
    xor cx,cx
    mov ah,5bh
    int 21h
    jnc fail
    cmp ax,80
    jne fail
    mov dx,flatname
    mov cx,1                    ; set and read back the read-only attribute
    mov ax,4301h
    int 21h
    jc fail
    mov ax,4300h
    int 21h
    jc fail
    test cx,1
    jz fail
    xor cx,cx
    mov ax,4301h
    int 21h
    jc fail
    mov dx,flatname
    mov ah,41h
    int 21h
    jc fail
    ; Load an MZ overlay and verify every relocated word in the owned block.
    mov bx,16
    mov ah,48h
    int 21h
    jc fail
    mov [overlay_block],ax
    mov [overlay_block+2],ax
    push ds
    pop es
    ; A short relocation table must fail with bad format. Reuse the same
    ; block for the complete overlay to check recovery and its final batch.
    mov bx,overlay_block
    mov dx,short_overlay
    mov ax,4b03h
    int 21h
    jnc fail
    cmp ax,11
    jne fail
    push ds
    pop es
    mov bx,overlay_block
    mov dx,overlay_name
    mov ax,4b03h
    int 21h
    jc fail
    mov es,[overlay_block]
    mov ax,es
    xor di,di
    mov cx,128
check_relocation:
    cmp ax,[es:di]
    jne fail
    inc ax
    add di,2
    loop check_relocation
    mov ah,49h
    int 21h
    jc fail
    push cs
    pop es
    mov dx,child_name
    mov bx,child_block
    mov ax,4b02h
    int 21h
    jnc fail
    cmp ax,1
    jne fail
    mov dx,missing_name
    mov ax,4b00h
    int 21h
    jnc fail
    cmp ax,2
    jne fail
    mov [child_block+4],cs
    mov [child_block+8],cs
    mov [child_block+12],cs
    call check_exec_cleanup
    mov [saved_sp],sp
    mov ax,4b00h
run_child:
    mov dx,child_name
    mov bx,child_block
    int 21h
    cli
    mov bx,cs
    mov ss,bx
    mov sp,[cs:saved_sp]
    sti
    mov ds,bx
    mov es,bx
    jc fail
    cmp byte [child_stage],1
    jne child_exit
    ; Load-only returned the MZ entry and initial stack in the parameter block.
    cmp word [child_block+18],0
    jne fail
    cmp word [child_block+14],0feh
    jne fail
    mov ax,[child_block+20]
    cmp ax,[child_block+16]
    jne fail
    inc byte [child_stage]
    cli
    mov ss,ax
    mov sp,[child_block+14]
    sti
    pop ax
    jmp far [child_block+18]
child_exit:
    mov ah,4dh
    int 21h
    cmp ax,37h
    jne fail
    cmp byte [child_stage],2
    je children_done
    inc byte [child_stage]
    mov ax,4b01h
    jmp run_child
children_done:
    mov word [child_block+2],tail
legacy_child:
    xor bx,bx
    mov bl,[tail+1]
    sub bl,'0'
    shl bx,1
    mov dx,[child_paths+bx]
    mov bx,child_block
    mov ax,4b00h
    int 21h
    cli
    mov bx,cs
    mov ss,bx
    mov sp,[cs:saved_sp]
    sti
    mov ds,bx
    mov es,bx
    jc fail
    mov ah,4dh
    int 21h
    xor bx,bx
    mov bl,[tail+1]
    sub bl,'0'
    shl bx,1
    cmp ax,[status+bx]
    jne fail
    mov ah,4dh
    int 21h
    or ax,ax
    jnz fail
    inc byte [tail+1]
    cmp byte [tail+1],'5'
    jbe legacy_child
    call check_native_version   ; the persistent override ended with its child
    mov dx,okmsg
    mov ah,9
    int 21h
    mov ax,4c00h
    int 21h
; Failed EXEC must leave the parent environment owned by this PSP.
; Reserve all remaining blocks, then release them before normal child tests.
check_exec_cleanup:
    mov ax,[2ch]
    or ax,ax
    jz fail
    dec ax
    mov es,ax
    mov ax,cs
    cmp [es:1],ax
    jne fail
    push cs
    pop es
    mov di,blocks
.reserve:
    mov bx,0ffffh
    mov ah,48h
    int 21h
    jnc fail
    cmp ax,8
    jne fail
    or bx,bx
    jz .empty
    cmp di,blocks_end
    jae fail
    mov ah,48h
    int 21h
    jc fail
    stosw
    jmp short .reserve
.empty:
    mov dx,child_name
    mov bx,child_block
    mov ax,4b00h
    int 21h
    jnc fail
    cmp ax,8
    jne fail
    call .owner
.release:
    cmp di,blocks
    je .device
    sub di,2
    mov es,[di]
    mov ah,49h
    int 21h
    jc fail
    jmp short .release
.device:
    push cs
    pop es
    mov dx,nul_name
    mov bx,child_block
    mov ax,4b00h
    int 21h
    jnc fail
    cmp ax,2
    jne fail
.owner:
    mov ax,[2ch]
    dec ax
    mov es,ax
    mov ax,cs
    cmp [es:1],ax
    jne fail
    push cs
    pop es
    ret
blocks times 32 dw 0
blocks_end:
vector_handler:
    iret
fail:
    mov ax,4c01h
    int 21h

; With no UMBs linked, upper-only has no eligible block. Upper-first
; must still satisfy the same request from conventional memory.
check_unlinked:
    mov ax,5800h
    int 21h
    jc fail
    push ax                     ; saved allocation strategy
    mov ax,5802h
    int 21h
    jc fail
    xor ah,ah
    push ax                     ; saved link state
    or al,al
    jz .ready
    xor bx,bx
    mov ax,5803h
    int 21h
    jc fail
.ready:
    call .probe
    pop di
    pop bx
    pushf
    mov ax,5801h
    int 21h
    jc fail
    or di,di
    jz .restored
    mov bx,di
    mov ax,5803h
    int 21h
    jc fail
.restored:
    popf
    jc fail
    ret
.probe:
    mov bx,40h
    mov ax,5801h
    int 21h
    jc .bad
    mov bx,64
    mov ah,48h
    int 21h
    jnc .bad
    cmp ax,8
    jne .bad
    or bx,bx
    jnz .bad
    mov bx,80h
    mov ax,5801h
    int 21h
    jc .bad
    mov bx,64
    mov ah,48h
    int 21h
    jc .bad
    cmp ax,0a000h
    jae .bad
    mov es,ax
    mov ah,49h
    int 21h
    push cs
    pop es
    ret
.bad:
    stc
    ret

; 26h copies the caller's PSP and handle table. 55h also makes the child
; current and duplicates only inheritable handles. Use an expanded parent JFT.
check_psp:
    mov bx,32
    mov ah,67h
    int 21h
    jc fail
    mov dx,child_name
    mov ax,3d00h
    int 21h
    jc fail
    mov [shared_handle],ax
    mov dx,self_name
    mov ax,3d80h
    int 21h
    jc fail
    mov [private_handle],ax
    mov bx,10h                  ; room for one PSP
    mov ah,48h
    int 21h
    jc fail
    mov [child_psp],ax
    mov dx,ax
    mov ah,26h
    int 21h
    mov ah,51h
    int 21h
    mov ax,cs
    cmp bx,ax
    jne fail
    mov es,[child_psp]
    mov ax,[2]
    cmp [es:2],ax
    jne fail
    push ds
    lds si,[34h]
    mov di,18h
    mov cx,20
    repe cmpsb
    pop ds
    jne fail

    mov dx,[child_psp]
    mov si,dx
    add si,10h
    mov ah,55h
    int 21h
    mov ah,51h
    int 21h
    cmp bx,[child_psp]
    jne .restore_fail
    mov es,bx
    lea ax,[bx+10h]
    cmp [es:2],ax
    jne .restore_fail
    cmp word [es:0],20cdh
    jne .restore_fail
    cmp word [es:32h],20
    jne .restore_fail
    cmp word [es:34h],18h
    jne .restore_fail
    cmp [es:36h],bx
    jne .restore_fail
    mov ax,cs
    cmp [es:16h],ax
    jne .restore_fail
    mov bx,[private_handle]
    cmp byte [es:bx+18h],0ffh
    jne .restore_fail
    mov bx,[shared_handle]
    mov dx,mz_word
    mov cx,2
    mov ah,3fh
    int 21h
    jc .restore_fail
    cmp ax,2
    jne .restore_fail
    cmp word [mz_word],'MZ'
    jne .restore_fail
    ; Release the references acquired by 55h before freeing the copied PSP.
    xor bx,bx
.close_child:
    cmp byte [es:bx+18h],0ffh
    je .next_handle
    mov ah,3eh
    int 21h
    jc .restore_fail
.next_handle:
    inc bx
    cmp bx,20
    jb .close_child
    mov bx,cs
    mov ah,50h
    int 21h
    mov es,[child_psp]
    mov ah,49h
    int 21h
    jc fail
    mov ax,[shared_handle]
    call close
    mov ax,[private_handle]
    call close
    mov bx,20
    mov ah,67h
    int 21h
    jc fail
    push ds
    pop es
    ret
.restore_fail:
    mov bx,cs
    mov ah,50h
    int 21h
    jmp fail
child_psp dw 0
shared_handle dw 0
private_handle dw 0
mz_word dw 0

; 1Fh and 32h return a DOS-owned DS:BX. These layouts boot from A:.
check_drive_dpb:
    mov ah,1fh
    int 21h
    cmp al,0
    jne fail
    cmp byte [bx],0
    jne fail
    mov si,ds
    mov di,bx
    mov dl,1
    mov ah,32h
    int 21h
    cmp al,0
    jne fail
    mov ax,ds
    cmp ax,si
    jne fail
    cmp bx,di
    jne fail
    mov dl,2
    mov ah,32h
    int 21h
    cmp al,0
    jne fail
    cmp byte [bx],1
    jne fail
    cmp word [bx+2],512
    jne fail
    push cs
    pop ds
    mov dl,0ffh
    mov ah,32h
    int 21h
    cmp al,0ffh
    jne fail
    ret

; INT 21h/53h takes DS:SI and ES:BP. Use a separate segment for the DPB
; and check both total-sector encodings against the same FAT16 geometry.
check_setdpb:
    mov bx,3
    mov ah,48h
    int 21h
    jc fail
    mov es,ax
    mov bp,4
    mov di,bp
    mov cx,dpb_size
    mov al,0a5h
    rep stosb
    mov si,test_bpb
    mov ah,53h
    int 21h
    mov si,expected_dpb
    mov di,bp
    mov cx,dpb_size
    repe cmpsb
    jne fail
    mov word [test_bpb+8],0     ; use the 32-bit count of 73,728 sectors
    mov si,test_bpb
    mov ah,53h
    int 21h
    cmp word [es:bp+13],18384   ; 1 + (73728 - 193) / 4
    jne fail
    mov ah,49h
    int 21h
    jc fail
    push ds
    pop es
    ret

test_bpb:
    dw 512                      ; sector size
    db 4                        ; sectors per cluster
    dw 1                        ; reserved sectors
    db 2                        ; FATs
    dw 512,24000                ; root entries, 16-bit total sectors
    db 0f8h
    dw 80,63,16                 ; FAT size, sectors per track, heads
    dd 0,73728                  ; hidden sectors, 32-bit total sectors
expected_dpb:
    dw 0a5a5h,512               ; drive/unit preserved, sector size
    db 3,2                      ; cluster mask and shift
    dw 1                        ; first FAT
    db 2
    dw 512,193,5952,80,161      ; root entries, data start, max cluster, FAT size, root start
    dd 0a5a5a5a5h               ; driver address preserved
    db 0f8h,0a5h                ; media, access flag
    dd 0a5a5a5a5h               ; next DPB preserved
    dw 0,0ffffh                 ; next free cluster, unknown free count
dpb_size equ $-expected_dpb
; Multiplex drive services keep the application stack. The dispatcher takes
; the caller's AX from the word pushed before INT 2Fh.
check_drive_mapping:
    ; The 1222h lookup reads SS:SI. A terminal FF row leaves the extended
    ; error fields untouched and advances SI by four, even with a foreign DS.
    push ds
    mov ax,0ffffh
    push ax
    push ax
    mov si,sp
    xor ax,ax
    mov ds,ax
    push ax
    mov ax,1222h
    int 2fh
    pop bx
    pop bx
    pop bx
    cmp si,sp
    mov bx,ds
    pop ds
    jne fail
    or bx,bx
    jnz fail
    push ds
    mov ax,1                    ; zero-based B: -> DS:SI CDS
    push ax
    mov ax,1217h
    int 2fh
    pop bx
    jc fail
    cmp word [si],'B:'
    jne fail
    mov bx,ds
    mov dx,si
    pop ds
    mov ax,'B'                  ; reset the selected scratch drive to its root
    push ax
    mov ax,121fh
    int 2fh
    pop ax
    jc fail
    mov ax,es
    cmp ax,bx
    jne fail
    cmp di,dx
    jne fail
    cmp word [es:di+2],5ch      ; backslash and terminator
    jne fail
    mov ax,2                    ; one-based B: -> zero-based drive number
    push ax
    mov ax,1219h
    int 2fh
    pop bx
    jc fail
    cmp al,1
    jne fail
    mov ax,26                   ; Z: is beyond LASTDRIVE
    push ax
    mov ax,1219h
    int 2fh
    pop bx
    jnc fail
    cmp al,15
    jne fail
    ; A server IOCTL drive-attribute query takes no caller buffer.
    ; Changing DS must never turn an absent physical drive into a valid one.
    mov [server_query+14],ds
    mov cx,16
server_drive_query:
    push cx
    mov dx,server_query
    mov ax,5d00h
    int 21h
    push cs                     ; server dispatch returns the DPL's DS
    pop ds
    pop cx
    jnc fail
    cmp ax,15
    jne fail
    inc word [server_query+12]
    loop server_drive_query
    ; On success redispatch must return the same DX as a direct drive query.
    mov bx,1
    mov ax,4409h
    int 21h
    jc fail
    push dx
    mov [server_query+2],bx
    mov [server_query+12],ds
    mov dx,server_query
    mov ax,5d00h
    int 21h
    pop bx
    jc fail
    cmp dx,bx
    jne fail
    ret

; Recover every field of an extended error set by a server.
check_server:
    mov dx,error_dpl
    mov ax,5d0ah
    int 21h
    xor bx,bx
    mov ah,59h
    int 21h
    cmp ax,32
    jne fail
    cmp bx,0801h
    jne fail
    cmp ch,2
    jne fail
    mov ax,es
    cmp ax,1234h
    jne fail
    cmp di,5678h
    jne fail
    ; The redirector reads the original spool operation above its INT frame.
    mov ax,352fh
    int 21h
    mov [old_mpx],bx
    mov [old_mpx+2],es
    mov dx,spool_handler
    mov ax,252fh
    int 21h
    mov ah,0dh                  ; disk reset notifies the redirector once
    int 21h
    mov dx,0ffffh               ; these three calls take no DPL
    mov ax,5d07h
    int 21h
    pushf
    mov ax,5d08h
    int 21h
    pushf
    mov ax,5d09h
    int 21h
    pushf
    push ax
    push ds
    lds dx,[old_mpx]
    mov ax,252fh
    int 21h
    pop ds
    pop ax
    popf
    jnc fail
    cmp ax,5
    jne fail
    popf                        ; 5D08h and 5D07h both succeeded
    jc fail
    popf
    jc fail
    cmp byte [flush_seen],1
    jne fail
    cmp byte [next_spool],0ah
    jne fail
    ret
spool_handler:
    cmp ax,1120h
    jne .spool
    inc byte [cs:flush_seen]
    jmp .chain
.spool:
    cmp ax,1125h
    jne .chain
    push bp
    mov bp,sp
    mov ax,[bp+8]
    cmp ah,5dh
    jne .error
    cmp al,[cs:next_spool]
    jne .error
    inc byte [cs:next_spool]
    cmp al,9
    je .error
    and word [bp+6],0fffeh
    pop bp
    iret
.error:
    mov ax,5
    or word [bp+6],1
    pop bp
    iret
.chain:
    jmp far [cs:old_mpx]

check_handles:
    call check_ioctl
    push bx                     ; preserve the original open handle
    mov bx,32
    mov ah,67h
    int 21h
    jc fail
    pop bx
    mov cx,25                   ; force a duplicate into the enlarged table
    mov ah,46h
    int 21h
    jc fail
    push bx
    mov bx,0ffffh               ; a bad source must leave handle 25 usable
    mov ah,46h
    int 21h
    jnc fail
    cmp ax,6
    jne fail
    mov bx,25
    mov ax,5700h
    int 21h
    jc fail
    mov cx,bx                   ; duplicating an open handle onto itself
    mov ah,46h
    int 21h
    jc fail
    mov cx,6241h
    mov dx,285dh
    mov ax,5701h                ; timestamp through the duplicate
    int 21h
    jc fail
    mov bx,20
    mov ah,67h                  ; shrinking would discard a live handle
    int 21h
    jnc fail
    cmp ax,4
    jne fail
    ; NLS multiplex callers retain the application stack. Use a duplicate
    ; so a read, a 32-bit seek and a close exercise all three entries.
    mov bx,25
    mov dx,flatname
    mov cx,1
    mov ax,1229h                ; read at EOF
    push ax
    int 2fh
    pop di
    jc fail
    or ax,ax
    jnz fail
    xor bp,bp                   ; seek from start
    mov cx,1
    mov dx,1234h
    mov ax,1228h
    push ax
    int 2fh
    pop di
    jc fail
    cmp dx,1
    jne fail
    cmp ax,1234h
    jne fail
    mov ax,1227h
    push ax
    int 2fh
    pop di
    jc fail
    mov ax,1229h                ; read from closed handle
    push ax
    int 2fh
    pop di
    jnc fail
    cmp ax,6
    jne fail
    mov bx,20
    mov ah,67h
    int 21h
    jc fail
    mov bx,25
    mov ah,68h                  ; committing the closed handle must fail
    int 21h
    jnc fail
    cmp ax,6
    jne fail
    pop bx
    mov ax,5700h
    int 21h
    jc fail
    cmp cx,6241h
    jne fail
    cmp dx,285dh
    jne fail
    ret
; Duplicate one file to fill the process table. Then grow that table and
; open NUL repeatedly to fill the system table with a process slot to spare.
check_handle_limits:
    push bx
    ; Count free JFNs directly in this process's PSP handle table.
    mov cx,[32h]
    cmp cx,20                   ; check_handles restored the default size
    jne fail
    les di,[34h]
    xor bp,bp
.count_handles:
    cmp byte [es:di],0ffh
    jne .next_handle
    inc bp
.next_handle:
    inc di
    loop .count_handles
    xor si,si
.dup:
    mov ah,45h
    int 21h
    jc .dup_full
    push ax
    inc si
    cmp si,20
    jb .dup
    jmp fail
.dup_full:
    cmp ax,4
    jne fail
    cmp si,bp
    jne fail
    or si,si
    jz fail
.close_dups:
    pop ax
    call close
    dec si
    jnz .close_dups
    mov bx,48
    mov ah,67h
    int 21h
    jc fail
    ; Count unused SFT entries across all blocks, including FILES= extensions.
    mov ah,52h
    int 21h
    les bx,[es:bx+4]            ; SYSI_SFT in the DOS list of lists
    xor bp,bp
.sft_block:
    mov cx,[es:bx+4]            ; SFCount
    lea di,[bx+6]               ; SFTable
    jcxz .next_block
.count_files:
    cmp word [es:di],0          ; sf_ref_count
    jne .next_file
    inc bp
.next_file:
    add di,59                   ; size of the DOS 4 sf_entry (asminc/sf.inc)
    loop .count_files
.next_block:
    les bx,[es:bx]              ; SFLink
    cmp bx,0ffffh
    jne .sft_block
.open:
    mov dx,nul_name
    mov ax,3d00h
    int 21h
    jc .sft_full
    push ax
    inc si
    cmp si,48
    jb .open
    jmp fail
.sft_full:
    cmp ax,4
    jne fail
    cmp si,bp
    jne fail
    or si,si
    jz fail
    pop bx
    push bx
    mov ah,45h                  ; reuses an SFT and must still succeed
    int 21h
    jc fail
    call close
.close_files:
    pop ax
    call close
    dec si
    jnz .close_files
    mov bx,20
    mov ah,67h
    int 21h
    jc fail
    mov bx,0ffffh               ; both multiplex lookups use our application stack
    mov ax,1220h
    push ax
    int 2fh
    pop dx
    jnc fail
    cmp al,6
    jne fail
    mov bx,0ffffh
    mov ax,1216h
    push ax
    int 2fh
    pop dx
    jnc fail
    pop bx
    ret
; BX is an open disk file. Exercise handle, drive and driver-packet IOCTLs.
check_ioctl:
    push bx
    mov ax,4400h
    int 21h
    jc fail
    test dl,80h                 ; a file, not a character device
    jnz fail
    mov bx,0ffffh
    mov ax,4400h
    int 21h
    jnc fail
    cmp ax,6
    jne fail
    mov bx,26                   ; LASTDRIVE=E on the scratch boot
    mov ax,4408h
    int 21h
    jnc fail
    cmp ax,15
    jne fail
    mov bx,2                    ; B: is a 1.44 MB floppy
    mov ax,4409h
    int 21h
    jc fail
    test dx,1000h
    jnz fail
    mov cx,0860h                ; get default device parameters
    mov dx,ioctl_packet
    mov ax,440dh
    int 21h
    jc fail
    cmp word [ioctl_packet+7],512
    jne fail
    mov word [ioctl_packet+7],0
    push ds
    mov bp,0dh                  ; multiplex IOCTL uses BP for the subfunction
    mov ax,122bh
    push ax
    int 2fh
    pop di
    pop ds
    jc fail
    cmp word [ioctl_packet+7],512
    jne fail
    pop bx
    ret
xopen:
    mov ax,6c00h
    mov bx,2
    xor cx,cx
    mov si,pathname
    int 21h
    ret
close:
    mov bx,ax
    mov ah,3eh
    int 21h
    jc fail
    ret
child_block dw 0,80h,0,5ch,0,6ch,0,0,0,0,0
child_stage db 0
saved_sp dw 0
self_name db 'A:\HMASVC.COM',0
counted_name db 'A:\WIN200.BIN',0
persistent_name db 'A:\IBMCACHE.COM',0
child_paths dw self_name,self_name,self_name,self_name,counted_name,persistent_name
status dw 0,0,035ah,0300h,0,0
tail db 1,'0',13
     times 125 db 0
child_name db 'A:\SVCCHILD.EXE',0
missing_name db 'A:\NOSUCH.EXE',0
overlay_name db 'A:\SVCOVL.EXE',0
short_overlay db 'A:\SHORT.OVL',0
overlay_block dw 0,0
directory db 'B:\SVCDIR',0
broot db 'B:\',0
renamed_dir db 'B:\SVCDIR2',0
current_path times 64 db 0ffh
server_query dw 4409h,26,0,0,0,0,0,0,0,0,0
error_dpl dw 32,0801h,0200h,0,0,5678h,0,1234h,0,0,0
old_mpx dd 0
next_spool db 7
flush_seen db 0
ioctl_packet times 256 db 0
pathname db 'B:\SVCDIR\..\SVCTEST.TMP',0
flatname db 'B:\SVCTEST.TMP',0
nul_name db 'NUL',0
okmsg db 'HMA SERVICES PASS',13,10,'$'
times 256 db 0
stacktop:
