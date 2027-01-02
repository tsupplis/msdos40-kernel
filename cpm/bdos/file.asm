; FCB functions. The caller's FCB goes straight to DOS, which uses the same
; record addressing. Only the differences between the systems are handled here.
;
; Handler contract: see entry.asm. DS:DX is the caller's FCB.
BDOS_COMPONENT  equ 1
include bdos.inc

BDOS segment word public 'BDOS'
assume cs:BDOS,ds:nothing,es:nothing,ss:nothing

extrn drive_protected:near,drive_number:near
extrn set_dta:near,dma_pointer:near,current_user:near
extrn report_read_only:near,report_file_read_only:near

public fcb_restore,fcb_plain,fcb_close,fcb_change,fcb_open,fcb_make,fcb_read
public fcb_write,fcb_size,fcb_attributes,search_first,search_next

; FCB offsets
NAME_SIZE       equ 11
F_SIZE          equ 16                  ; DOS, two words
F_HANDLE        equ 24                  ; DOS, reserved
F_RECORD        equ 32

CLOSED          equ 0FFFFh              ; our mark in F_HANDLE

; DOS directory entry, after the drive byte of a search result
D_NAME          equ 1
D_ATTRIBUTE     equ 12
D_SIZE          equ 29

SEARCH_BYTES    equ 2*(FCB_BYTES+2)

EOF_CHAR        equ 1Ah
ANY_EXTENT      equ '?'

even
attributes      dw 0                    ; bits taken from the names in this FCB
fcb_offset      dw 0                    ; a far pointer
fcb_segment     dw 0
records         dw 0                    ; size of the file found
extent          dw 0                    ; extent returned last
next_block      dw 0                    ; block number for the next entry
wanted          db 0                    ; extent searched for
path            db 'd:filename.typ',0
search_fcb      db FCB_BYTES+1 dup (0)
found           db FCB_BYTES+1 dup (0)

; Make the FCB acceptable to DOS: a plain drive number, no attribute bits in
; the names and 128-byte records. Returns SI=DX. Changes BX and DI.
prepare proc near
        mov si,dx
        and byte ptr [si],1Fh
        cmp cl,BDOS_RENAME
        jne clear_name
        lea bx,[si+F_NEW_NAME+1]
        call clear_bits
clear_name:
        lea bx,[si+1]
        call clear_bits
        mov attributes,di
        mov fcb_offset,si
        mov fcb_segment,ds
        mov word ptr [si+F_RECORD_SIZE],RECORD_BYTES
        ret
prepare endp

; Move bit 7 of the 11 characters at DS:BX to DI, the last one to bit 0.
clear_bits proc near
        xor di,di
        mov ax,NAME_SIZE
clear_next:
        shl byte ptr [bx],1
        rcl di,1
        shr byte ptr [bx],1
        inc bx
        dec ax
        jnz clear_next
        ret
clear_bits endp

; After every function: give the program's FCB the attribute bits back that
; PREPARE removed. Preserves AX.
fcb_restore proc near
        xor di,di
        xchg di,attributes
        or di,di
        jz restored
        lds si,dword ptr fcb_offset
        add si,NAME_SIZE
restore_next:
        shr di,1
        jnc no_attribute
        or byte ptr [si],80h
no_attribute:
        dec si
        or di,di
        jnz restore_next
restored:
        ret
fcb_restore endp

; Prepare an FCB for a function that changes the disk. CF=1 if function 28
; protects the drive. That is reported and ends the program.
prepare_change proc near
        call prepare
        mov al,[si]
        call drive_protected
        jnc may_change
        call report_read_only
        stc
may_change:
        ret
prepare_change endp

fcb_change proc near
        call prepare_change
        jc change_done
        cmp cl,19
        jne change
        call find_protected
        mov dx,si
        jz refuse
change:
        call call_dos
; A change that failed because the file is protected ends the program.
explain_failure:                        ; AX = result, SI = FCB
        or al,al
        jz change_done
        push ax
        call get_attributes
        pop ax
        jc change_done
        test cl,1
        jz change_done
refuse:
        mov al,[si]
        call drive_number
        jmp report_file_read_only
change_done:
        ret
fcb_change endp

; ZF=1 if the FCB at SI, which may have wildcards, names a read-only file. DOS
; skips these in a delete and CP/M refuses it. Preserves CX, SI and DS.
find_protected proc near
        push cx
        push si
        push ds
        sub sp,SEARCH_BYTES             ; an FCB and its result
        mov di,sp
        push ss
        pop es
        mov cx,NAME_SIZE+1
        rep movsb
        push ss
        pop ds
        mov dx,sp
        add dx,FCB_BYTES+2
        mov ah,1Ah
        int 21h
        mov bx,dx
        mov dx,sp
        mov ah,11h
next_match:
        int 21h
        or al,al
        jnz none_protected
        mov ah,12h
        test byte ptr [bx+D_ATTRIBUTE],1
        jz next_match
        xor ax,ax
none_protected:
        pushf
        call set_dta
        popf
        lahf
        add sp,SEARCH_BYTES
        sahf
        pop ds
        pop si
        pop cx
        ret
find_protected endp

fcb_plain proc near
        call prepare
call_dos:
        mov ah,cl
        int 21h
        xor ah,ah
        ret
fcb_plain endp

; CP/M programs may use an FCB after closing it. DOS refuses that with SHARE
; loaded, so a closed FCB is marked and opened again when it is next used.
fcb_close proc near
        call prepare
        call reopen
        jnz close_done
        call call_dos
        or al,al
        jnz close_done
        mov word ptr [si+F_HANDLE],CLOSED
close_done:
        ret
fcb_close endp

; Open the FCB at SI again if it is marked closed, keeping its position.
; AX=0 and ZF=1 unless that fails. Preserves CX and DX.
reopen proc near
        xor ax,ax
        cmp word ptr [si+F_HANDLE],CLOSED
        je open_again
        or ax,ax
        ret
open_again:
        push word ptr [si+F_EXTENT]
        call dos_open
        pop word ptr [si+F_EXTENT]
        ret
reopen endp

; DOS open of the FCB at SI, keeping the current record and the drive, where DOS
; replaces 0 by the current one. AX=0 and ZF=1 if successful.
dos_open proc near
        mov ah,0Fh
open_or_make:                           ; AH = DOS function
        push word ptr [si+F_RECORD]
        mov al,[si]
        push ax
        int 21h
        pop bx
        mov [si],bl
        pop word ptr [si+F_RECORD]
        xor ah,ah
        or al,al
        ret
dos_open endp

; Continue sequential access at the random record of the FCB at SI. DOS does
; this itself, emu2 does not.
follow_random proc near
        mov ax,[si+F_RANDOM]
        mov bl,[si+F_RANDOM+2]
        mov bh,al
        and bh,7Fh
        mov [si+F_RECORD],bh
        shl ax,1
        rcl bl,1
        mov al,ah
        mov ah,bl
        mov [si+F_EXTENT],ax            ; the DOS block: 128 records
        ret
follow_random endp

fcb_size proc near
        call prepare
        mov word ptr [si+F_RANDOM],0
        mov byte ptr [si+F_RANDOM+2],0
        jmp call_dos
fcb_size endp

; DOS opens the whole file at extent 0. Keep the extent the caller asked for
; and, like CP/M, fail if the file does not reach it.
fcb_open proc near
        call prepare
        call open_extent
        jnz open_done
        mov ax,[si+F_SIZE]
        mov dx,[si+F_SIZE+2]
        call size_in_records
        mov cl,7
        xor bh,bh
        shl bx,cl                       ; records before this extent
        sub ax,bx
        jc no_extent
        jnz has_records
        or bx,bx
        jnz no_extent
has_records:
        cmp ax,RECORD_BYTES
        jbe count_known
        mov ax,RECORD_BYTES
count_known:
        xchg al,ah
        mov attributes,0                ; those of the file replace them
        mov [si+F_RECORD_SIZE],ax       ; S2 and RC, until the next function
        call get_attributes
        jc opened
        test cl,1
        jz opened
        or byte ptr [si+F_TYPE],80h     ; T1'
opened:
        xor ax,ax
open_done:
        ret
no_extent:
        mov ax,0FFh
        ret
fcb_open endp

; Open DS:SI, restoring its extent, which is returned in BL. AX=0 and ZF=1 if
; successful.
open_extent proc near
        mov ah,0Fh
with_extent:                            ; AH = DOS function
        mov bl,[si+F_EXTENT]
        push bx
        mov dx,si
        call open_or_make
        pop bx
        mov [si+F_EXTENT],bl
        jnz open_failed
        xor ax,ax
open_failed:
        ret
open_extent endp

; CP/M adds one extent to the directory. DOS creates an empty file, which
; would lose the data of earlier extents.
fcb_make proc near
        call prepare_change
        jc made
        cmp byte ptr [si+F_EXTENT],0
        je make_file
        call open_extent
        jz made
make_file:
        mov ah,16h
        call with_extent
made:
        ret
fcb_make endp

; ZF=1 unless function CL takes a random record and that of the FCB at SI is
; above 65535. AX is then the CP/M error.
check_random proc near
        cmp cl,33
        jb in_range
        mov ax,6
        cmp byte ptr [si+F_RANDOM+2],0
        ret
in_range:
        cmp al,al
        ret
check_random endp

; DOS fills a short last record with zeros and returns 3. CP/M text ends at 1Ah.
fcb_read proc near
        call prepare
        call check_random
        jne read_done
        call reopen
        jnz read_done
        cmp cl,33
        jne read_record
        call follow_random
read_record:
        call call_dos
        cmp al,3
        jne read_done
        mov bx,[si+F_SIZE]
        and bx,RECORD_BYTES-1
        call dma_pointer
        add di,bx
        mov cx,RECORD_BYTES
        sub cx,bx
        mov al,EOF_CHAR
        rep stosb
        xor ax,ax
read_done:
        ret
fcb_read endp

fcb_write proc near
        call prepare_change
        jc write_done
        call check_random
        jne write_done
        call reopen
        jnz write_done
        cmp cl,21
        je write_record
        cmp cl,40
        jne write_random
        call zero_gap
        mov cl,34
write_random:
        call follow_random
write_record:
        call call_dos
        call explain_failure
        cmp al,1                        ; disk full is 2 on CP/M
        jne write_done
        inc ax
write_done:
        ret
fcb_write endp

; DX:AX = a size in bytes. Returns AX = the size in records, rounded up and at
; most 65535: CP/M files end at 8 MiB. Changes CX and DX.
size_in_records proc near
        add ax,RECORD_BYTES-1
        adc dx,0
        mov cx,7
to_records:
        shr dx,1
        rcr ax,1
        loop to_records
        or dx,dx
        jz size_known
        mov ax,-1
size_known:
        ret
size_in_records endp

; Write zeros from the end of the file up to the random record of the FCB at
; SI. DOS would leave old disk data there. A full disk also fails the write
; that follows. Returns DX=SI and the random record unchanged.
zero_gap proc near
        mov ax,[si+F_SIZE]
        mov bx,ax
        mov dx,[si+F_SIZE+2]
        call size_in_records
        mov cx,ax                       ; first record past the end
        mov di,[si+F_RANDOM]
        sub sp,RECORD_BYTES
        mov dx,sp
        push ds
        push ss
        pop ds
        mov ah,1Ah
        int 21h
        pop ds
        and bx,RECORD_BYTES-1
        jz fill_buffer
        cmp di,cx
        jb gap_filled                   ; nothing lies between
        mov [si+F_RANDOM],cx            ; complete the short last record
        dec word ptr [si+F_RANDOM]
        mov dx,si
        mov ah,21h                      ; DOS adds zeros
        int 21h
        cmp al,3                        ; a short record
        jne gap_filled
        mov ah,22h
        int 21h
fill_buffer:
        push cx
        push di
        mov di,sp
        add di,4
        push ss
        pop es
        mov cx,RECORD_BYTES/2
        xor ax,ax
        rep stosw
        pop di
        pop cx
        mov dx,si
next_zero:
        cmp cx,di
        jae gap_filled
        mov [si+F_RANDOM],cx
        mov ah,22h
        int 21h
        or al,al
        jnz gap_filled
        inc cx
        jmp next_zero
gap_filled:
        mov [si+F_RANDOM],di
        add sp,RECORD_BYTES
        call set_dta
        mov dx,si
        ret
zero_gap endp

; T1' is the DOS read-only attribute. The system and archive bits are ignored:
; DOS would hide a system file from every other FCB function.
fcb_attributes proc near
        mov si,dx
        push word ptr [si+F_TYPE]
        call prepare_change
        pop bx
        jc no_file
        push bx
        call get_attributes
        pop bx
        jc no_file
        push cs
        pop ds
        mov dx,offset path
        and cl,0FEh
        rol bl,1                        ; bit 7 to bit 0
        and bl,1
        or cl,bl
        mov ax,4301h
        int 21h
        jc no_file
        xor ax,ax
        ret
no_file:
        mov ax,0FFh
        ret
fcb_attributes endp

; Build the path of the prepared FCB at SI. Returns its DOS attributes in CX,
; or CF=1. Preserves SI and DS.
get_attributes proc near
        push si
        push ds
        push cs
        pop es
        mov di,offset path
        lodsb
        or al,al
        jz default_drive
        add al,'A'-1
        mov ah,':'
        stosw
default_drive:
        mov bx,8
        call copy_field
        mov al,'.'
        stosb
        mov bx,3
        call copy_field
        xor al,al
        stosb
        push cs
        pop ds
        mov dx,offset path
        mov ax,4300h
        int 21h
        pop ds
        pop si
        ret
get_attributes endp

copy_field proc near                    ; BX characters, without blanks
        lodsb
        cmp al,' '
        je skip_blank
        stosb
skip_blank:
        dec bx
        jnz copy_field
        ret
copy_field endp

;---------------------------------------------------------------- search

; CP/M returns one directory entry per extent, DOS one per file. The search
; state lives here because CP/M programs may reuse their FCB between calls.
; Block numbers are invented, but differ within a search: STAT checks that.

search_first proc near
        mov si,dx
        push cs
        pop es
        mov di,offset search_fcb
        lodsb
        mov bl,ANY_EXTENT
        cmp al,'?'
        mov cx,NAME_SIZE
        jne one_drive
        xor al,al                       ; every entry of the current drive
        stosb
        mov al,'?'
        rep stosb
        jmp short search_start
one_drive:
        and al,1Fh
        stosb
copy_name:
        lodsb
        and al,7Fh
        stosb
        loop copy_name
        mov bl,[si]
search_start:
        mov wanted,bl
        mov next_block,DIRECTORY_BLOCKS
        mov ah,11h
        jmp short find_file
search_first endp

search_next proc near
        cmp wanted,ANY_EXTENT
        jne next_file
        mov ax,extent
        inc ax
        call extent_exists
        jb emit_entry
next_file:
        mov ah,12h
find_file:                              ; AH = DOS search first or next
        push cs
        pop ds
        push ax
        mov dx,offset found
        mov ah,1Ah
        int 21h
        pop ax
        mov dx,offset search_fcb
        int 21h
        push ax
        call set_dta
        pop ax
        or al,al
        jnz none_found
        mov ax,word ptr found+D_SIZE
        mov dx,word ptr found+D_SIZE+2
        call size_in_records
        mov records,ax
        xor ax,ax
        cmp wanted,ANY_EXTENT
        je emit_entry
        mov al,wanted
        or ax,ax
        jz emit_entry                   ; even an empty file has extent 0
        call extent_exists
        jae next_file
        jmp short emit_entry
none_found:
        mov ax,0FFh
        ret
search_next endp

; CF=1 if the file has extent AX.
extent_exists proc near
        push ax
        mov dx,records
        add dx,RECORD_BYTES-1
        rcr dx,1
        mov cl,6
        shr dx,cl                       ; extents
        cmp ax,dx
        pop ax
        ret
extent_exists endp

; Build the entry of extent AX at the DMA address. The other three entries of
; the directory record are unused.
emit_entry proc near
        mov extent,ax
        push cs
        pop ds
        call dma_pointer
        push di
        push ax
        add di,32
        mov ax,0E5E5h
        mov cx,48
        rep stosw
        pop ax
        pop di
        push di
        call current_user               ; all users see the same files
        mov es:[di],cl
        inc di
        mov si,offset found+D_NAME
        mov cx,NAME_SIZE
        rep movsb
        test found+D_ATTRIBUTE,1
        jz writable
        or byte ptr es:[di-3],80h       ; T1'
writable:
        mov dx,ax
        and al,1Fh
        stosb                           ; extent
        xor al,al
        stosb                           ; S1
        mov ax,dx
        mov cl,5
        shr ax,cl
        stosb                           ; S2
        mov ax,dx
        mov cl,7
        shl ax,cl
        neg ax
        add ax,records                  ; records from this extent on
        cmp ax,RECORD_BYTES
        jbe last_extent
        mov ax,RECORD_BYTES
last_extent:
        stosb                           ; record count
        add ax,15
        mov cl,4
        shr ax,cl
        mov cx,ax                       ; 2 KiB blocks in use
        mov bx,8
        sub bx,cx
        mov ax,next_block
next_number:
        jcxz blocks_listed
        stosw
        inc ax
        cmp ax,DISK_BLOCKS
        jb number_valid
        mov ax,DIRECTORY_BLOCKS
number_valid:
        loop next_number
blocks_listed:
        mov next_block,ax
        mov cx,bx
        xor ax,ax
        rep stosw
        pop di
        ret                             ; AX=0: first entry of the record
emit_entry endp

BDOS ends
end
