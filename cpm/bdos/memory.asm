; Memory functions. Memory comes from DOS and belongs to the launcher's process.
; If the launcher ends, DOS releases it. Handler contract: see entry.asm.
BDOS_COMPONENT  equ 1
include bdos.inc

BDOS segment word public 'BDOS'
assume cs:BDOS,ds:nothing,es:nothing,ss:nothing

public mem_largest,mem_allocate,mem_largest_at,mem_allocate_at,mem_free
public mem_free_all,mem_begin,mem_keep_image,mem_claim

; Memory control block of functions 53-58, at DS:DX
M_BASE          equ 0
M_LENGTH        equ 2
M_EXTENT        equ 4

MAX_BLOCKS      equ 8                   ; as on CP/M-86

; DOS memory header, in the paragraph before the block
H_MARK          equ 0
H_LAST          equ 'Z'
H_OWNER         equ 1                   ; PSP, 0 if free
H_SIZE          equ 3

even
blocks          dw MAX_BLOCKS dup (0)   ; segments, in allocation order
block_count     dw 0                    ; bytes used in the table
program_blocks  dw 0                    ; of these, the program's own image

; A new launcher starts. DOS has released the memory of the previous one, which
; may have ended without returning here.
mem_begin proc near
        mov block_count,0
        ret
mem_begin endp

mem_keep_image proc near                ; the blocks so far are the program
        mov ax,block_count
        mov program_blocks,ax
        ret
mem_keep_image endp

; Allocate BX paragraphs. CF=0 and AX=segment, or CF=1 and BX=largest block.
mem_claim proc near
        mov ah,48h
        int 21h
        jc allocate_done
        push bx
        mov bx,block_count
        cmp bx,MAX_BLOCKS*2
        je table_full
        mov blocks[bx],ax
        add block_count,2
        pop bx
        clc
allocate_done:
        ret
table_full:
        mov es,ax
        mov ah,49h
        int 21h
        pop bx
        xor bx,bx
        stc
        ret
mem_claim endp

mem_allocate proc near
        mov si,dx
        mov bx,[si+M_LENGTH]
        or bx,bx
        jz mem_failed
        call mem_claim
        jc mem_failed
        mov [si+M_BASE],ax
mem_done:
        mov byte ptr [si+M_EXTENT],0    ; no further regions
        xor ax,ax
        ret
mem_failed:
        mov ax,0FFh
        ret
mem_allocate endp

; Report the largest block up to the requested length, without allocating it.
mem_largest proc near
        mov si,dx
        mov bx,[si+M_LENGTH]
        or bx,bx
        jz mem_failed
        mov ah,48h
        int 21h
        jnc block_known
        or bx,bx
        jz mem_failed
        mov ah,48h
        int 21h
        jc mem_failed
block_known:
        mov [si+M_BASE],ax
        mov [si+M_LENGTH],bx
        mov es,ax
        mov ah,49h
        int 21h
        jmp mem_done
mem_largest endp

; Report the free memory from a given address up to the requested length.
mem_largest_at proc near
        mov si,dx
        call find_free
        jc mem_failed
        cmp [si+M_LENGTH],bx
        jbe mem_done
        mov [si+M_LENGTH],bx
        jmp mem_done
mem_largest_at endp

mem_allocate_at proc near
        mov si,dx
        cmp block_count,MAX_BLOCKS*2
        je mem_failed
        call find_free
        jc mem_failed
        mov cx,[si+M_LENGTH]
        cmp cx,bx
        ja mem_failed
        mov ah,62h                      ; claim the whole free block
        int 21h
        mov ax,es
        dec ax
        mov es,ax
        mov es:[H_OWNER],bx
        inc ax
        mov es,ax
        cmp dx,ax
        je at_start
        call split_block
        mov ah,49h                      ; the memory below
        int 21h
        jmp short keep_block
at_start:
        mov bx,cx
        mov ah,4Ah
        int 21h
keep_block:
        mov bx,block_count
        mov blocks[bx],dx
        add block_count,2
        jmp mem_done
mem_allocate_at endp

; Find the free DOS block above the launcher that holds the start of the region
; at SI. ES = the block, DX = the region's base, BX = free paragraphs from
; there. CF=1 if there is none or the region has no length.
find_free proc near
        mov dx,[si+M_BASE]
        cmp word ptr [si+M_LENGTH],1
        jb none_free
        mov bx,-1                       ; fails, but joins adjacent free blocks
        mov ah,48h
        int 21h
        mov ah,62h
        int 21h
        mov ax,bx
check_block:
        dec ax
        mov es,ax
        inc ax
        mov bx,es:[H_SIZE]
        add bx,ax                       ; end, and next header
        cmp word ptr es:[H_OWNER],0
        jne step_block
        cmp dx,ax
        jb step_block
        cmp dx,bx
        jb in_block
step_block:
        mov ax,bx
        inc ax
        cmp byte ptr es:[H_MARK],H_LAST
        jne check_block
        stc
none_free:
        ret
in_block:
        mov es,ax
        sub bx,dx
        ret
find_free endp

; Split the block ES at segment DX. CX = paragraphs to keep above, which become
; a block of their own. Its header takes the last paragraph below.
split_block proc near
        push ds
        mov ax,es
        mov bx,dx
        sub bx,ax
        dec bx                          ; paragraphs to keep below
        dec ax
        mov ds,ax
        push word ptr ds:[H_OWNER]
        mov ah,4Ah
        int 21h
        mov ax,dx
        dec ax
        mov ds,ax
        pop word ptr ds:[H_OWNER]
        push es
        mov es,dx
        mov bx,cx
        mov ah,4Ah
        int 21h
        pop es
        pop ds
        ret
split_block endp

; Extent FFh frees everything the program allocated itself. Otherwise free a
; whole block, or the start or end of one.
mem_free proc near
        mov si,dx
        cmp byte ptr [si+M_EXTENT],0FFh
        jne free_region
        mov cx,program_blocks
        jmp free_down_to
free_region:
        mov dx,[si+M_BASE]
        mov cx,[si+M_LENGTH]
        jcxz free_failed
        add cx,dx                       ; end of the region
        jc free_failed
        mov di,block_count
find_block:
        or di,di
        jz free_failed
        dec di
        dec di
        mov ax,blocks[di]
        cmp dx,ax
        jb find_block
        mov es,ax
        push ax
        dec ax
        mov ds,ax
        pop ax
        add ax,ds:[H_SIZE]              ; end of the block
        cmp cx,ax
        je free_end
        ja find_block
        cmp dx,blocks[di]
        jne free_failed                 ; the middle
        mov dx,cx                       ; free the start
        mov cx,ax
        sub cx,dx
        call split_block
        mov blocks[di],dx
        mov ah,49h
        int 21h
        xor ax,ax
        ret
free_failed:
        jmp mem_failed
free_end:
        mov bx,es
        sub dx,bx                       ; paragraphs to keep
        jz free_block
        mov bx,dx
        mov ah,4Ah
        int 21h
        jc free_failed
        xor ax,ax
        ret
free_block:
        mov ah,49h
        int 21h
        jc free_failed
        sub block_count,2
        cmp di,program_blocks
        jae close_gap
        sub program_blocks,2
close_gap:
        cmp di,block_count
        jae freed
        mov ax,blocks[di+2]
        mov blocks[di],ax
        inc di
        inc di
        jmp close_gap
freed:
        xor ax,ax
        ret
mem_free endp

mem_free_all proc near
        xor cx,cx
        mov program_blocks,cx
free_down_to:                           ; CX = table size to keep, in bytes
        mov di,block_count
        cmp di,cx
        jbe freed
        dec di
        dec di
        mov block_count,di
        mov es,blocks[di]
        mov ah,49h
        int 21h
        jmp free_down_to
mem_free_all endp

BDOS ends
end
