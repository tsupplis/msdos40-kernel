; IBM SBCS extension to function 0Ah. DI is the insertion point in INBUF,
; DH is the complete line length. DS:SI and BX still describe the caller's
; template. Up can also recall a nonblank line for the same PSP and buffer.
        i_need  BCON,DWORD
        i_need  ConSwap,BYTE

EditConsole:
        push    ds
        push    si
        push    bx
        push    dx
        mov     ss:EditActive,0
        mov     bx,1
EditHandle:
        invoke GetConsoleSft
        jc      EditChecked
        mov     ax,[si.sf_flags]
        and     ax,sf_isnet OR devid_device OR devid_device_raw
        cmp     ax,devid_device
        jne     EditChecked
        mov     ax,word ptr [si.sf_devptr]
        cmp     ax,word ptr [BCON]
        jne     EditChecked
        mov     ax,word ptr [si.sf_devptr+2]
        cmp     ax,word ptr [BCON+2]
        jne     EditChecked
        dec     bx
        jns     EditHandle
        mov     ss:EditActive,0ffh
EditChecked:
        pop     dx
        pop     bx
        pop     si
        pop     ds
        ret

EditKey:
        invoke  ReadConsoleNoEcho
        cmp     al,4bh
        je      EditLeft
        cmp     al,4dh
        je      EditRight
        cmp     al,47h
        je      EditHome
        cmp     al,4fh
        je      EditEnd
        cmp     al,53h
        je      EditDelKey
        cmp     al,48h
        je      EditUp
        transfer OEMKeyCode             ; includes Ins, F1-F7 and ignored Down

EditLeft:
        cmp     di,offset DOSGROUP:INBUF
        je      EditNext
        mov     bp,di
        dec     bp
        jmp     short EditSeek
EditHome:
        mov     bp,offset DOSGROUP:INBUF
EditSeek:
        call    EditRetreat
EditNext:
        jmp     GETCH

EditRight:
        call    EditLimit
        cmp     di,bp
        je      EditNext
        call    EditStep
        jmp     short EditNext
EditEnd:
        call    EditFinish
        jmp     short EditNext
EditDelKey:
        jmp     EditDelete
EditUp:
        or      dh,dh
        jnz     EditNext
        cmp     byte ptr [ConSwap],0    ; cooked handle reads use shared CONBUF
        jne     EditNext
        xor     ax,ax
        mov     al,bh
        sub     si,ax                   ; rewind even after F4 or Delete
        xor     bh,bh
        ; Prefer the caller's explicit template, including its validation.
        cmp     [si-1],bl
        jne     EditNext
        cmp     byte ptr [bx+si],c_CR
        jne     EditNext
        push    si
        mov     cl,bl
        call    EditIsBlank
        pop     si
        jnz     EditTemplate
        mov     ax,ss:[CurrentPDB]
        cmp     ax,ss:EditOwner
        jne     EditTemplate
        mov     ax,ds
        cmp     ax,word ptr ss:EditBuffer+2
        jne     EditTemplate
        cmp     si,word ptr ss:EditBuffer
        jne     EditTemplate
        mov     cl,ss:EditLength
        cmp     cl,dl
        ja      EditTemplate
        push    ds
        push    si
        push    ss
        pop     ds
        mov     si,offset DOSGROUP:EditHistory
        call    EditCopyRecall
        pop     si
        pop     ds
        jmp     EditNext
EditTemplate:
        mov     cl,bl
        jcxz    EditNext
        call    EditCopyRecall
        mov     bh,bl
        jmp     EditNext
EditCopyRecall:
        CallResident EditHide
EditRecall:
        lodsb
        stosb
        invoke  PrintBufferCharacter
        inc     dh
        loop    EditRecall
        CallResident EditShow
        ret

; DS:SI, CX = text and length. ZF set if empty or entirely spaces/tabs.
EditIsBlank:
        or      cx,cx
        jz      EditBlankDone
EditBlankChar:
        lodsb
        cmp     al,' '
        je      EditBlankNext
        cmp     al,9
        jne     EditBlankDone
EditBlankNext:
        loop    EditBlankChar
EditBlankDone:
        ret

; DS:DI is the caller's text area. INBUF still holds the submitted text.
EditRemember:
        cmp     ss:EditActive,0
        je      EditRememberDone
        cmp     byte ptr ss:[ConSwap],0
        jne     EditRememberDone
        push    ds
        push    di
        push    cx
        mov     ax,ds
        push    ss
        pop     ds
        mov     si,offset DOSGROUP:INBUF
        mov     cl,dh
        push    ax
        call    EditIsBlank
        pop     ax
        jz      EditRememberEnd
        mov     word ptr ss:EditBuffer+2,ax
        mov     word ptr ss:EditBuffer,di
        mov     ax,ss:[CurrentPDB]
        mov     ss:EditOwner,ax
        mov     ss:EditLength,dh
        mov     cl,dh
        mov     si,offset DOSGROUP:INBUF
        mov     di,offset DOSGROUP:EditHistory
        rep     movsb
EditRememberEnd:
        pop     cx
        pop     di
        pop     ds
EditRememberDone:
        ret

EditLimit:
        xor     ax,ax
        mov     al,dh
        add     ax,offset DOSGROUP:INBUF
        mov     bp,ax
        ret
EditStep:
        mov     al,es:[di]
        inc     di
        invoke  PrintBufferCharacter
        ret
; Move the cursor to the end of the line. The text is already on screen.
EditFinish:
        cmp     ss:EditActive,0
        je      EditAtEnd
        call    EditLimit
        cmp     di,bp
        jae     EditAtEnd
        push    cx
        push    si
        mov     si,di
        mov     di,bp
        mov     cl,[CARPOS]
        call    EditSpan
        mov     [CARPOS],cl
        mov     cx,ax
        CallResident OEMAheadCells
        pop     si
        pop     cx
EditAtEnd:
        ret

; ReadKey is about to wait for a key. Leave the cells between the cursor and
; the end of the text for EditBreak. Preserves the editor registers.
EditWait:
        cmp     ss:EditActive,0
        je      EditWaited
        push    ax
        call    EditLimit
        cmp     di,bp
        jae     EditWaitEnd
        push    cx
        push    si
        push    di
        mov     si,di
        mov     di,bp
        mov     cl,[CARPOS]
        call    EditSpan
        pop     di
        pop     si
        pop     cx
        mov     ss:EditTail,ax
EditWaitEnd:
        pop     ax
EditWaited:
        ret

; Measure the prefix ending at DI. AX counts physical cells, CL follows
; DOS CARPOS (Ctrl-T, Ctrl-U and DEL are displayed without advancing it).
EditWidth:
        push    si
        mov     si,offset DOSGROUP:INBUF
        mov     cl,[STARTPOS]
        call    EditSpan
        pop     si
        ret

; Measure ES:[SI,DI) from column CL. Return cells in AX and column in CL.
EditSpan:
        xor     ax,ax
WidthLoop:
        cmp     si,di
        jae     WidthDone
        mov     ch,es:[si]
        inc     si
        cmp     ch,c_HT
        jne     WidthChar
        mov     ch,cl
        and     ch,7
        sub     cl,ch
        add     cl,8
        add     ax,8
        sub     al,ch
        sbb     ah,0
        jmp     short WidthLoop
WidthChar:
        inc     ax
        cmp     ch,7fh
        je      WidthLoop
        cmp     ch,14h
        je      WidthLoop
        cmp     ch,15h
        je      WidthLoop
        inc     cl
        cmp     ch,' '
        jae     WidthLoop
        inc     ax
        inc     cl
        jmp     short WidthLoop
WidthDone:
        xor     ch,ch
        ret

; Retreat from DI to BP. A single Left normally needs only the byte
; crossed. CARPOS is an eight-bit logical column, not a physical distance.
EditRetreat:
        push    cx
        push    si
        mov     si,di
        dec     si
        cmp     si,bp
        jne     RetreatRange
        cmp     ss:EditRebase,0
        jne     RetreatRange
        mov     ch,es:[si]
        cmp     ch,c_HT
        je      RetreatTab
        inc     si
        xor     ax,ax
        xor     cl,cl
        call    WidthChar               ; same rules as a forward measurement
        sub     [CARPOS],cl
        jmp     short RetreatMove

; Tab stops repeat every eight columns. Only the text since the previous
; tab (or the prompt) determines how many spaces this tab produced.
RetreatTab:
        xor     cl,cl
TabPrefix:
        cmp     si,offset DOSGROUP:INBUF
        je      TabAtStart
        cmp     byte ptr es:[si-1],c_HT
        je      TabMeasure
        dec     si
        jmp     short TabPrefix
TabAtStart:
        mov     cl,[STARTPOS]
TabMeasure:
        mov     di,bp
        call    EditSpan
        and     cl,7
        mov     ax,8
        sub     al,cl
        sub     [CARPOS],al
        jmp     short RetreatMove

; Home, repaint, or the first retreat after a physical CR/LF. Measure
; the prefix once, then continue from BP to DI for the distance.
RetreatRange:
        mov     ss:EditRebase,0
        push    di
        mov     di,bp
        mov     si,offset DOSGROUP:INBUF
        mov     cl,[STARTPOS]
        call    EditSpan
        mov     [CARPOS],cl
        pop     di
        call    EditSpan
RetreatMove:
        mov     di,bp
        mov     cx,ax
        jcxz    RetreatDone
        CallResident OEMBackCells
RetreatDone:
        pop     si
        pop     cx
        ret

EditBack:
        cmp     di,offset DOSGROUP:INBUF
        je      EditDone
        mov     bp,di
        dec     bp
        call    EditRetreat
EditDelete:
        call    EditLimit
        cmp     di,bp
        je      EditDone
        call    EditOldWidth
        push    ax                      ; old screen extent
        push    di                      ; cursor after deletion
DeleteShift:
        inc     di
        cmp     di,bp
        jae     DeletePaint
        mov     al,es:[di]
        mov     es:[di-1],al
        jmp     short DeleteShift
DeletePaint:
        dec     dh
        pop     di
        mov     bp,di
        pop     ax
        call    EditPaint
EditDone:
        jmp     GETCH

; Store AL. Carry means capacity exhausted. Fast path echoes an append once.
EditPut:
        push    ax
        call    EditLimit
        cmp     di,bp
        pop     ax
        jb      EditMiddle
        cmp     dh,dl
        jae     EditFull
        stosb
        inc     dh
        invoke  PrintBufferCharacter
        clc
        ret
EditFull:
        stc
        ret
EditMiddle:
        push    ax
        call    EditOldWidth
        xchg    bp,ax                   ; BP = old extent, AX = end pointer
        cmp     byte ptr [INSMODE],0
        je      EditReplace
        cmp     dh,dl
        jb      EditRoom
        pop     ax
        jmp     short EditFull
EditRoom:
        inc     dh
        push    bx
        mov     bx,ax
InsertShift:
        mov     al,es:[bx-1]
        mov     es:[bx],al
        dec     bx
        cmp     bx,di
        ja      InsertShift
        pop     bx
EditReplace:
        pop     ax
        mov     es:[di],al
        mov     ax,bp
        mov     bp,di
        inc     bp                      ; cursor after inserted/replaced byte
        call    EditPaint
        clc
        ret

; BP = old end pointer. Preserve the editor and template-copy loop registers.
EditOldWidth:
        push    di
        push    cx
        mov     di,bp
        call    EditWidth
        pop     cx
        pop     di
        ret

; Physical cursor is at DI, before the changed suffix. Prefix is unchanged.
; AX = old extent, BP = desired cursor. Repaint suffix and erase stale cells.
; The cursor is hidden unless this only erases a single cell.
EditPaint:
        push    cx
        push    bp
        push    ax
        call    EditLimit
        cmp     di,bp
        jae     PaintTail
        CallResident EditHide
PaintTail:
        cmp     di,bp
        jae     PaintedTail
        call    EditStep
        jmp     short PaintTail
PaintedTail:
        call    EditWidth
        pop     cx
        sub     cx,ax
        jbe     PaintSeek
        cmp     cx,1
        jbe     PaintCells
        CallResident EditHide
PaintCells:
        push    cx
        push    word ptr [CARPOS]
PaintErase:
        mov     al,' '
        invoke  OutputChar
        loop    PaintErase
        pop     ax
        mov     [CARPOS],al
        pop     cx
        CallResident OEMBackCells
PaintSeek:
        pop     bp
        call    EditRetreat
        CallResident EditShow
        pop     cx
        ret
