;	SCCSID = @(#)misc.asm	1.1 85/04/10
TITLE MISC - Miscellanious routines for MS-DOS
NAME  MISC
;
; Miscellaneous system calls most of which are CAVEAT
;
;   $SLEAZEFUNC
;   $SLEAZEFUNCDL
;   $GET_INDOS_FLAG
;   $GET_IN_VARS
;   $GET_DEFAULT_DPB
;   $GET_DPB
;   $DISK_RESET
;   $SETDPB
;   $Dup_PDB
;   $CREATE_PROCESS_DATA_BLOCK
;   SETMEM
;   FETCHI_CHECK
;   $GSetMediaID
;
;   Revision  history:
;
;	Created: ARR 30 March 1983
;
;	A000   version 4.00   Jan. 1988
;	A001   D490 -- Change IOCTL subfunctions from 63h, 43h to 66h , 46h

.xlist
;
; get the appropriate segment definitions
;
include dosseg.asm

CODE	SEGMENT BYTE PUBLIC  'CODE'
	ASSUME	SS:DOSGROUP,CS:DOSGROUP

.xcref
INCLUDE DOSSYM.INC
INCLUDE DEVSYM.INC
.cref
.list

ENTRYPOINTSEG	EQU	0CH
MAXDIF		EQU	0FFFH
SAVEXIT 	EQU	10

	i_need	LASTBUFFER,DWORD
	i_need	BuffHead,DWORD
	i_need	INDOS,BYTE
	i_need	SYSINITVAR,BYTE
	i_need	CurrentPDB,WORD
	i_need	CreatePDB,BYTE
	i_need	FATBYTE,BYTE
	i_need	THISCDS,DWORD
	i_need	THISSFT,DWORD
	i_need	FETCHI_TAG,WORD 		 ; for TAG CHECK
	i_need	BUF_HASH_COUNT,WORD		 ;AN000; number of Hash Entries
	i_need	HIGH_SECTOR,WORD		 ;AN000; high word of sector #
	i_need	DOS34_FLAG,WORD 		 ;AN000;
if debug
	I_need	BugLev,WORD
	I_need	BugTyp,WORD
include bugtyp.asm
endif

BREAK <SleazeFunc -- get a pointer to media byte>

;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;									   ;
; Inputs:
;	None
; Function:
;	Return Stuff sort of like old get fat call
; Outputs:
;	DS:BX = Points to FAT ID byte (IBM only)
;		GOD help anyone who tries to do ANYTHING except
;		READ this ONE byte.
;	DX = Total Number of allocation units on disk
;	CX = Sector size
;	AL = Sectors per allocation unit
;	   = -1 if bad drive specified

	procedure   $SLEAZEFUNC,NEAR
ASSUME	DS:NOTHING,ES:NOTHING

	MOV	DL,0

entry	$SLEAZEFUNCDL
;Same as above except drive passed in DL (0=default, 1=A, 2=B, ...)

	context DS
	MOV	AL,DL
	invoke	GETTHISDRV		; Get CDS structure
SET_AL_RET:
;	MOV	AL,error_invalid_drive	; Assume error				;AC000;
	JC	BADSLDRIVE
	invoke	DISK_INFO
	JC	SET_AL_RET		; User FAILed to I 24
	MOV	[FATBYTE],AH
; NOTE THAT A FIXED MEMORY CELL IS USED --> THIS CALL IS NOT
; RE-ENTRANT. USERS BETTER GET THE ID BYTE BEFORE THEY MAKE THE
; CALL AGAIN
	MOV	DI,OFFSET DOSGROUP:FATBYTE
	XOR	AH,AH			; AL has sectors/cluster
	invoke	get_user_stack
ASSUME	DS:NOTHING
	MOV	[SI.user_CX],CX
	MOV	[SI.user_DX],BX
	MOV	[SI.user_BX],DI
	MOV	[SI.user_DS],CS 	; stash correct pointer
	return
BADSLDRIVE:
	transfer    FCB_Ret_ERR
EndProc $SLEAZEFUNC
;									   ;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;

BREAK <$Get_INDOS_Flag -- Return location of DOS critical-section flag>
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;									   ;
; Inputs:
;	None
; Function:
;	Returns location of DOS status for interrupt routines
; Returns:
;	Flag location in ES:BX

	procedure   $GET_INDOS_FLAG,NEAR
ASSUME	DS:NOTHING,ES:NOTHING

	invoke	get_user_stack
	MOV	[SI.user_BX],OFFSET DOSGROUP:INDOS
	MOV	[SI.user_ES],SS
	return
EndProc $GET_INDOS_FLAG
;									   ;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;

BREAK <$Get_IN_VARS -- Return a pointer to DOS variables>
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;									   ;
; Return a pointer to interesting DOS variables This call is version
; dependent and is subject to change without notice in future versions.
; Use at risk.
	procedure   $GET_IN_VARS,NEAR
	invoke	get_user_stack
	MOV	[SI.user_BX],OFFSET DOSGROUP:SYSINITVAR
	MOV	[SI.user_ES],SS
	return
EndProc $GET_IN_VARS
;									   ;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;


        DosCodeEntry $GET_DPB,77
        procedure $GET_DEFAULT_DPB,NEAR
        MOV     DL,0
        JMP     $GET_DPB
EndProc $GET_DEFAULT_DPB

        DosCodeEntry $DISK_RESET2,81
        procedure $DISK_RESET,NEAR
        MOV     AL,-1
        JMP     $DISK_RESET2
EndProc $DISK_RESET
CODE ENDS

DOSCODE SEGMENT BYTE PUBLIC 'DOSCODE'
BREAK <GetDriveDpb -- Return pointer to DPB>
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;									   ;
; DL = DOS drive number (0 for default). On success, return AL=0 and
; the DPB in the saved user DS:BX. Return AL=FFh for an unavailable DPB.
        procedure GetDriveDpb,NEAR
        ASSUME  CS:DOSCODE,SS:DOSGROUP,DS:NOTHING,ES:NOTHING

	context DS
	MOV	AL,DL
	invoke	ResolveDrive		; Get CDS structure
	JC	ISNODRV 		; no valid drive
	LES	DI,[THISCDS]		; check for net CDS
	TEST	ES:[DI.curdir_flags],curdir_isnet
	JNZ	ISNODRV 		; No DPB to point at on NET stuff
	CallResident ECritDisk
	invoke	ReadDirectoryFAT		; Force Media Check and return DPB
	CallResident LCritDisk
	JC	ISNODRV 		; User FAILed to I 24, only error we
					;   have.
	CallResident get_user_stack
ASSUME	DS:NOTHING
	MOV	[SI.user_BX],BP
	MOV	[SI.user_DS],ES
	XOR	AL,AL
	return

ISNODRV:
	MOV	AL,-1
	return
EndProc GetDriveDpb
;									   ;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;


BREAK <$Disk_Reset -- Flush out all dirty buffers>

	procedure   ResetDiskBuffers,NEAR
ASSUME	DS:NOTHING,ES:NOTHING

; AL must be FFh to flush all drives. Reset invalidates the entire cache
; even when a drive number limits which dirty buffers are written.
; Returns:
;	Nothing

	context DS
	CallResident ECritDisk
	OR	[DOS34_FLAG],FROM_DISK_RESET					;AN000;
	invoke	FlushBuffers
	AND	[DOS34_FLAG],NO_FROM_DISK_RESET 				;AN000;
;
; We will "ignore" any errors on the flush, and go ahead and invalidate.  This
; call doesn't return any errors and it is supposed to FORCE a known state, so
; let's do it.
;
; Invalidate 'last-buffer' used
;
	MOV	BX,-1
	MOV	WORD PTR [LASTBUFFER+2],BX
	MOV	WORD PTR [LASTBUFFER],BX
;
        CallResident LCritDisk
IF Installed
        MOV     AX,(multNET SHL 8) OR 32
        CallResident DosMultiplex
ELSE
        MOV     AX,-1
        CallResident NetFlushBuf
ENDIF
        return
EndProc ResetDiskBuffers
DOSCODE ENDS

CODE SEGMENT BYTE PUBLIC 'CODE'
        ASSUME CS:DOSGROUP,SS:DOSGROUP,DS:NOTHING,ES:NOTHING

        PUBLIC  FCB_GATE,FcbReturn
FCB_GATE DD     0
        PUBLIC  FCB_SELECTED
FCB_SELECTED:
        JMP     CS:[FCB_GATE]

FcbReturn:
        RETF

; Linked DOSCODE callers run on the DOS stack. The far callback consumes
; the inline resident offset and resumes at the following instruction.
        PUBLIC DosCallbackPtr,DosCallbackLow
DosCallbackPtr DD 0
DosCallbackLow PROC FAR
        PUSH    BP
        MOV     BP,SP
        PUSH    AX
        PUSH    BX
        MOV     BX,[BP+2]               ; native caller shares our CS
        MOV     AX,CS:[BX]
        LEA     BX,[BX+2]
        MOV     [BP+2],BX
        MOV     BX,[BP]
        MOV     WORD PTR [BP],OFFSET DOSGROUP:FcbReturn
        XCHG    AX,[BP-2]               ; target IP above FcbReturn
        MOV     BP,BX
        POP     BX
        RETN
DosCallbackLow ENDP

CODE ENDS

DOSCODE SEGMENT BYTE PUBLIC 'DOSCODE'
        ; A near service return reaches this far return in the same placement.
        PUBLIC DosCodeFarReturn
DosCodeFarReturn:
        RETF

; Report the placement recorded by SYSINIT to the private MEM query.
        ASSUME CS:DOSCODE,SS:DOSGROUP
        i_need DOS_CODE_RESIDENCY,BYTE
        procedure QueryDosResidency,NEAR
        XOR     AX,AX
        MOV     AL,SS:[DOS_CODE_RESIDENCY]
        RET
EndProc QueryDosResidency
DOSCODE ENDS
DOSEND SEGMENT BYTE PUBLIC 'DOSEND'
        EXTRN ProcEntries:WORD,AllocEntries:WORD,CloseEntries:WORD,BufEntries:WORD,DinfoEntries:WORD,CreateEntries:WORD
        EXTRN RomEntries:WORD,MknodeEntries:WORD,FinfoEntries:WORD
        EXTRN DupEntries:WORD,DiskEntries:WORD,Disk2Entries:WORD,Disk3Entries:WORD,ExtattrEntries:WORD
        EXTRN FileEntries:WORD,IsearchEntries:WORD,CpmioEntries:WORD,Cpmio2Entries:WORD
        EXTRN AbortEntries:WORD,SearchEntries:WORD,RenameEntries:WORD,OpenEntries:WORD,FatEntries:WORD
        EXTRN DirEntries:WORD,Dir2Entries:WORD,DircallEntries:WORD
        EXTRN Macro2Entries:WORD,FcbEntriesTable:WORD
        EXTRN FcbIoEntries:WORD,FcbIo2Entries:WORD
        EXTRN GetsetEntries:WORD,ParseEntries:WORD,TimeEntries:WORD,DevEntries:WORD,PathEntries:WORD,HandleEntries:WORD
        EXTRN IoctlEntries:WORD,MacroEntries:WORD,DeleteEntries:WORD,LockEntries:WORD,ShareEntries:WORD,UtilEntries:WORD
        EXTRN SrvCallEntries:WORD,Misc2Entries:WORD
        EXTRN MsCodeEntries:WORD,MsCtrlcEntries:WORD
        PUBLIC DosCodeModules
DosCodeModules LABEL WORD
        DW OFFSET DOSGROUP:MsCodeEntries
        DW OFFSET DOSGROUP:MsCtrlcEntries
        DW OFFSET DOSGROUP:MiscEntries
        DW OFFSET DOSGROUP:GetsetEntries
        DW OFFSET DOSGROUP:ParseEntries
        DW OFFSET DOSGROUP:TimeEntries
        DW OFFSET DOSGROUP:DevEntries
        DW OFFSET DOSGROUP:Misc2Entries
        DW OFFSET DOSGROUP:SrvCallEntries
        DW OFFSET DOSGROUP:UtilEntries
        DW OFFSET DOSGROUP:ShareEntries
        DW OFFSET DOSGROUP:LockEntries
        DW OFFSET DOSGROUP:DeleteEntries
        DW OFFSET DOSGROUP:MacroEntries
        DW OFFSET DOSGROUP:IoctlEntries
        DW OFFSET DOSGROUP:HandleEntries
        DW OFFSET DOSGROUP:PathEntries
        DW OFFSET DOSGROUP:FcbIoEntries
        DW OFFSET DOSGROUP:FcbIo2Entries
        DW OFFSET DOSGROUP:Macro2Entries
        DW OFFSET DOSGROUP:FcbEntriesTable
        DW OFFSET DOSGROUP:ProcEntries
        DW OFFSET DOSGROUP:AllocEntries
        DW OFFSET DOSGROUP:CloseEntries
        DW OFFSET DOSGROUP:BufEntries
        DW OFFSET DOSGROUP:DinfoEntries
        DW OFFSET DOSGROUP:CreateEntries
        DW OFFSET DOSGROUP:RomEntries
        DW OFFSET DOSGROUP:MknodeEntries
        DW OFFSET DOSGROUP:FinfoEntries
        DW OFFSET DOSGROUP:DupEntries
        DW OFFSET DOSGROUP:DiskEntries
        DW OFFSET DOSGROUP:Disk2Entries
        DW OFFSET DOSGROUP:Disk3Entries
        DW OFFSET DOSGROUP:ExtattrEntries
        DW OFFSET DOSGROUP:AbortEntries
        DW OFFSET DOSGROUP:SearchEntries
        DW OFFSET DOSGROUP:RenameEntries
        DW OFFSET DOSGROUP:OpenEntries
        DW OFFSET DOSGROUP:FatEntries
        DW OFFSET DOSGROUP:DirEntries
        DW OFFSET DOSGROUP:Dir2Entries
        DW OFFSET DOSGROUP:DircallEntries
        DW OFFSET DOSGROUP:FileEntries
        DW OFFSET DOSGROUP:IsearchEntries
        DW OFFSET DOSGROUP:CpmioEntries
        DW OFFSET DOSGROUP:Cpmio2Entries
        DW 0
MiscEntries LABEL WORD
        DW OFFSET DOSGROUP:$GET_DPB_VECTOR, OFFSET DOSGROUP:GetDriveDpb
        DW OFFSET DOSGROUP:$DISK_RESET2_VECTOR, OFFSET DOSGROUP:ResetDiskBuffers
        DW OFFSET DOSGROUP:$SETDPB_VECTOR, OFFSET DOSGROUP:BuildDPB
        DW OFFSET DOSGROUP:DupPdbEntry_VECTOR, OFFSET DOSGROUP:DuplicatePsp
        DW OFFSET DOSGROUP:$CREATE_PROCESS_DATA_BLOCK_VECTOR, OFFSET DOSGROUP:CopyPsp
        DW OFFSET DOSGROUP:SETMEM_VECTOR, OFFSET DOSGROUP:InitPspHeader
        DW 0
DOSEND ENDS

CODE SEGMENT BYTE PUBLIC 'CODE'
        ASSUME CS:DOSGROUP,SS:DOSGROUP

; Redirectors may call user code while handling the multiplex interrupt.
        procedure DosMultiplex,NEAR
        INT     2Fh
        return
EndProc DosMultiplex

        DosCodeEntry $SETDPB,54
        DosCodeEntry DupPdbEntry,61
        DosCodeEntry $CREATE_PROCESS_DATA_BLOCK,71
        DosCodeEntry SETMEM,76

; DOSINIT also enters here after restoring its non-DOS stack.
        procedure $Dup_PDB,NEAR
        PUSH    CS
        POP     DS
        JMP     DupPdbEntry
EndProc $Dup_PDB
CODE ENDS

DOSCODE SEGMENT BYTE PUBLIC 'DOSCODE'
        ASSUME CS:DOSCODE,SS:NOTHING
BREAK <$SetDPB - Create a valid DPB from a user-specified BPB>
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;									   ;
	procedure   BuildDPB,NEAR
ASSUME	DS:NOTHING,ES:NOTHING

; Inputs:
;	ES:BP Points to DPB
;	DS:SI Points to BPB
; Function:
;	Build a correct DPB from the BPB
; Outputs:
; ES:BP and DS preserved all others destroyed

	MOV	DI,BP
	ADD	DI,2			; Skip over dpb_drive and dpb_UNIT
	LODSW
	STOSW				; dpb_sector_size
	CMP	BYTE PTR [SI.BPFTCNT-2],0     ; FAT file system drive		;AN000;
	JNZ	yesfat			      ; yes				;AN000;
	MOV	BYTE PTR ES:[DI.dpb_FAT_count-4],0
	JMP	setend			      ; NO				;AN000;
yesfat:
	MOV	DX,AX
	LODSB
	DEC	AL
	STOSB				; dpb_cluster_mask
	INC	AL
	XOR	AH,AH
LOG2LOOP:
	TEST	AL,1
	JNZ	SAVLOG
	INC	AH
	SHR	AL,1
	JMP	SHORT LOG2LOOP
SAVLOG:
	MOV	AL,AH
	STOSB				; dpb_cluster_shift
	MOV	BL,AL
	MOVSW				; dpb_first_FAT Start of FAT (# of reserved sectors)
	LODSB
	STOSB				; dpb_FAT_count Number of FATs
;	OR	AL,AL			; NONFAT ?				;AN000;
;	JZ	setend			; yes, don't do anything                ;AN000;
	MOV	BH,AL
	LODSW
	STOSW				; dpb_root_entries Number of directory entries
	MOV	CL,5
	SHR	DX,CL			; Directory entries per sector
	DEC	AX
	ADD	AX,DX			; Cause Round Up
	MOV	CX,DX
	XOR	DX,DX
	DIV	CX
	MOV	CX,AX			; Number of directory sectors
	INC	DI
	INC	DI			; Skip dpb_first_sector
	MOVSW				; Total number of sectors in DSKSIZ (temp as dpb_max_cluster)
	LODSB
	MOV	ES:[BP.dpb_media],AL	; Media byte
	LODSW				; Number of sectors in a FAT
	STOSW				;AC000;;>32mb dpb_FAT_size
	MOV	DL,BH			;AN000;;>32mb
	XOR	DH,DH			;AN000;;>32mb
	MUL	DX			;AC000;;>32mb Space occupied by all FATs
	ADD	AX,ES:[BP.dpb_first_FAT]
	STOSW				; dpb_dir_sector
	ADD	AX,CX			; Add number of directory sectors
	MOV	ES:[BP.dpb_first_sector],AX

	MOV	CL,BL		       ;F.C. >32mb				;AN000;
	CMP	WORD PTR ES:[BP.DSKSIZ],0	;F.C. >32mb			;AN000;
	JNZ	normal_dpb	       ;F.C. >32mb				;AN000;
	XOR	CH,CH		       ;F.C. >32mb				;AN000;
	MOV	BX,WORD PTR [SI+BPB_BigTotalSectors-BPB_SectorsPerTrack]	;AN000;
	MOV	DX,WORD PTR [SI+BPB_BigTotalSectors-BPB_SectorsPerTrack+2]	;AN000;
	SUB	BX,AX		       ;AN000;;F.C. >32mb
	SBB	DX,0		       ;AN000;;F.C. >32mb
	OR	CX,CX		       ;AN000;;F.C. >32mb
	JZ	norot		       ;AN000;;F.C. >32mb
rott:				       ;AN000;;F.C. >32mb
	CLC			       ;AN000;;F.C. >32mb
	RCR	DX,1		       ;AN000;;F.C. >32mb
	RCR	BX,1		       ;AN000;;F.C. >32mb
	LOOP	rott		       ;AN000;;F.C. >32mb
norot:				       ;AN000;
	MOV	AX,BX		       ;AN000;;F.C. >32mb
	JMP	setend		       ;AN000;;F.C. >32mb
normal_dpb:
	SUB	AX,ES:[BP.DSKSIZ]
	NEG	AX			; Sectors in data area
;;	MOV	CL,BL			; dpb_cluster_shift
	SHR	AX,CL			; Div by sectors/cluster
setend:
	INC	AX
	MOV	ES:[BP.dpb_max_cluster],AX
	MOV	ES:[BP.dpb_next_free],0 ; Init so first ALLOC starts at
					; begining of FAT
	MOV	ES:[BP.dpb_free_cnt],-1 ; current count is invalid.
	return
EndProc BuildDPB

BREAK <$Create_Process_Data_Block,SetMem -- Set up process data block>
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;									   ;
;
; Inputs:   DX is new segment address of process
;	    SI is end of new allocation block
;
	procedure   DuplicatePsp,NEAR
        ASSUME  CS:DOSCODE,DS:DOSGROUP,ES:NOTHING,SS:NOTHING
	MOV	CreatePDB,0FFH		; indicate a new process
	PUSH	SI
        PUSH    DS                      ; DOSGROUP across the parent PSP copy
	MOV	DS,CurrentPDB
	JMP	SHORT	CreateCopy
EndProc DuplicatePsp

; INT 21h/26h copies the PSP belonging to the caller's saved CS.
	procedure   CopyPsp,NEAR
        ASSUME  CS:DOSCODE,DS:NOTHING,ES:NOTHING,SS:DOSGROUP
        CallResident get_user_stack
	MOV	DS,[SI.user_CS]
	PUSH	DS:[PDB_Block_len]
        PUSH    SS                      ; the dispatcher installed the DOS stack
CreateCopy:
        ASSUME  DS:NOTHING,ES:NOTHING,SS:NOTHING
	MOV	ES,DX
	XOR	SI,SI			; copy all 80h bytes
	MOV	DI,SI
	MOV	CX,80H
	REP	MOVSW
; DOS 3.3 7/9/86

	MOV	CX,FilPerProc		; copy handles in case of
	MOV	DI,PDB_JFN_Table	; Set Handle Count has been issued
	LDS	SI,DS:[PDB_JFN_Pointer]
	REP	MOVSB
	POP	DS                      ; restore the supplied DOSGROUP
        ASSUME  DS:DOSGROUP

; DOS 3.3 7/9/86
	TEST	CreatePDB,0FFh		; Shall we create a process?
	JZ	Create_PDB_cont 	; nope, old style call
;
; Here we set up for a new process...
;

	XOR	BX,BX			; dup all jfns
	MOV	CX,FilPerProc		; only 20 of them

Create_dup_jfn:
	PUSH	ES			; save new PDB
        PUSH    DS
        POP     ES
	invoke	HandleFileInGroup		; get sf pointer
	MOV	AL,-1			; unassigned JFN
	JC	CreateStash		; file was not really open
	TEST	ES:[DI].sf_flags,sf_no_inherit
	JNZ	CreateStash		; if no-inherit bit is set, skip dup.
;
; We do not inherit network file handles.
;
	MOV	AH,BYTE PTR ES:[DI].sf_mode
	AND	AH,sharing_mask
	CMP	AH,sharing_net_fcb
	jz	CreateStash
;
; The handle we have found is duplicatable (and inheritable).  Perform
; duplication operation.
;
	MOV	WORD PTR [THISSFT],DI
	MOV	WORD PTR [THISSFT+2],ES
	invoke	DuplicateCurrentSft	; signal duplication
;
; get the old sfn for copy
;
        PUSH    DS
        POP     ES
	invoke	JobHandleInGroup		; ES:DI is jfn
	MOV	AL,ES:[DI]		; get sfn
;
; Take AL (old sfn or -1) and stash it into the new position
;
CreateStash:
	POP	ES
	MOV	ES:[BX].PDB_JFN_Table,AL; copy into new place!
	INC	BX			; next jfn...
	LOOP	create_dup_jfn

	MOV	BX,CurrentPDB		; get current process
	MOV	ES:[PDB_Parent_PID],BX	; stash in child
	MOV	[CurrentPDB],ES
;
; end of new process create
;
Create_PDB_cont:
	MOV	BYTE PTR [CreatePDB],0h ; reset flag
	POP	AX

	entry	InitPspHeader
ASSUME	DS:NOTHING,ES:NOTHING,SS:NOTHING

; Inputs:
;	AX = Size of memory in paragraphs
;	DX = Segment
; Function:
;	Completely prepares a program base at the
;	specified segment.
; Called at DOS init
; Outputs:
;	DS = DX
;	ES = DX
;	[0] has INT int_abort
;	[2] = First unavailable segment
;	[5] to [9] form a long call to the entry point
;	[10] to [13] have exit address (from int_terminate)
;	[14] to [17] have ctrl-C exit address (from int_ctrl_c)
;	[18] to [21] have fatal error address (from int_fatal_abort)
; DX,BP unchanged. All other registers destroyed.

	XOR	CX,CX
	MOV	DS,CX
	MOV	ES,DX
	MOV	SI,addr_int_terminate
	MOV	DI,SAVEXIT
	MOV	CX,6
	REP	MOVSW
	MOV	ES:[2],AX
	SUB	AX,DX
	CMP	AX,MAXDIF
	JBE	HAVDIF
	MOV	AX,MAXDIF
HAVDIF:
	SUB	AX,10H			; Allow for 100h byte "stack"
	MOV	BX,ENTRYPOINTSEG	;	in .COM files
	SUB	BX,AX
	MOV	CL,4
	SHL	AX,CL
	MOV	DS,DX
	MOV	WORD PTR DS:[PDB_CPM_Call+1],AX
	MOV	WORD PTR DS:[PDB_CPM_Call+3],BX
	MOV	DS:[PDB_Exit_Call],(int_abort SHL 8) + mi_INT
	MOV	BYTE PTR DS:[PDB_CPM_Call],mi_Long_CALL
	MOV	WORD PTR DS:[PDB_Call_System],(int_command SHL 8) + mi_INT
	MOV	BYTE PTR DS:[PDB_Call_System+2],mi_Long_RET
	MOV	WORD PTR DS:[PDB_JFN_Pointer],PDB_JFN_Table
	MOV	WORD PTR DS:[PDB_JFN_Pointer+2],DS
	MOV	WORD PTR DS:[PDB_JFN_Length],FilPerProc
;
; The server runs several PDB's without creating them VIA EXEC.  We need to
; enumerate all PDB's at CPS time in order to find all references to a
; particular SFT.  We perform this by requiring that the server link together
; for us all sub-PDB's that he creates.  The requirement for us, now, is to
; initialize this pointer.
;
	MOV	word ptr DS:[PDB_Next_PDB],-1
	MOV	word ptr DS:[PDB_Next_PDB+2],-1
	return

EndProc CopyPsp
DOSCODE ENDS

CODE SEGMENT BYTE PUBLIC 'CODE'
        ASSUME CS:DOSGROUP,SS:DOSGROUP

;									   ;
;	     C	A  V  E  A  T	  P  R	O  G  R  A  M  M  E  R		   ;
;----+----+----+----+----+----+----+----+----+----+----+----+----+----+----;
	procedure   FETCHI_CHECK,NEAR
ASSUME	DS:NOTHING,ES:NOTHING,SS:NOTHING
	PUSHF
	CMP	CS:[FETCHI_TAG],22642
	JZ	TAG_OK
	invoke	DOSINIT 	      ; go to hell
TAG_OK:
	POPF
	return
EndProc FETCHI_CHECK

BREAK <$GSetMediaID -- get set media ID>
; Inputs:
;	BL= drive number as defined in IOCTL
;	AL= 0 get media ID
;	    1 set media ID
;	DS:DX= buffer containing information
;		DW  0  info level (set on input)
;		DD  ?  serial #
;		DB  11 dup(?)  volume id
;		DB   8 dup(?)  file system type
; Function:
;	Get or set media ID
; Returns:
;	carry clear, DS:DX is filled
;	carry set, error

	procedure   $GSetMediaID,NEAR ;AN000;
ASSUME	DS:NOTHING,ES:NOTHING	      ;AN000;

	MOV	CX,0866H	      ;AN000;MS.; assume get  for IOCTL
	CMP	AL,0		      ;AN001;MS.; get ?
	JZ	doioctl 	      ;AN000;MS.; yes
	CMP	AL,1		      ;AN000;MS.; set ?
	JNZ	errorfunc	      ;AN000;MS.; no
	MOV	CX,0846H	      ;AN001;MS.;
doioctl:			      ;AN000;
	MOV	AL,0DH		      ;AN000;MS.; generic IOCTL
	invoke	$IOCTL		      ;AN000;MS.; let IOCTL take care of it
	return			      ;AN000;MS.;
errorfunc:			      ;AN000;
	error	error_invalid_function;AN000;MS.	; invalid function
EndProc $GSetMediaID		      ;AN000;

CODE	ENDS
END
