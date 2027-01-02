;	SCCSID = @(#)cpmio.asm	1.1 85/04/10
TITLE	CPMIO - device IO for MSDOS
NAME	CPMIO
;
; Standard device IO for MSDOS (first 12 function calls)
;

.xlist
.xcref
include dosseg.asm
.cref
.list

;
; Old style CP/M 1-12 system calls to talk to reserved devices
;
;   $Std_Con_Input_No_Echo
;   $Std_Con_String_Output
;   $Std_Con_String_Input
;   $RawConIO
;   $RawConInput
;   RAWOUT
;   RAWOUT2
;
;   Revision history:
;
;     A000     version 4.00 - Jan 1988
;     A002     PTM    -- dir >lpt3 hangs
;
;
;
;
;
;
;
;
;
;

CODE	SEGMENT BYTE PUBLIC  'CODE'
	ASSUME	SS:DOSGROUP,CS:DOSGROUP

.xcref
.xlist
INCLUDE DOSSYM.INC
INCLUDE DEVSYM.INC
include doscntry.inc			;AN000		2/12/KK
.list
.cref

IFNDEF	KANJI
KANJI	EQU	0	;FALSE
ENDIF

; The following routines form the console I/O group (funcs 1,2,6,7,8,9,10,11).
; They assume ES and DS NOTHING, while not strictly correct, this forces data
; references to be SS or CS relative which is desired.

    i_need  CARPOS,BYTE
    i_need  STARTPOS,BYTE
    i_need  INBUF,128
    i_need  INSMODE,BYTE
    i_need  user_SP,WORD
    EXTRN   EscChar:BYTE		; lead byte for function keys
    EXTRN   CanChar:BYTE		; Cancel character
    EXTRN   OUTCHA:NEAR 		;AN000 char out with status check 2/11/KK
    i_need  Printer_Flag,BYTE
    i_need  SCAN_FLAG,BYTE
    i_need  DATE_FLAG,WORD
    i_need  Packet_Temp,WORD		; temporary packet used by readtime
    i_need  DEVCALL,DWORD
    i_need  InterChar,BYTE		;AN000;interim char flag ( 0 = regular char)
    i_need  InterCon,BYTE		;AN000;console flag ( 1 = in interim mode )
    i_need  SaveCurFlg,BYTE		;AN000;console out ( 1 = print and do not advance)
    i_need  COUNTRY_CDPG,byte		;AN000; 	2/12/KK
    i_need  TEMP_VAR,WORD		;AN000; 	2/12/KK
    i_need  DOS34_FLAG,WORD		;AN000; 	2/12/KK



        EXTRN FCB_SELECTED:NEAR
        DosCodeEntry $STD_CON_INPUT_NO_ECHO,146
        DosCodeEntry $STD_CON_STRING_OUTPUT,147
        DosCodeEntry $STD_CON_STRING_INPUT,148
        DosCodeEntry $RAW_CON_IO,149
        DosCodeEntry $RAW_CON_INPUT,150
        DosCodeEntry CRLF,151
IF DBCS
LookSiz DB 0
ELSE
include editsw.inc
IF LINEEDIT
        PUBLIC EditActive,EditStateEnd
EditActive DB 0
        i_need CurrentPDB,WORD
        PUBLIC EditOwner
EditOwner DW 0
EditBuffer DD 0
EditLength DB 0
EditHistory DB 254 DUP (?)
EditRebase DB 0                  ; physical CR/LF broke the logical column
EditHidden DB 0                  ; cursor hidden for a repaint
EditShape DW 0                   ; its shape while hidden
EditTail DW 0                    ; cells from the cursor to the end of the text, while ReadKey waits
EditStateEnd LABEL BYTE

; The editor hides the cursor while it repaints more than one cell. Ctrl-C
; can interrupt a repaint, so EditBreak shows it again. EditHide and
; EditShow do nothing when repeated. All three preserve all registers.
        EXTRN   OEMCursorOff:NEAR,OEMCursorSet:NEAR,OEMAheadCells:NEAR
procedure EditHide,NEAR
        cmp     ss:EditHidden,0
        jne     EditHideDone
        push    ax
        call    OEMCursorOff
        mov     ss:EditShape,ax
        mov     ss:EditHidden,1
        pop     ax
EditHideDone:
        ret
EndProc EditHide

procedure EditShow,NEAR
        cmp     ss:EditHidden,0
        je      EditShowDone
        push    cx
        mov     cx,ss:EditShape
        call    OEMCursorSet
        mov     ss:EditHidden,0
        pop     cx
EditShowDone:
        ret
EndProc EditShow

; Ctrl-C leaves the line from the end of its text, as Return does.
procedure EditBreak,NEAR
        call    EditShow
        push    cx
        xor     cx,cx
        xchg    cx,ss:EditTail
        jcxz    EditBreakDone
        call    OEMAheadCells
EditBreakDone:
        pop     cx
        ret
EndProc EditBreak
ENDIF
ENDIF
        PUBLIC  ConsoleIdle
ConsoleIdle PROC NEAR
        INT int_IBM
        RET
ConsoleIdle ENDP
ConsoleFastOutput PROC NEAR
        INT int_fastcon
        RET
ConsoleFastOutput ENDP
CODE ENDS
DOSCODE SEGMENT BYTE PUBLIC 'DOSCODE'
        ASSUME CS:DOSCODE,SS:DOSGROUP
Break
 IF  DBCS							  ;AN000;

;-------------------------------- Start of Korean Support 2/11/KK
	procedure   ReadConsoleNoEcho,NEAR   ;System call 8  ;AN000;
ASSUME	DS:NOTHING,ES:NOTHING					  ;AN000;

StdCILop:							  ;AN000;
	invoke	INTER_CON_INPUT_NO_ECHO 			  ;AN000;
	transfer InterApRet		; go to return fuction	  ;AN000;

EndProc ReadConsoleNoEcho					  ;AN000;

	procedure   INTER_CON_INPUT_NO_ECHO,NEAR		  ;AN000;
ASSUME	DS:NOTHING,ES:NOTHING					  ;AN000;
;-----------------------------------End of Korean Support 2/11/KK

; Inputs:
;	None
; Function:
;	Same as $STD_CON_INPUT_NO_ECHO but uses interim character read from
;	the device.
; Returns:
;	AL = character
;	Zero flag SET if interim character, RESET otherwise

 ELSE								  ;AN000;


;
; Inputs:
;	None
; Function:
;	Input character from console, no echo
; Returns:
;	AL = character

	procedure   ReadConsoleNoEcho,NEAR   ;System call 8
ASSUME	DS:NOTHING,ES:NOTHING

 ENDIF
	PUSH	DS
	PUSH	SI
INTEST:
	CallResident STATCHK
	JNZ	Get
;*************************************************************************
	cmp	[Printer_Flag],0	; is printer idle?
	jnz	no_sys_wait
	mov	ah,5			; get input status with system wait
	invoke  DeviceFunction
no_sys_wait:
;**************************************************************************
	MOV	AH,84h
	CallResident ConsoleIdle

;;; 7/15/86  update the date in the idle loop
;;; Dec 19, 1986 D.C.L. changed following CMP to Byte Ptr from Word Ptr
;;;;		 to shorten loop in consideration of the PC Convertible

	CMP	byte ptr [DATE_FLAG],-1 ; date is updated may be every
	JNZ	NoUpdate		; 65535 x ? ms if no one calls
	PUSH	AX
	PUSH	BX			; following is tricky,
	PUSH	CX			; it may be called by critical handler
	PUSH	DX			; at that time, DEVCALL is used by
					; other's READ or WRITE
	PUSH	DS			; save DS = SFT's sgement
	PUSH SS			; READTIME requires DS=DOSGROUP
	POP	DS

	MOV	AX,0			; therefore, we save DEVCALL
	CALL	Save_Restore_Packet	; save DEVCALL packet
	invoke READTIME		; readtime
	MOV	AX,1
	CALL	Save_Restore_Packet	; restore DEVCALL packet

	PUSH	BX			; the follwing code is to
	MOV	BX,OFFSET DOSGROUP:DATE_FLAG
	ADD	BX,2			; check the TAG
	CMP	word ptr ss:[BX],22642
	JZ	check_ok
	CallResident DOSINIT 		; should never come here
check_ok:
	POP	BX

	POP	DS			; restore DS
	POP	DX
	POP	CX
	POP	BX
	POP	AX
NoUpdate:
	INC	[DATE_FLAG]

;;; 7/15/86 ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
	JMP	Intest
Get:
	XOR	AH,AH
	invoke  DeviceFunction
	POP	SI
	POP	DS
;;; 7/15/86
	MOV	BYTE PTR [SCAN_FLAG],0
	CMP	AL,0	    ; extended code ( AL )
	JNZ	noscan
	MOV	BYTE PTR [SCAN_FLAG],1	; set this flag for ALT_Q key

noscan:
;;; 7/15/86
 IF  DBCS			    ;AN000;
	cmp	ss:[InterChar],1    ;AN000; set the zero flag if the character3/31/KK ;AN000;
 ENDIF				    ;AN000;
	return
 IF  DBCS			    ;AN000;
EndProc INTER_CON_INPUT_NO_ECHO     ;AN000;  ;2/11/KK				      ;AN000;
 ELSE				    ;AN000;
EndProc ReadConsoleNoEcho
 ENDIF				    ;AN000;

Break

; Inputs:
;	DS:DX Point to output string '$' terminated
; Function:
;	Print the string on the console device
; Returns:
;	None

	procedure   WriteConsoleString,NEAR   ;System call 9
ASSUME	DS:NOTHING,ES:NOTHING

	MOV	SI,DX
STRING_OUT1:
	LODSB
 IF  DBCS				;AN000;
	invoke IsLeadByte		;AN000; 	      2/11/KK		 ;AN000;
	jz	SBCS00			;AN000; 	      2/11/KK		 ;AN000;
	invoke	OutputChar			;AN000; 	      2/11/KK		 ;AN000;
	LODSB				;AN000; 	      2/11/KK		 ;AN000;
	JMP	NEXT_STR1		;AN000; 	      2/11/KK		 ;AN000;
SBCS00: 				;AN000; 	      2/11/KK		 ;AN000;
 ENDIF					;AN000;
	CMP	AL,'$'
	retz
NEXT_STR1:
	invoke	OutputChar
	JMP	STRING_OUT1

EndProc WriteConsoleString

IF  DBCS				;AN000;
include kstrin.asm			;AN000;
ELSE					;AN000;
include strin.asm
ENDIF					;AN000;

Break

; Inputs:
;	DL = -1 if input
;	else DL is output character
; Function:
;	Input or output raw character from console, no echo
; Returns:
;	AL = character

	procedure   RawConsoleIO,NEAR   ; System call 6
ASSUME	DS:NOTHING,ES:NOTHING

	MOV	AL,DL
	CMP	AL,-1
	JZ	RAW22				      ;AN000;
	JMP	WriteRawCharacter				      ;AN000;
RAW22:						      ;AN000;
	LES	DI,DWORD PTR [user_SP]		      ; Get pointer to register save area
	XOR	BX,BX
	invoke GetConsoleSft
	retc
 IF  DBCS				;AN000;
	push	word ptr [Intercon]	;AN000;
	mov	[Intercon],0		;AN000; disable interim characters
 ENDIF					;AN000;
	MOV	AH,1
	invoke  DeviceFunction
	JNZ	RESFLG
 IF  DBCS				;AN000;
	pop	word ptr [InterCon]	;AN000; restore interim flag
 ENDIF					;AN000;
	CallResident SPOOLINT
	OR	BYTE PTR ES:[DI.user_F],40H ; Set user's zero flag
	XOR	AL,AL
	return

RESFLG:
	AND	BYTE PTR ES:[DI.user_F],0FFH-40H    ; Reset user's zero flag
 IF  DBCS				;AN000;
	XOR	AH,AH			;AN000;
	invoke  DeviceFunction			;AN000; get the character
	pop	word ptr [InterCon]	;AN000;
	return				;AN000;
 ENDIF					;AN000; 				;AN000;

RILP:
	CallResident SPOOLINT

; Inputs:
;	None
; Function:
;	Input raw character from console, no echo
; Returns:
;	AL = character

	entry	RawConsoleInput	      ; System call 7

	PUSH	BX
	XOR	BX,BX
	invoke GetConsoleSft
	POP	BX
	retc
	MOV	AH,1
	invoke  DeviceFunction
	JNZ	Got
	MOV	AH,84h
	CallResident ConsoleIdle
	JMP	RILP
Got:
	XOR	AH,AH
	invoke  DeviceFunction
 IF  DBCS				;AN000;
	cmp	[InterChar],1		;AN000;    2/11/KK
;								2/11/KK
;	Sets the application zero flag depending on the 	2/11/KK
;	zero flag upon entry to this routine. Then returns	2/11/KK
;	from system call.					2/11/KK
;								2/11/KK
entry	InterApRet			;AN000; 		2/11/KK 	;AN000;
	pushf				;AN000; 3/16/KK
	push	ds			;AN000; 3/16/KK
	push	bx			;AN000; 3/16/KK
	Context DS			;AN000; 3/16/KK
	MOV	BX,offset DOSGROUP:COUNTRY_CDPG.ccDosCodePage
	cmp	word ptr [bx],934	;AN000; 3/16/KK       korean code page ?
	pop	bx			;AN000; 3/16/KK
	pop	ds			;AN000; 3/16/KK
	je	do_koren		;AN000; 3/16/KK
	popf				;AN000; 3/16/KK
	return				;AN000; 3/16/KK
do_koren:				;AN000; 3/16/KK
	popf				;AN000;
	LES	DI,DWORD PTR [user_SP]	;AN000; Get pointer to register save area KK
	jnz	sj0			;AN000; 		      2/11/KK
	OR	BYTE PTR ES:[DI.user_F],40H	;AN000; Set user's zero flag  2/11/KK
	return				;AN000; 		2/11/KK
sj0:					;AN000; 		2/11/KK
	AND	BYTE PTR ES:[DI.user_F],0FFH-40H ;AN000; Reset user's zero flag 2/KK
 ENDIF						 ;AN000;
	return					 ;AN000;
;
;	Output the character in AL to stdout
;
	entry	WriteRawCharacter

	PUSH	BX
	MOV	BX,1

	invoke GetConsoleSft
	JC	RAWRET1

	MOV	BX,[SI.sf_flags]

 ;
 ; If we are a network handle OR if we are not a local device then go do the
 ; output the hard way.
 ;

	AND	BX,sf_isNet + devid_device
	CMP	BX,devid_device
	JNZ	RawNorm
 IF  DBCS					;AN000;
	TEST	[SaveCurFlg],01H		;AN000; print but no cursor adv?
	JNZ	RAWNORM 			;AN000;    2/11/KK
 ENDIF						;AN000;

;	TEST	BX,sf_isnet			; output to NET?
;	JNZ	RAWNORM 			; if so, do normally
;	TEST	BX,devid_device 		; output to file?
;	JZ	RAWNORM 			; if so, do normally

	PUSH	DS
	LDS	BX,[SI.sf_devptr]		; output to special?
	TEST	BYTE PTR [BX+SDEVATT],ISSPEC
	POP	DS
	JZ	RAWNORM 			; if not, do normally
	CallResident ConsoleFastOutput			; quickly output the char
RAWRET:
	CLC
RAWRET1:
	POP	BX
	return
RAWNORM:
	CALL	RAWOUT3
	JMP	RAWRET

;
;	Output the character in AL to handle in BX
;
	entry	WriteRawHandle

	invoke GetConsoleSft
	retc
RAWOUT3:
	PUSH	AX
	JMP	SHORT RAWOSTRT
ROLP:
	CallResident SPOOLINT
	OR	[DOS34_FLAG],CTRL_BREAK_FLAG ;AN002; set control break
	CallResident DSKSTATCHK		     ;AN002; check control break
RAWOSTRT:
	MOV	AH,3
	invoke  DeviceFunction
	JZ	ROLP
	POP	AX
	MOV	AH,2
	invoke  DeviceFunction
	CLC			; Clear carry indicating successful
	return
EndProc RawConsoleIO

; Inputs:
;	AX=0 save the DEVCALL request packet
;	  =1 restore the DEVCALL request packet
; Function:
;	save or restore the DEVCALL packet
; Returns:
;	none

	procedure   Save_Restore_Packet,NEAR
ASSUME	DS:NOTHING,ES:NOTHING

	PUSH	DS
	PUSH	ES
	PUSH	SI
	PUSH	DI
	CMP	AX,0		; save packet
	JZ	save_packet
restore_packet:
	MOV	SI,OFFSET DOSGROUP:Packet_Temp	 ;sourec
	MOV	DI,OFFSET DOSGROUP:DEVCALL	 ;destination
	JMP	set_seg
save_packet:
	MOV	DI,OFFSET DOSGROUP:Packet_Temp	 ;destination
	MOV	SI,OFFSET DOSGROUP:DEVCALL	 ;source
set_seg:
	MOV AX,SS		; set DS,ES to DOSGROUP
	MOV	DS,AX
	MOV	ES,AX
	MOV	CX,11		; 11 words to move
	REP	MOVSW

	POP	DI
	POP	SI
	POP	ES
	POP	DS
	return
EndProc Save_Restore_Packet
DOSCODE ENDS
DOSEND SEGMENT BYTE PUBLIC 'DOSEND'
        PUBLIC CpmioEntries
CpmioEntries LABEL WORD
        DW OFFSET DOSGROUP:$STD_CON_INPUT_NO_ECHO_VECTOR, OFFSET DOSGROUP:ReadConsoleNoEcho
        DW OFFSET DOSGROUP:$STD_CON_STRING_OUTPUT_VECTOR, OFFSET DOSGROUP:WriteConsoleString
        DW OFFSET DOSGROUP:$STD_CON_STRING_INPUT_VECTOR, OFFSET DOSGROUP:ReadConsoleLine
        DW OFFSET DOSGROUP:$RAW_CON_IO_VECTOR, OFFSET DOSGROUP:RawConsoleIO
        DW OFFSET DOSGROUP:$RAW_CON_INPUT_VECTOR, OFFSET DOSGROUP:RawConsoleInput
        DW OFFSET DOSGROUP:CRLF_VECTOR, OFFSET DOSGROUP:ConsoleNewLine
        DW 0
DOSEND ENDS
    END
