_TEXT segment byte public 'CODE'
        assume cs:_TEXT
        public _cpuClass, _xmsFree

; The high FLAGS bits are set on an 8086/186, clear on a real-mode
; 286 and writable from the 386 on. Restore FLAGS before returning.
_cpuClass proc near
        pushf
        xor     ax,ax
        push    ax
        popf
        pushf
        pop     dx
        and     dx,0f000h
        cmp     dx,0f000h       ; virtual 8086 mode can retain IOPL bits
        jne     newer
        mov     ax,1
        mov     cl,32
        shl     ax,cl           ; only the 8086/88 uses all eight count bits
        jmp     short done
newer:
        mov     ax,2
        mov     dx,7000h
        push    dx
        popf
        pushf
        pop     dx
        test    dx,7000h
        jz      done
        inc     ax
        .386
        mov     cx,sp
        and     sp,0fffch
        pushfd
        pop     edx
        mov     ebx,edx
        xor     edx,40000h      ; AC is writable on a 486 or later
        push    edx
        popfd
        pushfd
        pop     edx
        push    ebx
        popfd
        mov     sp,cx
        xor     edx,ebx
        test    edx,40000h
        jz      done
        inc     ax
        .8086
done:   popf
        ret
_cpuClass endp

; Return free KB, or -1L if the XMS query is unavailable.
_xmsFree proc near
        push    bp
        mov     bp,sp
        push    si
        push    di
        mov     ax,4300h
        int     2fh
        cmp     al,80h
        jne     absent
        mov     ax,4310h
        int     2fh
        push    es
        push    bx
        xor     ah,ah
        call    dword ptr [bp-8]
        or      ax,ax
        jz      absent
        mov     ah,08h
        call    dword ptr [bp-8]
        cmp     bl,0a0h         ; no extended memory left
        je      empty
        or      bl,bl
        jnz     absent
        mov     ax,dx
        jmp     short available
empty:  xor     ax,ax
available:
        xor     dx,dx
        jmp     short finish
absent: mov     ax,-1
        cwd
finish: lea     sp,[bp-4]
        pop     di
        pop     si
        pop     bp
        ret
_xmsFree endp
_TEXT ends
        end
