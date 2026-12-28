REM Commands: MEM (3 forms), MODE, GRAFTABL
REM @expect ^Conventional +640K
REM @expect ^Modules using memory below 1 MB$
REM @expect ^COMMAND +[0-9]
REM @expect ^ +000000 +000400 +Interrupt Vector
REM @expect ^ +COM1 +System Device Driver
REM @expect ^Status for device LPT1:
REM @expect ^Status for device CON:
REM @expect ^Active Code Page: None$
REM @expect ^Previous Code Page: None$
REM @expect ^Active Code Page: 437$
REM @expect ^Active Code Page: 437$
ECHO == mem
MEM
ECHO == mem /classify
MEM /CLASSIFY
ECHO == mem /debug
MEM /DEBUG
ECHO == mode
MODE
ECHO == graftabl
GRAFTABL /STATUS
GRAFTABL 437
GRAFTABL /STATUS
