REM Driver: PRINTER.SYS with 4201.CPI, code page 437 prepared and selected
MODE LPT1 CP PREP=((437) A:\4201.CPI)
MODE LPT1 CP SEL=437
MODE LPT1 CP /STATUS
if errorlevel 1 echo FAILED idle printer status
PRINT /Z
if not errorlevel 1 echo FAILED invalid PRINT switch
PRINT /D:LPT1 /S:255 /M:1
if errorlevel 1 echo FAILED PRINT installation
PRINT B:\ABSENT.TXT
if not errorlevel 1 echo FAILED missing print file
PRINT A:\SELECT.EXE
if errorlevel 1 echo FAILED print submission
MODE LPT1 CP SEL=437
if not errorlevel 1 echo FAILED changed code page during print
PRINT /T
if errorlevel 1 echo FAILED queue cancellation
MODE LPT1 CP SEL=437
if errorlevel 1 echo FAILED idle code page selection
