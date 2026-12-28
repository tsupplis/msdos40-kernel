; Byte offsets in DOS's resident JShare table. SHARE.EXE replaces the
; entire table at installation. Each slot contains a 16:16 far pointer.
JS_Reserved       EQU  0 * 4
JS_MFT_Enter      EQU  1 * 4
JS_MFTClose       EQU  2 * 4
JS_MFTclU         EQU  3 * 4
JS_MFTCloseP      EQU  4 * 4
JS_MFTCloN        EQU  5 * 4
JS_Set_Mult_Block EQU  6 * 4
JS_Clr_Mult_Block EQU  7 * 4
JS_Chk_Block      EQU  8 * 4
JS_MFT_Get        EQU  9 * 4
JS_ShSave         EQU 10 * 4
JS_ShChk          EQU 11 * 4
JS_ShCol          EQU 12 * 4
JS_ShCloseFile    EQU 13 * 4
JS_ShSU           EQU 14 * 4

JS_Count          EQU 15
JS_Bytes          EQU JS_Count * 4
