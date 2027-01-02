; Public interface of the BDOS component.
;
; Programs reach the BDOS through INT E0h: function in CL, parameter in DX or
; DS:DX, result in AX and BX. BDOS_BEGIN and BDOS_RUN are private to the launcher.
;
; The far routines below manage the vector. They need DOS and preserve only DS.
;   bdos_detect   CF=0 and ES=segment of the active BDOS, CF=1 if there is none
;   bdos_install  hook INT E0h to the BDOS linked into the calling program
;   bdos_remove   ES=segment of the BDOS that owns INT E0h: restore the old vector

BDOS_INT        equ 0E0h

BDOS_EXIT       equ 0
BDOS_WRITE      equ 2
BDOS_DIRECT     equ 6
BDOS_PRINT      equ 9
BDOS_OPEN       equ 15
BDOS_RENAME     equ 23
BDOS_DRIVE      equ 25
BDOS_USER       equ 32
BDOS_GET_DMA    equ 52                  ; result ES:BX
BDOS_FREE_ALL   equ 58
BDOS_LOAD       equ 59                  ; DS:DX = open FCB, result = base page or -1
BDOS_BEGIN      equ 0F0h                ; a new launcher: forget the previous one
BDOS_RUN        equ 0F1h                ; DX = base page. Returns AL = a RUN_ code and
                                        ; AH<>0 if the program left a submit file
RUN_ENDED       equ 0
RUN_CHAIN       equ 1                   ; the next command line is at the DMA address

; Base page. It starts with one 6-byte entry per group form, filled by the
; loader. The launcher fills the rest.
BP_ENTRY        equ 6
BP_LAST         equ 0                   ; last byte offset, 3 bytes
BP_BASE         equ 3
BP_8080         equ 5                   ; 1 if code and data share one group
BP_EXTRA_BASE   equ 2*BP_ENTRY+BP_BASE
BP_ENTRIES      equ 48
BP_FCB1         equ 5Ch
BP_FCB2         equ 6Ch
BP_TAIL         equ 80h

; FCB. DOS keeps its record size where CP/M has S2 and RC.
FCB_BYTES       equ 36
F_TYPE          equ 9
F_EXTENT        equ 12
F_RECORD_SIZE   equ 14
F_NEW_NAME      equ 16                  ; drive and name, for a rename
F_RANDOM        equ 33
RECORD_BYTES    equ 128

; Synthetic disk: 4096 blocks of 2 KiB, so that one directory entry is one
; 16 KiB extent. The directory has the first blocks.
DISK_BLOCKS     equ 4096
DIRECTORY_BLOCKS equ 8

CTRL_C          equ 3

ifdef BDOS_COMPONENT
BELL            equ 7
BACKSPACE       equ 8
TAB             equ 9
LF              equ 10
CR              equ 13
ESCAPE          equ 27
else
; DOS program segment prefix
P_ENVIRONMENT   equ 2Ch
P_TAIL          equ 80h

extrn bdos_detect:far,bdos_install:far,bdos_remove:far
endif
