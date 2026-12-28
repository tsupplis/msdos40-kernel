REM Commands: FDISK (no hard disk), GRAPHICS (uses GRAPHICS.PRO)
REM @expect ^No fixed disks present$
REM @expect ^GRAPHICS +[0-9]
ECHO == fdisk
FDISK < A:\CR.TXT
IF ERRORLEVEL 1 ECHO FAILED FDISK interactive exit
FDISK /STATUS
IF NOT ERRORLEVEL 1 ECHO FAILED FDISK accepted missing disk
IF ERRORLEVEL 2 ECHO FAILED FDISK unexpected status
ECHO == graphics
GRAPHICS
IF ERRORLEVEL 1 ECHO FAILED GRAPHICS installation
MEM /C
