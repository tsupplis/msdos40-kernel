 page 80,132
;	SCCSID = @(#)copypr1.asm	1.1 85/05/14
;	SCCSID = @(#)copypr1.asm	1.1 85/05/14
	INCLUDE comsw.asm

.xlist
.xcref
	INCLUDE DOSSYM.INC
;	INCLUDE DEVSYM.INC
	INCLUDE comseg.asm
	INCLUDE comequ.asm
.list
.cref


DATARES segment public byte
        extrn retcode:word,append_abort_seg:word
DATARES ends

TRANDATA	SEGMENT PUBLIC BYTE	;AC000;
	extrn	string_buf_ptr:word
	EXTRN	DEVWMES_ptr:word
	EXTRN	ext_open_parms:byte	;AN000;
	EXTRN	ext_open_seg:word	;AN000;
	EXTRN	ext_open_off:word	;AN000;
	EXTRN	Extend_buf_sub:byte	;AN000;
	EXTRN	LOSTERR_ptr:word
	EXTRN	NOSPACE_ptr:word
	EXTRN	OVERWR_ptr:word
	extrn replace_prompt:word
TRANDATA ENDS

TRANSPACE	SEGMENT PUBLIC BYTE	;AC000;
	extrn	allswitch:word
	EXTRN	ASCII:BYTE
	EXTRN	BINARY:BYTE
	EXTRN	CFLAG:BYTE
	EXTRN	CONCAT:BYTE
	EXTRN	concat_xa:byte		;AC000;
	EXTRN	DESTBUF:BYTE
	EXTRN	DESTCLOSED:BYTE
	EXTRN	DESTHAND:WORD
	EXTRN	DESTISDEV:BYTE
	EXTRN	DESTSWITCH:WORD
	EXTRN	INEXACT:BYTE
	EXTRN	NOWRITE:BYTE
	EXTRN	NXTADD:WORD
	EXTRN	plus_comma:byte 	;AN000;
	EXTRN	RDEOF:BYTE
	EXTRN	src_xa_seg:word 	;AN000;
	EXTRN	SRCISDEV:BYTE
	EXTRN	string_ptr_2:word	;AN000;
	EXTRN	TERMREAD:BYTE
	EXTRN	TPA:WORD
	EXTRN	WRITTEN:WORD
extrn charbuf:byte
        extrn resseg:word
        extrn desttail:word
        public inplace
inplace db ?
; Before the first write, save the physical suffix that starts at append_pos.
; Keep a short suffix in memory. Spill longer suffixes to a hidden file.
append_saved db ?
append_pos dd ?
tail_handle dw ?
tail_count dw ?
append_time dw ?
append_date dw ?
tail_name db DIRSTRLEN+20+10 dup (?)
tail_buf db 256 dup (?)
TRANSPACE	ENDS

TRANCODE	SEGMENT PUBLIC BYTE

	EXTRN	ENDCOPY:NEAR

	PUBLIC	FLSHFIL
	PUBLIC	TRYFLUSH

ASSUME	CS:TRANGROUP,DS:TRANGROUP,ES:TRANGROUP,SS:NOTHING

; DS:SI is the destination. Carry set declines, including redirected EOF.
confirm_replace proc near
	push	ax
	push	bx
	push	cx
	push	dx
	push	si
	push	di
	mov	string_ptr_2,si
ask_replace:
	mov	dx,offset trangroup:replace_prompt
	invoke	std_printf
	xor	di,di
read_response:
	xor	bx,bx
	mov	cx,1
	mov	dx,offset trangroup:charbuf
	mov	ah,READ
	int	int_command
	jc	decline_replace
	or	ax,ax
	jz	decline_replace
	mov	al,charbuf
	cmp	al,10
	je	read_response
	cmp	al,13
	je	response_done
	or	di,di
	jnz	read_response
	xor	ah,ah
	mov	di,ax
	jmp	read_response
response_done:
	invoke	crlf2
	mov	dx,di
	mov	ax,6523h		; DOS national yes/no response
	int	int_command
	jc	decline_replace
	cmp	ax,1
	je	allow_replace
	or	ax,ax
	jne	ask_replace
decline_replace:
 stc
	jmp	short replace_done
allow_replace:
 clc
replace_done:
	pop	di
	pop	si
	pop	dx
	pop	cx
	pop	bx
	pop	ax
 ret
confirm_replace endp

TRYFLUSH:
	mov	al,[CONCAT]
	push	ax
	call	FLSHFIL
	pop	ax
	cmp	al,[CONCAT]
	return

FLSHFIL:
;
; Write out any data remaining in memory.
; Inputs:
;	[NXTADD] = No. of bytes to write
;	[CFLAG] <> 0 if file has been created
; Outputs:
;	[NXTADD] = 0
;
	cmp	destclosed,copy_declined
	jne	flush_active
discard_buffer:
	mov	nxtadd,0
	mov	termread,1
	ret
flush_active:
	MOV	[TERMREAD],0
	cmp	[CFLAG],0
	JZ	NOTEXISTS
	JMP	EXISTS

NOTEXISTS:
	mov	inplace,0
	mov	append_saved,0
	mov	tail_handle,-1
	invoke	BUILDDEST			; Find out all about the destination
	invoke	COMPNAME			; Source and dest. the same?
	JNZ	PROCDEST			; If not, go ahead
	CMP	[SRCISDEV],0
	JNZ	PROCDEST			; Same name on device OK
	CMP	[CONCAT],0			; Concatenation?
	MOV	DX,OFFSET TRANGROUP:OVERWR_ptr
	JNZ	NO_CONCAT_ERR			;AC000; If not, overwrite error
	JMP	COPERR				;AC000;

NO_CONCAT_ERR:					;AC000;
	mov	inplace,1
	MOV	[NOWRITE],1			; Flag not writting (just seeking)

PROCDEST:
	MOV	AX,EXTOPEN SHL 8		;AC000; open the file
	mov	si,offset trangroup:destbuf	;AN030; get file name
	mov	di,-1				;AN030; indicate no parameters
	cmp	src_xa_seg,no_xa_seg		;AN030; is there an XA segment?
	jz	cont_no_xa			;AN030; no - no parameters
	mov	di,offset trangroup:Ext_open_parms ;AN030; get parameters
	mov	bx,src_xa_seg			;AN030; get extended attribute segment
	mov	ext_open_seg,bx 		;AN030; put it in parameter list
	mov	ext_open_off,0			;AN030; offset is 0

cont_no_xa:					;AN030;
	mov	bx,write_open_mode		;AN000; get open mode for COPY
	xor	cx,cx				;AN000; no special files
	mov	dx,write_open_flag		;AN000; set up open flags

	CMP	[NOWRITE],0
	jz	create_destination
	mov	bl,2		; Preserve any physical data after an ASCII EOF.
	test	allswitch,SwitchAsk
	jz	DODESTOPEN
	call	confirm_replace
	jc	skip_destination
	jmp	short DODESTOPEN
create_destination:
	mov	dx,creat_open_flag		;AC000; set up create flags

	test	allswitch,SwitchAsk
	jz	DODESTOPEN
	; Try exclusive creation first so a newly appeared file is protected.
	and	dl,0f0h
	int	int_command
	jnc	dest_open_okay
	cmp	ax,error_file_exists
	jne	xa_set_error
	call	confirm_replace
	jc	skip_destination
	; Rebuild the open parameter list after prompting. Replace existing only.
	mov	ax,EXTOPEN shl 8
	mov	dx,creat_open_flag AND 0ffefh
	jmp	short DODESTOPEN
skip_destination:
	mov	destclosed,copy_declined
	jmp	discard_buffer
DODESTOPEN:
	INT	int_command
;
; We assume that the error is normal.  TriageError will correct the DX value
; appropriately.
;
	JNC	dest_open_okay			;AC030;

xa_set_error:					;AN030; error occurred on XA
	invoke	set_ext_error_msg		;AN030; get extended error

ext_err_set:					;AN030;
	mov	string_ptr_2,offset trangroup:destbuf ;AN000; get address of failed string
	mov	Extend_buf_sub,one_subst	;AN030; put number of subst in control block

COPERRJ2:					;AN030;
	jmp	COPERR				;AN030; go issue message

dest_open_okay: 				;AC030
	mov	[DESTHAND],ax			; Save handle
	mov	[CFLAG],1			; Destination now exists
	mov	bx,ax
	mov	cx,bx				;AN030; get handle into CX
	invoke	set_file_code_page		;AN030; set the code page for the target
	jc	ext_err_set			;AN030; if no error, continue

	mov	[concat_xa],0			;AN000; set first file flag off
	mov	ax,(IOCTL SHL 8)
	INT	int_command			; Get device stuff
	mov	[DESTISDEV],dl			; Set dest info
	test	dl,devid_ISDEV
	jz	exists				;AC030; Dest a device

	mov	al,BYTE PTR [DESTSWITCH]
	AND	AL,SwitchA+SwitchB
	JNZ	TESTBOTH
	MOV	AL,[ASCII]			; Neither set, use current setting
	OR	AL,[BINARY]
	JZ	EXSETA				; Neither set, default to ASCII

TESTBOTH:
	JPE	EXISTS				; Both are set, ignore
	test	AL,SwitchB
	jz	EXISTS				; Leave in cooked mode
	mov	ax,(IOCTL SHL 8) OR 1
	xor	dh,dh
	or	dl,devid_RAW
	mov	[DESTISDEV],dl			; New value
	INT	int_command			; Set device to RAW mode
	jmp	short EXISTS

COPERRJ:
	jmp	COPERR

EXSETA:
;
; What we read in may have been in binary mode, flag zapped write OK
;
	mov	[ASCII],SwitchA 		; Set ASCII mode
	or	[INEXACT],SwitchA		; ASCII -> INEXACT

EXISTS:
	cmp	[NOWRITE],0
	jnz	NOCHECKING			; If nowrite don't bother with name check
	cmp	plus_comma,1			;g  don't check if just doing +,,
	jz	NOCHECKING			;g
	invoke	COMPNAME			; Source and dest. the same?
	JNZ	NOCHECKING			; If not, go ahead
	CMP	[SRCISDEV],0
	JNZ	NOCHECKING			; Same name on device OK
;
; At this point we know in append (would have gotten overwrite error on first
; destination create otherwise), and user trying to specify destination which
; has been scribbled already (if dest had been named first, NOWRITE would
; be set).
;
	MOV	DX,OFFSET TRANGROUP:LOSTERR_ptr ; Tell him he's not going to get it
	invoke	std_Eprintf			;AC022;
	MOV	[NXTADD],0			; Set return
	INC	[TERMREAD]			; Tell Read to give up

RET60:
	return

NOCHECKING:
	mov	bx,[DESTHAND]			; Get handle
	XOR	CX,CX
	XCHG	CX,[NXTADD]
	JCXZ	RET60				; If Nothing to write, forget it
	INC	[WRITTEN]			; Flag that we wrote something
	CMP	[NOWRITE],0			; If NOWRITE set, just seek CX bytes
	jz	write_chunk
	jmp	SEEKEND
write_chunk:
	cmp	inplace,0
	je	write_ready
	cmp	append_saved,0
	jne	write_ready
	push	cx
	call	save_append_tail
	pop	cx
	jnc	write_ready
	jmp	xa_set_error
write_ready:
	XOR	DX,DX
	PUSH	DS
	MOV	DS,[TPA]
ASSUME	DS:NOTHING
	MOV	AH,WRITE
	INT	int_command
	POP	DS
ASSUME	DS:TRANGROUP
	MOV	DX,OFFSET TRANGROUP:NOSPACE_ptr
	JC	xa_set_error_Jmp		;AC022; Failure
	sub	cx,ax
	retz					; Wrote all supposed to
	test	[DESTISDEV],devid_ISDEV
	jz	COPERR				; Is a file, error
	test	[DESTISDEV],devid_RAW
	jnz	DEVWRTERR			; Is a raw device, error
	cmp	[INEXACT],0
	retnz					; INEXACT so OK
	dec	cx
	retz					; Wrote one byte less (the ^Z)

DEVWRTERR:
	MOV	DX,OFFSET TRANGROUP:DEVWMES_ptr

PUBLIC COPERR
COPERR:
	INVOKE	std_Eprintf			;AC022;

public COPERRP
COPERRP:
        push    es
        mov     es,resseg
        assume  es:resgroup
        mov     es:[retcode],1
        pop     es
        assume  es:trangroup
	mov	[DESTCLOSED],1
	cmp	[CFLAG],0
	jz	ENDCOPYJ			; Never actually got it open
	MOV	bx,[DESTHAND]
	CMP	BX,0
	JLE	NoClose
	call	undo_append
	MOV	AH,CLOSE			; Close the file
	INT	int_command

NoClose:
	cmp	inplace,0
	jne	ENDCOPYJ
	MOV	DX,OFFSET TRANGROUP:DESTBUF
	MOV	AH,UNLINK
	INT	int_command			; And delete it
	MOV	[CFLAG],0

ENDCOPYJ:
	JMP	ENDCOPY

XA_SET_ERROR_JMP:				;AN022; Go set up error message
	jmp	xa_set_error			;AN022;

SEEKEND:
	xor	dx,dx				; Zero high half of offset
	xchg	dx,cx				; cx:dx is seek location
	mov	ax,(LSEEK SHL 8) OR 1
	INT	int_command			; Seek ahead in the file
        jc      xa_set_error_Jmp
        return

; A successful in-place ASCII copy may end before the old physical EOF.
; Call with the destination still open, after flushing all buffered bytes.
public finish_append
finish_append proc near
        cmp     append_saved,2
        jb      finish_ok
        mov     bx,desthand
        xor     cx,cx
        mov     ah,WRITE
        int     int_command
        ret
finish_ok:
        clc
        ret
finish_append endp

save_append_tail proc near
        push    es
        mov     es,resseg
        assume  es:resgroup
        mov     es:[append_abort_seg],cs
        pop     es
        assume  es:trangroup
        mov     ax,FILE_TIMES shl 8
        int     int_command
        jc      save_ret
        mov     append_time,cx
        mov     append_date,dx
        xor     cx,cx
        xor     dx,dx
        mov     ax,(LSEEK shl 8) or 1
        int     int_command
        jc      save_ret
        mov     word ptr append_pos,ax
        mov     word ptr append_pos+2,dx
        mov     dx,offset trangroup:tail_buf
        mov     cx,size tail_buf
        mov     tail_count,0
save_read:
        mov     ah,READ
        int     int_command
        jc      save_ret
        or      ax,ax
        jz      save_eof
        add     tail_count,ax
        add     dx,ax
        sub     cx,ax
        jnz     save_read               ; a positive short read is progress
        jmp     short save_long
save_eof:
        cmp     tail_count,0
        je      save_empty
        call    seek_append_pos
        jc      save_ret
        mov     append_saved,2
        ret
save_empty:
        mov     append_saved,1
save_ret:
        ret
save_long:
        ; Use a hidden sibling only for files with data beyond the EOF byte.
        call    seek_append_pos
        jc      save_ret
        mov     si,offset trangroup:destbuf
        mov     cx,desttail
        sub     cx,si
        mov     di,offset trangroup:tail_name
        rep     movsb
        ; DOS 5Ah appends a separator. Preserve drive-relative paths (B:.).
        cmp     di,offset trangroup:tail_name
        je      temp_current_dir
        cmp     di,offset trangroup:tail_name+2
        jne     temp_dir_ready
        cmp     byte ptr [di-1],':'
        jne     temp_dir_ready
temp_current_dir:
        mov     al,'.'
        stosb
temp_dir_ready:
        mov     byte ptr [di],0
        mov     dx,offset trangroup:tail_name
        mov     cx,2
        mov     ah,CreateTempFile
        int     int_command
        jc      save_ret
        mov     tail_handle,ax
        mov     si,desthand
        mov     di,ax
        call    transfer_tail
        jc      discard_failed_save
        mov     bx,desthand
        call    seek_append_pos
        jc      discard_failed_save
        mov     append_saved,3
        ret
discard_failed_save:
        push    ax
        call    release_append
        pop     ax
        stc
        ret
save_append_tail endp

seek_append_pos proc near
        mov     dx,word ptr append_pos
        mov     cx,word ptr append_pos+2
        mov     ax,LSEEK shl 8
        int     int_command
        ret
seek_append_pos endp

; Copy the suffix between the two handles without disturbing COPY's pending
; transfer buffer. A successful short DOS write is still a failed backup.
transfer_tail proc near
        mov     dx,offset trangroup:tail_buf
tail_chunk:
        mov     bx,si
        mov     cx,size tail_buf
        mov     ah,READ
        int     int_command
        jc      transfer_done
        or      ax,ax
        jz      transfer_done
        mov     cx,ax
        mov     bx,di
        mov     ah,WRITE
        int     int_command
        jc      transfer_done
        cmp     cx,ax
        je      tail_chunk
        mov     ax,error_write_fault
        stc
transfer_done:
        ret
transfer_tail endp

; Called only for an active internal COPY, with its DOS handles still open.
public abort_append
abort_append proc far
        push    cs
        pop     ds
        push    cs
        pop     es
        call    undo_append
        ret
abort_append endp

public undo_append
undo_append proc near
        mov     bx,desthand
        cmp     inplace,0
        retz
        cmp     append_saved,0
        je      undo_release            ; interrupt during backup creation
        call    seek_append_pos
        jc      undo_failed
        cmp     append_saved,2
        jb      undo_length
        jne     undo_long
        mov     dx,offset trangroup:tail_buf
        mov     cx,tail_count
        mov     ah,WRITE
        int     int_command
        jc      undo_failed
        cmp     ax,cx
        jne     undo_failed
        jmp     short undo_length
undo_long:
        mov     bx,tail_handle
        xor     cx,cx
        xor     dx,dx
        mov     ax,LSEEK shl 8
        int     int_command
        jc      undo_failed
        mov     si,bx
        mov     di,desthand
        call    transfer_tail
        jc      undo_failed
undo_length:
        mov     bx,desthand
        xor     cx,cx
        mov     ah,WRITE
        int     int_command
        jc      undo_failed
        mov     cx,append_time
        mov     dx,append_date
        mov     ax,(FILE_TIMES shl 8) or 1
        int     int_command
        jc      undo_failed
        mov     ah,Commit               ; keep the saved suffix until the restore is durable
        int     int_command
        jc      undo_failed
undo_release:
        call    release_append
        jmp     short undo_done
undo_failed:
        call    disarm_append
        ; Keep the saved suffix if restoration itself failed.
        mov     dx,offset trangroup:DEVWMES_ptr
        invoke  std_eprintf
        cmp     tail_handle,-1
        je      undo_done
        mov     dx,offset trangroup:tail_name
        mov     string_ptr_2,dx
        mov     dx,offset trangroup:string_buf_ptr
        invoke  std_eprintf
undo_done:
        mov     bx,desthand
        ret
undo_append endp

public release_append
release_append proc near
        mov     append_saved,0          ; rollback finished or destination committed
        cmp     tail_handle,-1
        je      release_done
        mov     bx,tail_handle
        mov     ah,CLOSE
        int     int_command
        mov     dx,offset trangroup:tail_name
        mov     ah,UNLINK
        int     int_command
        mov     tail_handle,-1
release_done:
        call    disarm_append
        ret
release_append endp

disarm_append proc near
        push    es
        mov     es,resseg
        assume  es:resgroup
        mov     es:[append_abort_seg],0
        pop     es
        assume  es:trangroup
        ret
disarm_append endp

TRANCODE ENDS
	 END
