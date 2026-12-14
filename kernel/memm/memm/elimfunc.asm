

	page 58,132
;******************************************************************************
	title	ELIMFUNC - MEMM functions module
;******************************************************************************
;
;   (C) Copyright MICROSOFT Corp. 1986
;
;	Title:	MEMM.EXE - MICROSOFT Expanded Memory Manager 386 Driver
;
;	Module: ELIMFUNC - entry point for VDM functions
;
;	Version: 0.05
;
;	Date:	May 24,1986
;
;	Author:
;
;******************************************************************************
;
;	Change Log:
;
;	DATE	 REVISION	Description
;	-------- --------	--------------------------------------------
;	04/24/86 Original	From EMML LIM driver.
;	06/28/86 0.02		Name change from MEMM386 to MEMM
;	07/05/86 0.04		Added segment R_CODE
;	07/06/86 0.04		Changed assume to DGROUP
;	07/10/86 0.05		jmp $+2 before "POPF"
;
;******************************************************************************
;   Functional Description:
;	This module contains the ON/OFF functionality code for activating/
;   deactivating EMM386 from DOS.  Functions in _TEXT to reduce code in
;   R_CODE segment.
;
;******************************************************************************
.lfcond
.386p
	page
;******************************************************************************
;			P U B L I C   D E C L A R A T I O N S
;******************************************************************************
;
	public	ELIM_Entry
	public	EFunTab
	public	EFUN_CNT
;
	page
;******************************************************************************
;			L O C A L   C O N S T A N T S
;******************************************************************************
;
	include vdmseg.inc
	include emm386.inc
	include driver.equ

FALSE	equ	0
TRUE	equ	not FALSE

;******************************************************************************
;			E X T E R N A L    R E F E R E N C E S
;******************************************************************************
;
_DATA	segment
	extrn	Active_Status:byte, umb_requested:byte
	public	WinSwitch
WinSwitch db	0		; set only across the UMB callback
	extrn	_handle_count:word, _free_count:word, ext_size:word
_DATA	ends

_TEXT	segment
	extrn	GoVirtual:near
	extrn	RRProc:near		; Return processor to real mode(RRTrap)
_TEXT	ends

	page
;******************************************************************************
;			S E G M E N T	D E F I N I T I O N
;******************************************************************************
;
;******************************************************************************
;
;	Code Segment R_CODE
;
;******************************************************************************
;
R_CODE	segment
	assume	cs:R_CODE, ds:DGROUP, es:DGROUP
	public	WinMux
	extrn	next_mux:dword

	extrn	DeviceName:byte, DeviceAttr:word, GemAddress:dword, GemRead:byte
	public	Win67

; Windows 3.1 enhanced mode. EMS alone uses the original header entry.
; UMBs require the 1605h callback and a successful GEMMIS query before
; switching off paging. Even a failed startup can send 1606h.
WIN_EMS		equ	1	; accepts AX=0101h through ELIM_Entry
WIN_UMB		equ	2	; awaiting the disable callback
WIN_OFF		equ	3	; Windows owns the mappings
WIN_BACK	equ	4	; callback restored V86, awaiting shutdown
WinStart	db	0
Saved67		dd	0
Temp67		db	0

WinMux	proc	far
	pushf
	test	dl,1			; ignore DOSX
	jnz	short chain_mux
	cmp	ax,1606h
	je	WinStop
	cmp	ax,1605h
	jne	short chain_mux
	cmp	di,030ah
	jb	short chain_mux
	or	cx,cx
	jnz	short chain_mux
	cmp	cs:[WinStart],0
	jne	short chain_mux
	cmp	cs:[GemAddress],0
	jne	short WinOffer
	mov	cs:[WinStart],WIN_EMS
chain_mux:
	popf
	jmp	cs:[next_mux]

WinOffer:
	; Let the rest of the chain contribute its startup records first.
	pushf
	call	cs:[next_mux]
	or	cx,cx
	jnz	short WinReturn
	push	ax
	mov	ax,ds
	or	ax,si
	pop	ax
	jz	short WinPublish
	mov	cx,0ffffh		; two V86 owners cannot share the callback
	jmp	short WinReturn
WinPublish:
	mov	cs:[WinStart],WIN_UMB
	or	cs:[DeviceAttr],IOCTL_SUP
	; WIN386 first checks the name at INT 67h's segment + 0Ah.
	; NOEMS temporarily supplies that signature without exposing LIM.
	cmp	byte ptr cs:[DeviceName+3],'X'
	je	short WinCallback
	push	eax
	xor	ax,ax
	mov	ds,ax
	mov	eax,ds:[019ch]
	mov	cs:[Saved67],eax
	mov	cs:[Temp67],1
	mov	dword ptr cs:[DeviceName+3],'XXXX'
	mov	byte ptr cs:[DeviceName+7],'0'
	mov	word ptr ds:[019ch],offset R_CODE:Win67
	mov	word ptr ds:[019eh],cs
	pop	eax
WinCallback:
	push	cs
	pop	ds
	mov	si,offset R_CODE:Switch86
WinReturn:
	popf
	iret

WinStop:
	cmp	cs:[WinStart],0
	je	chain_mux
	pushad
	push	ds
	and	cs:[DeviceAttr],NOT IOCTL_SUP
	mov	cs:[GemRead],0
	cmp	cs:[Temp67],0
	je	short WinResume
	mov	cs:[Temp67],0
	xor	ax,ax
	mov	ds,ax
	mov	eax,cs:[Saved67]
	mov	ds:[019ch],eax
	mov	dword ptr cs:[DeviceName+3],'$683'	; restore "EMM386$ "
	mov	byte ptr cs:[DeviceName+7],' '
WinResume:
	mov	cs:[WinStart],0
	mov	ax,0100h		; no-op after a successful enable callback
	push	cs
	call	near ptr ELIM_Entry
	pop	ds
	popad
	jmp	chain_mux
WinMux	endp

Win67	proc	near
	mov	ah,84h			; no LIM service on the temporary vector
	iret
Win67	endp

; Far callback, interrupts disabled. AX=0 leaves V86, AX=1 restores
; it. A refused switch must leave the monitor and the UMBs intact.
Switch86 proc	far
	cmp	cs:[GemRead],1
	jne	short SwitchBad
	cmp	ax,1
	ja	short SwitchBad
	pushad
	push	ds
	mov	bx,seg DGROUP
	mov	ds,bx
	mov	bl,al
	add	bl,WIN_UMB		; disable once, then enable once
	cmp	bl,cs:[WinStart]
	jne	short SwitchFail
	xor	al,1			; E_ONOFF uses the opposite convention
	mov	[WinSwitch],1
	call	far ptr E_ONOFF
	mov	[WinSwitch],0
	jc	short SwitchFail
	inc	cs:[WinStart]
	pop	ds
	popad
	ret
SwitchFail:
	pop	ds
	popad
SwitchBad:
	stc
	ret
Switch86 endp

;	ELIM functions table	- far calls
;
EFunTab label	dword
	dw	offset	E_GetStatus
	dw	seg	_TEXT

	dw	offset	E_ONOFF
	dw	seg	_TEXT

EFUN_CNT	equ	($-EFunTab)/4

	page
;******************************************************************************
;	ELIM_Entry - entry point for general ELIM functions
;
;	THIS IS A FAR CALL ROUTINE
;
;	ENTRY:	REAL or VIRTUAL mode only
;		AH = 0	=> get current status of VDM/EMM386
;		AH = 1	=> ON or Windows OFF
;
;	EXIT: EMM386 is activated/deactivated if possible
;	      NC => no errors.
;	      CY => ERROR occured.
;			AH = error number
;			AH= 01 =>invalid function.
;
;	USED: none
;
;******************************************************************************
ELIM_Entry	proc	far
;
	push	bx
	push	ds
;
	mov	bx,seg DGROUP
	mov	ds,bx
;
	cmp	ah,1
	jne	short dispatch_mode
	; AL must match the phase. OFF (1) is only for Windows startup,
	; ON (0) must wait for shutdown. AUTO (2) remains unsupported.
	cmp	al,cs:[WinStart]
	jne	short EE_inv_func
dispatch_mode:
	cmp	ah,EFUN_CNT	;Q: valid function #
	jae	short EE_inv_func	;  N: return error
	xor	bx,bx		;  Y: exec function
	mov	bl,ah		; bx = function #
	shl	bx,2		; dword index
	call	CS:EFunTab[bx]	; call the function
;
EE_exit:
	pop	ds
	pop	bx
	ret
;
EE_inv_func:
	mov	ah,01
	stc
	jmp	short EE_exit
;
ELIM_Entry	endp

R_CODE	ends

	page
;******************************************************************************
;
;	Code Segment _TEXT
;
;******************************************************************************
_TEXT	segment
	assume	cs:_TEXT, ds:DGROUP, es:DGROUP

;******************************************************************************
;	E_GetStatus - get ELIM/VDM status
;
;	ENTRY:	AH = 0
;		DS = DGROUP
;
;	EXIT:	AH = 0 => ELIM ON
;		   = 1 => ELIM OFF
;
;******************************************************************************
E_GetStatus	proc	far
	cmp	[Active_Status],1
	adc	ah,ah			; AH entered as zero, CF now clear
	ret
E_GetStatus	endp

; AL=0 resumes the monitor, AL=1 suspends it. Hold IF clear across
; the ownership checks and switch. NOEMS has no LIM or VCPI tables.
E_ONOFF proc	far
	pushf
	cli
	or	al,al
	jnz	short EOO_OFF
	cmp	[Active_Status],0
	jne	short EOO_inv
	call	GoVirtual
	jmp	short EOO_OK
EOO_OFF:
	cmp	al,1
	jne	short EOO_inv
	cmp	[umb_requested],UMB_NOEMS
	je	short EOO_ready
	; Only the system handle may remain. Each live VCPI allocation
	; keeps at least one 16 KiB frame out of the free EMS pool.
	cmp	[_handle_count],1
	jne	short EOO_inv
	mov	bx,[ext_size]		; configured extended memory in KiB
	shr	bx,4
	cmp	bx,[_free_count]
	jne	short EOO_inv
EOO_ready:
	cmp	[Active_Status],0
	je	short EOO_inv
	push	ax
	call	RRProc
	pop	ax
	cmp	[Active_Status],0	; RetReal must have completed
	jne	short EOO_inv
EOO_OK:
	popf
	clc
	ret
EOO_inv:
	popf
	mov	ah,1
	stc
	ret
E_ONOFF endp

;
_TEXT	ends

	end

