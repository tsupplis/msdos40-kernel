; INT E0h: the entry, the function table, and the start and end of programs.
;
; Every handler runs on the BDOS stack with DS:DX and CX as the caller passed
; them and returns AX. The common exit copies AX to BX. Handlers may change any
; register except SS and SP. Variables are addressed through CS.
;
; A module uses only modules that follow it in BDOS_MODULES (build.mk), and only
; their routines. The tests check this.
BDOS_COMPONENT  equ 1
include bdos.inc

BDOS segment para public 'BDOS'
assume cs:BDOS,ds:nothing,es:nothing,ss:nothing

extrn fcb_restore:near,fcb_plain:near,fcb_close:near,fcb_change:near,fcb_open:near
extrn fcb_make:near,fcb_read:near,fcb_write:near,fcb_size:near
extrn fcb_attributes:near,search_first:near,search_next:near
extrn disk_begin:near,disk_reset:near,select_disk:near,login_vector:near
extrn protect_disk:near,read_only_vector:near,reset_drives:near
extrn disk_parameters:near,allocation_map:near
extrn prog_load:near
extrn mem_largest:near,mem_allocate:near,mem_largest_at:near
extrn mem_allocate_at:near,mem_free:near,mem_free_all:near,mem_begin:near
extrn mem_keep_image:near
extrn version_number:near,set_dma_offset:near,set_dma_segment:near
extrn get_dma:near,user_number:near,system_data:near,system_begin:near
extrn restore_drive:near
extrn con_read:near,con_write:near,con_direct:near,con_string:near
extrn con_line:near,con_status:near,bios_call:near,console_begin:near
extrn break_to_key:near,critical_error:near,end_requested:near
extrn clear_request:near

public bdos_detect,bdos_install,bdos_remove

; A program finds the data of the CCP at CCP_DATA in the segment of its initial
; stack. SUBMIT sets the flag there when it ends.
; The area is first in this segment because it must start a paragraph.
CCP_DATA        equ 800h
SUBMIT_FLAG     equ 5
ccp_area        db SUBMIT_FLAG+1 dup (0)

even
old_vector      dw 2 dup (0)
user_sp         dw 0                    ; the caller's stack: a far pointer
user_ss         dw 0
parent_sp       dw 0
parent_ss       dw 0                    ; 0: no program is running
function        db 0                    ; function in progress

even
                dw 192 dup (0)
bdos_stack      label word
                dw 64 dup (0)           ; CP/M gives 48
program_stack   label word

functions label word
        dw prog_exit                    ;  0 system reset
        dw con_read                     ;  1 console input
        dw con_write                    ;  2 console output
        dw dos_byte                     ;  3 reader input
        dw dos_void                     ;  4 punch output
        dw dos_void                     ;  5 list output
        dw con_direct                   ;  6 direct console I/O
        dw no_function                  ;  7 get I/O byte: always 0, as on the PC
        dw no_function                  ;  8 set I/O byte
        dw con_string                   ;  9 print string
        dw con_line                     ; 10 read console buffer
        dw con_status                   ; 11 console status
        dw version_number               ; 12 version
        dw disk_reset                   ; 13 reset disk system
        dw select_disk                  ; 14 select disk
        dw fcb_open                     ; 15 open
        dw fcb_close                    ; 16 close
        dw search_first                 ; 17
        dw search_next                  ; 18
        dw fcb_change                   ; 19 delete
        dw fcb_read                     ; 20 read sequential
        dw fcb_write                    ; 21 write sequential
        dw fcb_make                     ; 22 make
        dw fcb_change                   ; 23 rename
        dw login_vector                 ; 24
        dw dos_byte                     ; 25 current disk
        dw set_dma_offset               ; 26
        dw far_map                      ; 27
        dw protect_disk                 ; 28
        dw read_only_vector             ; 29
        dw fcb_attributes               ; 30
        dw far_parameters               ; 31
        dw user_number                  ; 32
        dw fcb_read                     ; 33 read random
        dw fcb_write                    ; 34 write random
        dw fcb_size                     ; 35 file size
        dw fcb_plain                    ; 36 set random record
        dw reset_drives                 ; 37
        dw no_function                  ; 38 access drive
        dw no_function                  ; 39 free drive
        dw fcb_write                    ; 40 write random with zero fill
        dw 6 dup (bad_function)         ; 41-46
        dw prog_chain                   ; 47
        dw no_function                  ; 48 flush buffers
        dw far_system_data              ; 49
        dw bios_call                    ; 50
        dw set_dma_segment              ; 51
        dw far_dma                      ; 52
        dw mem_largest                  ; 53
        dw mem_largest_at               ; 54 largest absolute region
        dw mem_allocate                 ; 55
        dw mem_allocate_at              ; 56 allocate absolute
        dw mem_free                     ; 57
        dw mem_free_all                 ; 58
        dw prog_load                    ; 59
LAST_FUNCTION   equ ($-functions)/2-1

signature       db 'CPM86'

bdos_entry proc far
        push bp
        push di
        push si
        push es
        push ds
        mov cs:user_sp,sp
        mov cs:user_ss,ss
        cli
        mov ax,cs
        mov ss,ax
        mov sp,offset bdos_stack
        sti
        cld
        mov function,cl
        cmp cl,BDOS_BEGIN
        jb lookup
        jne run
        call prog_begin
        jmp short bdos_return
run:
        jmp short prog_run
lookup:
        mov bl,cl
        cmp bl,LAST_FUNCTION
        jbe known
        mov bl,41                       ; any undefined entry
known:
        xor bh,bh
        shl bx,1
        call functions[bx]
        call fcb_restore
        call end_requested
        jz bdos_return
        jmp prog_exit
bdos_return:                            ; AX = result
        mov function,0
        mov bx,ax
        cli
        mov ss,user_ss
        mov sp,user_sp
        pop ds
        pop es
        pop si
        pop di
        pop bp
        iret
bdos_entry endp

; Pass-through: the DOS function has the same number and parameters.
dos_byte proc near
        mov ah,cl
        int 21h
        xor ah,ah
        ret
dos_byte endp

dos_void proc near
        mov ah,cl
        int 21h
no_function:
        xor ax,ax
        ret
dos_void endp

bad_function proc near
        mov ax,-1
        ret
bad_function endp

; Functions that return a far pointer, which their modules give in BX:AX.
far_map:
        call allocation_map
        jmp short far_result
far_parameters:
        call disk_parameters
        jmp short far_result
far_system_data:
        call system_data
        jmp short far_result
far_dma:
        call get_dma
far_result proc near
        les di,dword ptr user_sp
        mov es:[di+2],bx                ; the caller's saved ES
        ret
far_result endp

;---------------------------------------------------------------- programs

; BDOS_BEGIN: a new launcher
prog_begin proc near
        mov parent_ss,0
        call mem_begin
        jmp console_begin
prog_begin endp

; BDOS_RUN: DX = base page. Returns to the launcher when the program ends.
; The launcher's process owns INT 23h and 24h, so DOS restores them.
prog_run:
        mov ax,user_sp
        mov parent_sp,ax
        mov ax,user_ss
        mov parent_ss,ax
        push dx
        call system_begin
        call disk_begin
        call console_begin
        call mem_keep_image
        mov ccp_area[SUBMIT_FLAG],0
        push cs
        pop ds
        mov dx,offset break_key
        mov ax,2523h
        int 21h
        mov dx,offset critical_error
        mov ax,2524h
        int 21h
        pop ds
        mov ax,ds
        mov es,ax
        cmp word ptr ds:[BP_EXTRA_BASE],0
        je enter_program
        mov es,ds:[BP_EXTRA_BASE]
enter_program:
        cli
        mov ax,offset ccp_area-CCP_DATA
        mov sp,offset program_stack
        sub sp,ax
        mov cl,4
        sar ax,cl                       ; negative
        mov cx,cs
        add ax,cx
        mov ss,ax
        sti
        push cs                         ; a far return ends the program
        mov ax,offset program_returned
        push ax
        push ds:[BP_BASE]
        mov ah,ds:[BP_8080]             ; an 8080 program starts at 100h
        xor al,al
        push ax
        db 0CBh                         ; RETF

program_returned:
        mov cl,BDOS_EXIT
        int BDOS_INT

prog_chain:
        mov al,RUN_CHAIN
        jmp short end_program
prog_exit:
        mov al,RUN_ENDED
end_program:
        mov ah,ccp_area[SUBMIT_FLAG]
        push ax
        call clear_request
        pop ax
        cmp parent_ss,0
        je not_launched
        push ax
        call restore_drive
        pop ax
        mov bx,parent_sp
        mov user_sp,bx
        xor bx,bx
        xchg bx,parent_ss
        mov user_ss,bx
        jmp bdos_return
not_launched:                           ; a DOS program called the BDOS
        mov ah,4Ch
        mov al,dl                       ; 1 after an error
        int 21h

; INT 23h. ^C ends function 10. Elsewhere it becomes the next key read, and
; DOS restarts the call it interrupted.
break_key proc far
        cmp function,10
        je abandon_call
        call break_to_key
        iret
abandon_call:
        mov ax,cs
        mov ss,ax
        mov sp,offset bdos_stack
        sti
        cld
        jmp prog_exit
break_key endp

;---------------------------------------------------------------- vector

; The function table stands for the version: it differs in any other build that
; has a handler at another place.
bdos_detect proc far
        mov ax,3500h+BDOS_INT
        int 21h
        cmp bx,offset bdos_entry
        jne not_active
        push ds
        push cs
        pop ds
        mov si,offset functions
        mov di,si
        mov cx,offset bdos_entry-offset functions
        cld
        repe cmpsb
        pop ds
        je active
not_active:
        stc
active:                                 ; CF=0 after an equal compare
        ret
bdos_detect endp

bdos_install proc far
        mov ax,3500h+BDOS_INT
        int 21h
        mov old_vector,bx
        mov old_vector+2,es
        push ds
        push cs
        pop ds
        mov dx,offset bdos_entry
        mov ax,2500h+BDOS_INT
        int 21h
        pop ds
        ret
bdos_install endp

bdos_remove proc far
        push ds
        lds dx,dword ptr es:old_vector
        mov ax,2500h+BDOS_INT
        int 21h
        pop ds
        ret
bdos_remove endp

BDOS ends
end
