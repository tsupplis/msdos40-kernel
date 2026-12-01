	page 58,132
	title	UMB - upper memory mapping and XMS UMB services
;******************************************************************************
; RAM and NOEMS. PlanUmb reserves unused upper address windows before the
; EMS window table is built. MapUmb binds them to dedicated XMS backing.
; InstallUmb publishes the resident service only after paging is active.
;******************************************************************************
.386p
	include vdmseg.inc
	include emmdef.inc
	include emm386.inc
	include page.inc

	public	PlanUmb, MapUmb, InstallUmb
	public	umb_requested, umb_kb, umb_physical
	public	umb_first_seg, umb_span_kb

UMB_END		equ	0e000h		; leave E000-FFFF system firmware alone
WINDOW_PARAS	equ	0400h		; one 16 KiB LIM window
PAGE_PARAS	equ	P_SIZE / 16
UMB_PAGE_COUNT	equ	(UMB_END-UMB_FIRST) / PAGE_PARAS
UMB_WINDOW	equ	1		; neither PAGE_MAPPABLE nor PAGE_NOT_MAPPABLE
UNAVAILABLE	equ	0ffh

_DATA	segment
	extrn	PF_Base:word
umb_requested	db	0
_DATA	ends

R_CODE	segment
	assume	cs:R_CODE, ds:nothing, es:nothing
next_mux	dd	0
next_xms	dd	0
; One byte per 4 KiB page: 0 = free, 1..UMB_PAGE_COUNT = grant length at
; its base, FF = unavailable or interior of a live grant. Only an exact
; grant base can release pages. Adjacent free pages form a run implicitly.
umb_pages	db	UMB_PAGE_COUNT dup (UNAVAILABLE)

; As in UMBS.SYS, interpose on XMS entry discovery, not on the provider's
; code. Its existing entry pointers remain valid for existing clients.
UmbMultiplex	proc	far
	pushf
	cmp	ax,4310h
	je	um_entry
	popf
	jmp	cs:[next_mux]
um_entry:
	popf
	push	cs
	pop	es
	mov	bx,offset R_CODE:UmbEntry
	iret
UmbMultiplex	endp

UmbEntry	proc	far
	jmp	short ue_dispatch	; standard five-byte chainable XMS entry
	nop
	nop
	nop
ue_dispatch:
	cmp	ah,10h
	je	UmbRequest
	cmp	ah,11h
	je	UmbRelease
	jmp	cs:[next_xms]
UmbEntry	endp

; XMS 10h. DX = paragraphs requested. Return AX=1, BX=segment, DX=actual
; paragraphs (rounded to a page); or AX=0, BL=B0/B1, DX=largest grant.
; Search, selection and ownership update must not be interrupted.
UmbRequest	proc	near
	pushf
	cli
	push	si
	push	cx
	xor	si,si
	xor	cx,cx			; paragraphs in current free run
	xor	ax,ax			; largest free run so far
ur_scan:
	cmp	cs:umb_pages[si],0
	jne	ur_hole
	add	cx,PAGE_PARAS
	cmp	cx,ax
	jbe	ur_try
	mov	ax,cx
ur_try:
	test	dx,dx			; a zero-sized request grants nothing
	jz	ur_next
	cmp	cx,dx
	jae	ur_found
	jmp	short ur_next
ur_hole:
	xor	cx,cx
ur_next:
	inc	si
	cmp	si,UMB_PAGE_COUNT
	jb	ur_scan
	mov	dx,ax
	xor	ax,ax
	mov	bl,0b0h
	test	dx,dx
	jnz	ur_done
	mov	bl,0b1h
	jmp	short ur_done
ur_found:
	mov	dx,cx			; actual grant in paragraphs
	shr	cx,8			; pages in grant
	inc	si
	sub	si,cx			; index of first page
	mov	bx,si
	shl	bx,8
	add	bx,UMB_FIRST
	mov	cs:umb_pages[si],cl
	jmp	short ur_marked
ur_mark:
	inc	si
	mov	cs:umb_pages[si],UNAVAILABLE
ur_marked:
	loop	ur_mark
	mov	ax,1
ur_done:
	pop	cx
	pop	si
	popf
	retf
UmbRequest	endp

; XMS 11h. DX = original grant segment. BL=B2 on an invalid, interior or
; already released address. Keep the mapping; only ownership changes.
UmbRelease	proc	near
	pushf
	cli
	push	si
	push	cx
	mov	si,dx
	sub	si,UMB_FIRST
	cmp	si,UMB_END-UMB_FIRST
	jae	ul_invalid
	test	si,PAGE_PARAS-1
	jnz	ul_invalid
	shr	si,8
	xor	cx,cx
	mov	cl,cs:umb_pages[si]
	jcxz	ul_invalid
	cmp	cl,UNAVAILABLE
	je	ul_invalid
ul_clear:
	mov	cs:umb_pages[si],0
	inc	si
	loop	ul_clear
	mov	ax,1
	jmp	short ul_done
ul_invalid:
	xor	ax,ax
	mov	bl,0b2h
ul_done:
	pop	cx
	pop	si
	popf
	retf
UmbRelease	endp
R_CODE	ends

LAST	segment
	assume	cs:LAST, ds:DGROUP, es:nothing
	extrn	mappable_segs:byte
umb_kb		dw	0
umb_physical	dd	0
umb_first_seg	dw	0		; first selected window, in scan order
umb_span_kb	dw	0		; distance through last window, including gaps

; Entry: ES:BX = installed XMS entry, DS = DGROUP. CF set if UMBs cannot
; be provided safely. Do not steal windows from an existing UMB provider.
; A candidate must pass the ROM/RAM/exclusion scan, lie outside the chosen
; four-window frame (RAM only), and read entirely as FF or 00 (empty bus or ROM
; padding). Reject mixed contents even without an option-ROM signature.
; Uses AX, BX, CX, DX, SI, DI, ES.
PlanUmb	proc	near
	push	ds
	push	seg R_CODE
	pop	ds
	assume	ds:R_CODE
	mov	word ptr [next_xms],bx
	mov	word ptr [next_xms+2],es
	mov	ah,10h
	mov	dx,0ffffh
	call	[next_xms]
	pop	ds
	assume	ds:DGROUP
	test	ax,ax
	jnz	pu_failed
	cmp	bl,80h			; only "not implemented" leaves us ownership
	jne	pu_failed
	cld
	mov	bx,UMB_FIRST
	mov	si,UMB_FIRST / WINDOW_PARAS
pu_scan:
	cmp	cs:mappable_segs[si],PAGE_MAPPABLE
	jne	pu_next
	cmp	[umb_requested],UMB_NOEMS
	je	pu_check_window
	mov	ax,bx
	sub	ax,[PF_Base]
	cmp	ax,4 * WINDOW_PARAS
	jb	pu_next
pu_check_window:
	mov	es,bx
	xor	di,di
	mov	ax,es:[di]
	test	ax,ax
	jz	pu_check_fill
	cmp	ax,0ffffh
	jne	pu_next
pu_check_fill:
	mov	cx,WINDOW_PARAS * 8	; words in one 16 KiB window
	repe	scasw
	jne	pu_next
	mov	cs:mappable_segs[si],UMB_WINDOW
	cmp	[umb_requested],UMB_NOEMS
	jne	pu_count		; RAM packs its backing windows consecutively
	cmp	cs:[umb_kb],0
	jne	pu_grow
	mov	cs:[umb_first_seg],bx
pu_grow:
	mov	ax,bx
	sub	ax,cs:[umb_first_seg]
	add	ax,WINDOW_PARAS
	shr	ax,6			; paragraphs to KiB
	mov	cs:[umb_span_kb],ax
pu_count:
	add	cs:[umb_kb],16
pu_next:
	inc	si
	add	bx,WINDOW_PARAS
	cmp	bx,UMB_END
	jb	pu_scan
	cmp	cs:[umb_kb],1		; CF set if no window survived
	ret
pu_failed:
	stc
	ret
PlanUmb	endp

; ES = first page table, before relocation or paging. Replace only the
; identity PTEs reserved by PlanUmb, in increasing XMS backing order.
; Preserve all registers; leave the caller's page-table cursor unchanged.
MapUmb	proc	near
	cmp	cs:[umb_kb],0		; ordinary EMS keeps the identity mapping
	je	mu_done
	pushad
	push	ds
	mov	dl,[umb_requested]	; DS still addresses DGROUP
	push	seg R_CODE
	pop	ds
	assume	ds:R_CODE
	mov	eax,cs:[umb_physical]
	or	al,P_AVAIL
	mov	di,(UMB_FIRST / PAGE_PARAS) * 4
	mov	si,UMB_FIRST / WINDOW_PARAS
	xor	bx,bx			; index in resident grant map
mu_window:
	mov	cx,WINDOW_PARAS / PAGE_PARAS
mu_page:
	cmp	cs:mappable_segs[si],UMB_WINDOW
	jne	mu_next
	mov	es:[di],eax
	mov	umb_pages[bx],0
	jmp	short mu_advance
mu_next:
	cmp	dl,UMB_NOEMS		; fixed NOEMS layout retains gaps for DMA
	jne	mu_cursor
mu_advance:
	add	eax,P_SIZE
mu_cursor:
	add	di,4
	inc	bx
	loop	mu_page
	inc	si
	cmp	bx,UMB_PAGE_COUNT
	jb	mu_window
	pop	ds
	assume	ds:DGROUP
	popad
mu_done:
	ret
MapUmb	endp

; Successful installation only; paging is live. Publish the
; resident entry atomically, retaining the previous multiplex handler.
InstallUmb	proc	near
	push	ds
	push	es
	push	ax
	push	bx
	mov	ax,352fh
	int	21h
	push	seg R_CODE
	pop	ds
	assume	ds:R_CODE
	mov	word ptr [next_mux],bx
	mov	word ptr [next_mux+2],es
	push	dx
	mov	dx,offset R_CODE:UmbMultiplex
	mov	ax,252fh
	int	21h
	pop	dx
	pop	bx
	pop	ax
	pop	es
	pop	ds
	ret
InstallUmb	endp
LAST	ends
	end
