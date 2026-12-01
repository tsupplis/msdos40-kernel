

;******************************************************************************
;
;   (C) Copyright MICROSOFT Corp. 1986
;
;	Title:	MEMM - MICROSOFT Expanded Memory Manager 386
;
;	Module: EMM386.INC - general includes for MEMM
;
;	Version: 0.02
;
;	Date:	May 25,1986
;
;	Author:
;
;******************************************************************************
;
;	Change Log:
;
;	DATE	 REVISION	Description
;	-------- --------	--------------------------------------------
;	04/25/86 Original
;	06/28/86 0.02		Name change from MEMM386 to MEMM
;
;******************************************************************************
ifndef INC_LIST
.xlist
endif

EMS_PAGE_KB	equ	16
EMS_PAGE_BYTES	equ	EMS_PAGE_KB * 1024
ABOVE_HMA	equ	110000h		; first aligned EMS frame above the HMA
LIM_TABLE_KB	equ	8		; two private pages, only when LIM is installed
LIM_VIEW	equ	01100000h	; host-only DGROUP alias, beyond the OEM mapping
LIM_TABLE_OFF	equ	0e000h		; last two pages of that view
; Upper-memory installation modes. Zero retains the original EMS-only path.
UMB_RAM		equ	1		; EMS plus upper memory
UMB_NOEMS	equ	2		; upper memory only, no LIM frame or device
UMB_FIRST	equ	0c000h		; lowest segment considered for UMB mapping
UMB_END		equ	0e000h		; exclusive limit for UMBs
RANGE_FIRST	equ	0a000h		; first segment accepted by I= and X=
RANGE_INCLUDE	equ	1
RANGE_EXCLUDE	equ	2
UMB_AVAILABLE	equ	4		; safe page, after applying hardware and I/X policy

;
;   Message Flag Equates
;
INC_PRC_MSG	equ	00000001b	; Incorrect processor type message
INC_DOS_MSG	equ	00000010b	; Incorrect DOS message
MEM_ERR_MSG	equ	00000100b	; Memory error message
INS_ERR_MSG	equ	00001000b	; Already Installed message
NO_PF_MSG	equ	00010000b	; Nowhere to put PF message
NO_XMS_MSG	equ	0020h		; No XMS provider
NO_UMB_MSG	equ	0040h		; no unclaimed UMB space in RAM mode
SIZE_ADJ_MSG	equ	0080h		; EMM Pool size adjusted message
BASE_ADJ_MSG	equ	0100h		; Page Frame Base adjusted msg
MAPA_ADJ_MSG	equ	0200h		; Map register address adjusted msg
INV_PARM_MSG	equ	0400h		; Invalid parameter message
PF_WARN_MSG	equ	0800h		; PF located over ROM warning message
;
;  These messages cause MEMM to not install
;
KILLER_MSG =	INC_PRC_MSG+INC_DOS_MSG+MEM_ERR_MSG+INS_ERR_MSG+NO_PF_MSG+NO_XMS_MSG+NO_UMB_MSG
;
.list	; end of EMM386.INC
