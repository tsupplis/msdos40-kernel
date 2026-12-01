; Keep a named EMS allocation across invocations of MEM.EXE. The 's'
; command writes raw free/total page counts to redirected stdout.
bits 16
cpu 8086
org 100h
    cmp byte [82h],'s'
    je stats
    cmp byte [82h],'a'
    je alloc
    cmp byte [82h],'r'
    jne bad
    mov si,name
    mov ax,5401h
    int 67h
    test ah,ah
    jnz bad
    mov ah,45h
    int 67h
    jmp short status
alloc:
    mov bx,3
    mov ah,43h
    int 67h
    test ah,ah
    jnz bad
    mov si,name
    mov ax,5301h
    int 67h
status:
    test ah,ah
    jnz bad
    jmp short done
stats:
    mov ah,42h
    int 67h
    test ah,ah
    jnz bad
    mov [counts],bx
    mov [counts+2],dx
    mov bx,1
    mov cx,4
    mov dx,counts
    mov ah,40h
    int 21h
    jc bad
    cmp ax,cx
    jne bad
done:
    mov ax,4c00h
    int 21h
bad:
    mov ax,4c01h
    int 21h
name db 'MEMPROBE'
counts dw 0,0
