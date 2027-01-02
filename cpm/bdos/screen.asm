; The IBM PC console of CP/M-86: screen codes and special keys.
;
; Output goes to DOS unchanged until the program sends its first ESC to the
; screen. From then on this module writes the screen through the video BIOS,
; page 0, as the PC BIOS of CP/M-86 does. Redirected output always goes to DOS.
; Variables are addressed through CS.
BDOS_COMPONENT  equ 1
include bdos.inc

BDOS segment word public 'BDOS'
assume cs:BDOS,ds:nothing,es:nothing,ss:nothing

public screen_reset,screen_write,special_key

LAST_ROW        equ 23                  ; CP/M-86 uses 24 rows
NORMAL          equ 7                   ; white on black
CURSOR_HIDDEN   equ 20h                 ; in the first line of the cursor shape
BIOS_DATA       equ 40h                 ; segment
EQUIPMENT       equ 10h
MONOCHROME      equ 30h                 ; its screen bits
COLOUR_80       equ 20h
CURSOR          equ 50h                 ; of page 0
VIDEO_MODE      equ 49h
FIRST_GRAPHICS  equ 4
GRAPHICS_MODES  equ 3
STDOUT          equ 1
CONSOLE_OUTPUT  equ 82h                 ; IOCTL: a device, and the console

; Keys by scan code. A letter follows an ESC. 0: no such key.
FIRST_KEY       equ 47h
special_keys    db 'HAI',0,'D',0,'C',0  ; Home Up PgUp, Left, Right
                db 1Ah,'B',LF,'L',7Fh   ; End Down PgDn Ins Del
KEY_COUNT       equ $-special_keys

even
state           dw 0                    ; handler of the next character
saved_cursor    dw 0
active          db 0                    ; the program has sent an ESC
attribute       db 0
wrap            db 0
last_column     db 0
skip_count      db 0

screen_code macro letter,handler
        db letter
        dw handler
endm
CODE_SIZE       equ 3

codes label byte
        screen_code 'H',home
        screen_code 'A',cursor_up
        screen_code 'B',cursor_down
        screen_code 'C',cursor_right
        screen_code 'D',cursor_left
        screen_code 'I',up_or_scroll
        screen_code 'Y',address_cursor
        screen_code 'j',save_cursor
        screen_code 'k',restore_cursor
        screen_code 'E',erase_screen
        screen_code 'J',erase_below
        screen_code 'K',erase_right
        screen_code 'l',erase_line
        screen_code 'o',erase_left
        screen_code 'L',insert_line
        screen_code 'M',delete_line
        screen_code 'N',delete_character
        screen_code 'b',foreground
        screen_code 'c',background
        screen_code 'p',reverse_on
        screen_code 'q',reverse_off
        screen_code 'r',bright_on
        screen_code 'u',bright_off
        screen_code 's',blink_on
        screen_code 't',blink_off
        screen_code 'm',show_cursor
        screen_code 'n',hide_cursor
        screen_code 'v',wrap_on
        screen_code 'w',wrap_off
        screen_code 'a',select_mode
        screen_code 'x',mode_3
        screen_code 'y',mode_7
        screen_code 'd',skip_two        ; device redirection
        screen_code 'e',skip_two
        screen_code 'f',skip_two
        screen_code 'g',skip_two
        screen_code 'h',skip_two
        screen_code '/',skip_two        ; palette
        screen_code ':',skip_key        ; function key text
        screen_code '0',no_effect       ; status line
        screen_code '1',no_effect
codes_end label byte

; Return to the state at program start: output goes to DOS.
screen_reset proc near
        mov active,0
        mov attribute,NORMAL
        mov wrap,1
        mov state,offset text_state
        mov saved_cursor,0
        ret
screen_reset endp

; Write DL. AH = the DOS function for it, 2 or 6. As in CP/M, 2 expands tabs
; and acts on ^C and ^S. Preserves SI and DS.
screen_write proc near
        cmp active,0
        jne own_screen
        cmp dl,ESCAPE
        jne to_dos
        push ax
        push dx
        mov ax,4400h
        mov bx,STDOUT
        int 21h
        and dl,CONSOLE_OUTPUT
        cmp dl,CONSOLE_OUTPUT
        pop dx
        pop ax
        je start_screen
to_dos:
        int 21h
        ret
start_screen:
        mov active,1
        call get_width
own_screen:
        push si
        mov cl,dl
        cmp ah,2
        jne write_one
        mov ah,1                        ; DOS is slow: ask it only if a key waits
        int 16h
        jz no_key
        mov ah,0Bh
        int 21h
no_key:
        cmp cl,TAB
        jne write_one
        cmp state,offset text_state
        jne write_one
        call get_cursor
        mov cx,8
        and dl,7
        sub cl,dl
write_blank:
        push cx
        mov cl,' '
        call write_character
        pop cx
        loop write_blank
        pop si
        ret
write_one:
        call write_character
        pop si
        ret
screen_write endp

; AL = scan code. Returns the key in AL and the key that follows it, or 0, in
; AH. CF=1: CP/M ignores this key.
special_key proc near
        sub al,FIRST_KEY
        cmp al,KEY_COUNT
        cmc
        jc key_done
        mov bx,offset special_keys
        xlat cs:special_keys
        xor ah,ah
        cmp al,1
        jc key_done
        cmp al,'A'
        jb one_key
        cmp al,'Z'
        ja one_key
        mov ah,al
        mov al,ESCAPE
one_key:
        clc
key_done:
        ret
special_key endp

;---------------------------------------------------------------- characters

; Handlers get the character in CL and the cursor in DX (DH = row). They may
; change any register except DS, SS and SP.
write_character proc near
        call get_cursor
        jmp state
write_character endp

text_state proc near
        mov al,cl
        cmp al,ESCAPE
        je start_code
        cmp al,CR
        je carriage_return
        cmp al,LF
        je line_feed
        cmp al,BACKSPACE
        je back_space
        cmp al,BELL
        je ring
put_glyph:
        mov ah,9
        xor bh,bh
        mov bl,attribute
        mov cx,1
        int 10h
        inc dl
        cmp dl,last_column
        jbe set_cursor
        cmp wrap,0
        je no_effect
        xor dl,dl
line_feed:
        inc dh
        cmp dh,LAST_ROW
        jbe set_cursor
        dec dh
        call set_cursor
        mov ax,0601h
        xor ch,ch
        jmp scroll
carriage_return:
        xor dl,dl
set_cursor:                             ; to DX, preserving all but AX and BX
        mov ah,2
        xor bh,bh
        int 10h
no_effect:
        ret
back_space:
        dec dl
        jns set_cursor
        cmp wrap,0
        je no_effect
        mov dl,last_column
        dec dh
        jns set_cursor
        ret
ring:
        mov ax,0E00h+BELL
        xor bx,bx
        int 10h
        ret
start_code:
        mov state,offset escape_state
        ret
text_state endp

escape_state proc near
        mov state,offset text_state
        mov al,cl
        mov di,offset codes
find_code:
        cmp al,cs:[di]
        je code_found
        add di,CODE_SIZE
        cmp di,offset codes_end
        jb find_code
        jmp put_glyph                   ; not a screen code
code_found:
        jmp word ptr cs:[di+1]
escape_state endp

; DX = cursor, preserving CX. DOS echoes function 10 itself and can pass the
; last row: scroll the text back.
get_cursor proc near
        mov ax,BIOS_DATA                ; much faster than asking the BIOS
        mov es,ax
        mov dx,es:[CURSOR]
        mov al,dh
        sub al,LAST_ROW
        jbe cursor_known
        push cx
        push dx
        call erase_attribute
        mov ah,6
        xor cx,cx
        mov dl,last_column
        int 10h
        pop dx
        pop cx
        mov dh,LAST_ROW
        call set_cursor
cursor_known:
        ret
get_cursor endp

get_width proc near
        mov ah,0Fh
        int 10h
        dec ah
        mov last_column,ah
        ret
get_width endp

;---------------------------------------------------------------- cursor

home:
        xor dx,dx
        jmp set_cursor
up_or_scroll:
        or dh,dh
        jz insert_line
cursor_up:
        dec dh
        jns move_cursor
        ret
cursor_down:
        cmp dh,LAST_ROW
        je unmoved
        inc dh
        jmp short move_cursor
cursor_right:
        cmp dl,last_column
        je unmoved
        inc dl
        jmp short move_cursor
cursor_left:
        dec dl
        jns move_cursor
unmoved:
        ret
save_cursor:
        mov saved_cursor,dx
        ret
restore_cursor:
        mov dx,saved_cursor
move_cursor:
        jmp set_cursor

address_cursor:
        mov state,offset row_state
        ret
row_state:
        mov al,LAST_ROW
        call coordinate
        mov dh,al
        mov state,offset column_state
        jmp set_cursor
column_state:
        mov al,last_column
        call coordinate
        mov dl,al
        mov state,offset text_state
        jmp set_cursor

; AL = the coordinate coded in CL, limited to 0..AL.
coordinate proc near
        sub cl,' '
        jns not_negative
        xor cl,cl
not_negative:
        cmp cl,al
        ja limited
        mov al,cl
limited:
        ret
coordinate endp

show_cursor:
        mov ah,3
        xor bh,bh
        int 10h
        and ch,not CURSOR_HIDDEN
        jmp short set_shape
hide_cursor:
        mov ah,3
        xor bh,bh
        int 10h
        or ch,CURSOR_HIDDEN
set_shape:
        mov ah,1
        int 10h
        ret

;---------------------------------------------------------------- erase, scroll

insert_line:
        mov ax,0701h
        jmp short shift_lines
delete_line:
        mov ax,0601h
shift_lines:
        mov ch,dh
        cmp dh,LAST_ROW
        jne scroll
erase_line:                             ; a one-row window cannot scroll
        mov ch,dh
        xor cl,cl
        jmp short erase_to_edge
erase_screen:
        xor dx,dx
        call set_cursor
        xor ch,ch
        mov ax,0600h
; Scroll rows CH to LAST_ROW. AX = BIOS function and count, 0 to erase.
scroll:
        xor cl,cl
        mov dh,LAST_ROW
        jmp short window_to_edge
erase_below:
        push dx
        call erase_right
        pop dx
        mov ch,dh
        inc ch
        mov ax,0600h
        cmp ch,LAST_ROW
        jbe scroll
        ret
erase_left:
        mov ch,dh
        xor cl,cl
        mov ax,0600h
        dec dl
        jns window
        ret
erase_right:
        mov cx,dx
erase_to_edge:
        mov ax,0600h
window_to_edge:
        mov dl,last_column
window:                                 ; CX to DX
        call erase_attribute
        int 10h
        ret

; BH = attribute for erased cells: 0 in the graphics modes.
erase_attribute proc near
        push ds
        mov bx,BIOS_DATA
        mov ds,bx
        mov bl,ds:[VIDEO_MODE]
        pop ds
        mov bh,attribute
        sub bl,FIRST_GRAPHICS
        cmp bl,GRAPHICS_MODES
        jae erase_known
        xor bh,bh
erase_known:
        ret
erase_attribute endp

; Carry each cell one column to the left, from the right edge to the cursor.
delete_character proc near
        push dx
        mov di,dx
        mov si,NORMAL*256+' '
        mov dl,last_column
move_cell:
        call set_cursor
        mov ah,8
        int 10h
        xchg ax,si
        mov bl,ah
        mov ah,9
        mov cx,1
        int 10h
        dec dx
        cmp dx,di
        jge move_cell
        pop dx
        jmp set_cursor
delete_character endp

;---------------------------------------------------------------- attributes

reverse_on:
        mov ax,0F870h
        jmp short change_attribute
reverse_off:
        mov ax,8F07h
        jmp short change_attribute
bright_on:
        mov ax,0F00Eh
        jmp short change_attribute
bright_off:
        mov ax,0F007h
        jmp short change_attribute
blink_on:
        mov ax,0FF80h
        jmp short change_attribute
blink_off:
        mov ax,7F00h
change_attribute:                       ; AH = bits to keep, AL = bits to set
        and attribute,ah
        or attribute,al
        ret
foreground:
        mov state,offset foreground_state
        ret
foreground_state:
        mov state,offset text_state
        mov al,cl
        and al,0Fh
        mov ah,0F0h
        jmp change_attribute
background:
        mov state,offset background_state
        ret
background_state:
        mov state,offset text_state
        mov al,cl
        mov cl,4
        shl al,cl
        mov ah,0Fh
        jmp change_attribute

;---------------------------------------------------------------- modes

wrap_on:
        mov wrap,1
        ret
wrap_off:
        mov wrap,0
        ret
select_mode:
        mov state,offset mode_state
        ret
mode_state:
        mov state,offset text_state
        mov al,cl
        and al,7
        jmp short set_mode
mode_3:
        mov al,3
        jmp short set_mode
mode_7:
        mov al,7
set_mode:                               ; the BIOS refuses mode 7 on a colour screen
        mov bx,BIOS_DATA
        mov es,bx
        or byte ptr es:[EQUIPMENT],MONOCHROME
        cmp al,7
        je screen_chosen
        xor byte ptr es:[EQUIPMENT],MONOCHROME xor COLOUR_80
screen_chosen:
        xor ah,ah
        int 10h
        call get_width
        jmp erase_screen                ; in the current colours

;---------------------------------------------------------------- no effect

skip_two:
        mov skip_count,2
        mov state,offset skip_state
        ret
skip_state:
        dec skip_count
        jz skipped
        ret
skip_key:                               ; scan code, then up to 20 characters or 0
        mov skip_count,20
        mov state,offset skip_scan_code
        ret
skip_scan_code:
        mov state,offset skip_text
        ret
skip_text:
        or cl,cl
        jnz skip_state
skipped:
        mov state,offset text_state
        ret

BDOS ends
end
