; Private DOS 4.01N INT 2Fh interface. Query before attempting a write.
; AX=function, BX=request signature, CX=operation. On success BX=reply,
; DX=override (minor:major, zero for native). Other registers preserved.
; A set outside 2.00..4.00 returns BX=SV_BAD_VERSION without storing DX.
SV_FUNCTION equ 0D7A0h
SV_REQUEST  equ 5356h
SV_REPLY    equ 5653h
SV_BAD_VERSION equ 5652h
SV_QUERY    equ 0
SV_SET      equ 1
SV_NATIVE   equ 2               ; DX receives the native DOS version
