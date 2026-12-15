TITLE   WIN386 - Windows 3.1 enhanced-mode cooperation
NAME    WIN386

include dosseg.asm
include version.inc
include dbcs.sw
include editsw.inc

CODE    SEGMENT BYTE PUBLIC 'CODE'
        ASSUME  CS:DOSGROUP,DS:NOTHING,ES:NOTHING,SS:NOTHING

        EXTRN   SaveDS:WORD,SaveBX:WORD,INDOS:BYTE,USER_ID:WORD
        EXTRN   CritPatch:WORD,UMB_HEAD:WORD
        EXTRN   CONTPOS:WORD,CARPOS:BYTE,UMB_LINKED:BYTE,AllocMethod:BYTE

DOSMGR          EQU     0015h
UID_PATCH       EQU     0002h
POLL_PATCH      EQU     0004h

; This state belongs to the Windows session, outside the swappable data
; area. DOSGROUP remains resident even if DOSCODE moves to the HMA.
        PUBLIC  WinUID,WinPoll
WinUID          DB      0               ; DOSMGR owns USER_ID while set
WinPoll         DB      0               ; yield while waiting for raw CON input
WinStarted      DB      0

; INT 2Fh/1607h, BX=15h, CX=0. DOSMGR copies seven words and uses these
; offsets to set the VM identity and patch the existing INT 2Ah gates.
; Describe the real kernel layout regardless of the SETVER override.
WinLayout       DW      0004h
                DW      OFFSET DOSGROUP:SaveDS,OFFSET DOSGROUP:SaveBX
                DW      OFFSET DOSGROUP:INDOS,OFFSET DOSGROUP:USER_ID
                DW      OFFSET DOSGROUP:CritPatch,OFFSET DOSGROUP:UMB_HEAD

; INT 2Fh/1605h startup chain. DOSMGR already instances the SDA (5D06h)
; and current directories. Also keep console state through chSwitch and
; the allocation strategy private, leaving the global UMB link alone.
; CONTPOS points into CONBUF after a partial cooked read. Its word lives
; outside the buffer range and must follow the same session.
WinInfo         DW      3               ; structure version 3.0
WinNext         DD      0
                DD      0,0             ; no additional VxD
                DW      OFFSET DOSGROUP:WinInstances
InstanceSeg     DW      0
WinInstances    DW      OFFSET DOSGROUP:CARPOS
ConsoleSeg      DW      0
ConsoleSize     DW      0
                DW      OFFSET DOSGROUP:AllocMethod
StrategySeg     DW      0
                DW      1
                DW      OFFSET DOSGROUP:CONTPOS
ReadSeg         DW      0
                DW      2
IF LINEEDIT
; Two sessions may have identical PSP and input buffer addresses.
; Keep the saved line, its owner and the live editor flags together.
        EXTRN   EditActive:BYTE,EditStateEnd:BYTE
                DW      OFFSET DOSGROUP:EditActive
EditorSeg       DW      0
EditorSize      DW      0
ENDIF
                DW      0,0,0

; Entered by jump from the resident INT 2Fh handler with AH=16h.
; A failed startup also sends 1606h. Ignore Standard mode (DOSX) and
; never publish the same startup record twice in a chain.
        PUBLIC  WinHooks
WinHooks PROC NEAR
        CMP     AL,07h
        JE      WinManager
        TEST    DL,1
        JNZ     WinReturn
        CMP     AL,06h
        JE      WinStop
        CMP     AL,05h
        JNE     WinReturn
        CMP     DI,030Ah                ; Windows 3.10 or later
        JB      WinReturn
        OR      CX,CX                   ; an earlier driver vetoed startup
        JNZ     WinReturn
        CMP     CS:[WinStarted],0
        JNE     WinReturn

        MOV     CS:[WinStarted],1
        MOV     WORD PTR CS:[WinNext],BX
        MOV     WORD PTR CS:[WinNext+2],ES
        MOV     CS:[InstanceSeg],CS
        MOV     CS:[ConsoleSeg],CS
        MOV     CS:[ReadSeg],CS
        MOV     CS:[StrategySeg],CS
        MOV     BX,OFFSET DOSGROUP:UMB_LINKED
        SUB     BX,OFFSET DOSGROUP:CARPOS
        MOV     CS:[ConsoleSize],BX
IF LINEEDIT
        MOV     CS:[EditorSeg],CS
        MOV     BX,OFFSET DOSGROUP:EditStateEnd
        SUB     BX,OFFSET DOSGROUP:EditActive
        MOV     CS:[EditorSize],BX
ENDIF
        PUSH    CS
        POP     ES
        MOV     BX,OFFSET DOSGROUP:WinInfo
WinReturn:
        IRET

WinStop:
        MOV     CS:[WinStarted],0
        MOV     CS:[WinUID],0
        MOV     CS:[WinPoll],0
        IRET

WinManager:
        CMP     BX,DOSMGR
        JNE     WinReturn
        CMP     CS:[WinStarted],0
        JE      WinReturn
        JCXZ    WinQuery
        CMP     CX,2
        JE      WinRemove
        CMP     CX,1
        JNE     WinReturn

; Handle the two requests that depend on the layout of movable DOSCODE.
; Windows applies the remaining patches, including the CritPatch gates.
        MOV     BX,DX
        AND     BX,UID_PATCH
        OR      CS:[WinUID],BL
        MOV     AX,DX
        AND     AX,POLL_PATCH
        OR      CS:[WinPoll],AL
        OR      BX,AX
        MOV     AX,0B97Ch
        MOV     DX,0A2ABh
        IRET

WinRemove:
        TEST    DL,UID_PATCH
        JZ      WinRemovePoll
        MOV     CS:[WinUID],0
WinRemovePoll:
        TEST    DL,POLL_PATCH
        JZ      WinRemoved
        MOV     CS:[WinPoll],0
WinRemoved:
        XOR     CX,CX
        IRET

WinQuery:
        PUSH    CS
        POP     ES
        MOV     BX,OFFSET DOSGROUP:WinLayout
        INC     CX
        XOR     DX,DX                   ; default DOS driver segment
        IRET
WinHooks ENDP

CODE    ENDS
        END
