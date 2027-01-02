; Load a CMD file and build its base page. Handler contract: see entry.asm.
BDOS_COMPONENT  equ 1
include bdos.inc

BDOS segment word public 'BDOS'
assume cs:BDOS,ds:nothing,es:nothing,ss:nothing

extrn set_dta:near
extrn mem_claim:near

public prog_load

; CMD header: eight group descriptors
GROUPS          equ 8
GROUP_SIZE      equ 9
G_FORM          equ 0                   ; 0 unused, 1 code, 2 data ... 9 shared code
G_LENGTH        equ 1                   ; paragraphs in the file
G_BASE          equ 3                   ; absolute address, 0 if relocatable
G_MIN           equ 5
G_MAX           equ 7                   ; 0 = same as the minimum
CODE_GROUP      equ 1
DATA_GROUP      equ 2
SHARED_CODE     equ 9

PARAGRAPH       equ 16
BASE_PAGE       equ 10h                 ; paragraphs
CHUNK           equ 800h                ; paragraphs per DOS read

even
min_total       dw 0
max_total       dw 0
spare           dw 0
next_base       dw 0
base_group      dw 0
header          dw 0                    ; CMD header and FCB, on the stack while loading
load_fcb        dw 0

; DS:DX = open FCB. Returns the base page segment, or FFFFh if the file is not
; a relocatable CMD file or does not fit. Like CP/M-86, a file shorter than its
; header says is not detected.
prog_load proc near
        mov si,dx
        push cs
        pop es
        sub sp,FCB_BYTES+2
        mov di,sp
        mov load_fcb,di
        mov cx,F_EXTENT
copy_name:                              ; drive and name, without attributes
        lodsb
        and al,7Fh
        stosb
        loop copy_name
        mov cx,FCB_BYTES+2-F_EXTENT
        xor al,al
        rep stosb
        push cs
        pop ds
        sub sp,RECORD_BYTES
        mov dx,sp
        mov header,dx
        mov ah,1Ah
        int 21h
        mov dx,load_fcb                 ; the caller's may be closed
        mov ah,0Fh
        mov bx,-1
        int 21h
        or al,al
        jnz not_open                    ; closing it would make DOS read drive A
        mov bx,dx
        mov word ptr [bx+F_RECORD_SIZE],PARAGRAPH
        mov cx,RECORD_BYTES/PARAGRAPH
        call read_file
        cmp cx,RECORD_BYTES/PARAGRAPH
        jne load_failed
        call measure
        jc load_failed
        call fit_base_page
        jc load_failed
        mov bx,max_total
        call mem_claim
        jnc allocated
        cmp bx,min_total
        jb load_failed
        call mem_claim
        jc load_failed
allocated:
        mov next_base,ax
        sub bx,min_total
        mov spare,bx
        mov si,header
        mov cx,GROUPS
load_next:
        push cx
        cmp byte ptr [si+G_FORM],0
        je loaded
        call place_group
        call read_group
loaded:
        pop cx
        add si,GROUP_SIZE
        loop load_next
        call fill_base_page
        jmp short end_load
load_failed:
        mov ax,-1
end_load:
        mov bx,ax
        mov dx,load_fcb
        mov ah,10h
        int 21h
not_open:                               ; BX = result
        add sp,RECORD_BYTES+FCB_BYTES+2
        call set_dta
        mov ax,bx
        ret
prog_load endp

read_file proc near                     ; CX paragraphs to the DTA
        mov dx,load_fcb
        mov ah,27h
        int 21h
        ret
read_file endp

; Add up the group sizes and find the group that holds the base page. Replace
; each maximum below the minimum. CF=1 if the header cannot be loaded.
measure proc near
        xor ax,ax
        mov min_total,ax
        mov max_total,ax
        mov base_group,ax
        mov si,header
        mov cx,GROUPS
measure_next:
        mov al,[si+G_FORM]
        or al,al
        jz measured
        cmp al,SHARED_CODE
        ja bad_header
        jne check_data
        mov byte ptr [si+G_FORM],CODE_GROUP
check_data:
        cmp al,DATA_GROUP
        je is_base
        cmp base_group,0
        jne check_base
is_base:
        mov base_group,si               ; the data group, else the first one
check_base:
        cmp word ptr [si+G_BASE],0
        jne bad_header                  ; absolute groups are not supported
        mov ax,[si+G_MIN]
        cmp ax,[si+G_LENGTH]
        jae min_known
        mov ax,[si+G_LENGTH]
        mov [si+G_MIN],ax
min_known:
        cmp ax,[si+G_MAX]
        jbe max_known
        mov [si+G_MAX],ax
max_known:
        add min_total,ax
        jc bad_header
        mov ax,[si+G_MAX]
        add max_total,ax
        jnc measured
        mov max_total,-1
measured:
        add si,GROUP_SIZE
        loop measure_next
        cmp min_total,1                 ; CF=1 if there is nothing to load
        ret
bad_header:
        stc
        ret
measure endp

; Make the group with the base page large enough for it. CF=1 if the total then
; passes 1 MB.
fit_base_page proc near
        mov si,base_group
        mov ax,BASE_PAGE
        cmp [si+G_MAX],ax
        jae maximum_known
        mov [si+G_MAX],ax
maximum_known:
        sub ax,[si+G_MIN]
        jbe base_page_fits
        add [si+G_MIN],ax
        add min_total,ax
        jc too_large
        add max_total,ax
        jnc base_page_fits
        mov max_total,-1
base_page_fits:
        clc
too_large:
        ret
fit_base_page endp

; Give the group at SI its minimum and as much of the spare memory as it
; accepts. G_MAX becomes its size and G_BASE its segment.
place_group proc near
        mov ax,[si+G_MAX]
        sub ax,[si+G_MIN]
        cmp ax,spare
        jbe take_spare
        mov ax,spare
take_spare:
        sub spare,ax
        add ax,[si+G_MIN]
        mov [si+G_MAX],ax
        mov bx,next_base
        mov [si+G_BASE],bx
        add next_base,ax
        ret
place_group endp

read_group proc near
        mov di,[si+G_LENGTH]
        mov bx,[si+G_BASE]
read_next:
        or di,di
        jz group_read
        push ds
        mov ds,bx
        xor dx,dx
        mov ah,1Ah
        int 21h
        pop ds
        mov cx,CHUNK
        cmp di,cx
        jae read_chunk
        mov cx,di
read_chunk:
        sub di,cx
        add bx,cx
        call read_file
        jmp read_next
group_read:
        ret
read_group endp

; Returns AX = base page segment.
fill_base_page proc near
        mov si,base_group
        mov es,[si+G_BASE]
        xor di,di
        mov cx,BP_ENTRIES/2
        xor ax,ax
        rep stosw
        mov si,header
        mov cx,GROUPS
describe_next:
        mov al,[si+G_FORM]
        or al,al
        jz described
        dec al
        mov ah,BP_ENTRY
        mul ah
        mov di,ax
        mov ax,[si+G_BASE]
        mov es:[di+BP_BASE],ax
        call store_length
described:
        add si,GROUP_SIZE
        loop describe_next
        mov si,base_group
        cmp byte ptr [si+G_FORM],DATA_GROUP
        je separate_data
        mov byte ptr es:[BP_8080],1
        mov di,BP_ENTRY                 ; the data entry gets only the length
        call store_length
separate_data:
        mov ax,es
        ret
fill_base_page endp

; Store the offset of the last byte of the group at SI in ES:[DI].
store_length proc near
        mov ax,[si+G_MAX]
        mov dx,PARAGRAPH
        mul dx
        sub ax,1
        sbb dx,0
        mov es:[di+BP_LAST],ax
        mov es:[di+BP_LAST+2],dl
        ret
store_length endp

BDOS ends
end
