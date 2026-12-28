REM Commands: ATTRIB, CHKDSK, FC on the scratch boot floppy
REM @expect ^ +A +R +A:\\AUTOEXEC[.]BAT$
REM @expect ^ +A +A:\\AUTOEXEC[.]BAT$
REM @expect 1,457,664 bytes total disk space
REM @expect 512 bytes in each allocation unit
REM @expect ^FC: no differences encountered$
REM @expect ^00000000: 42 40$
REM @expect ^AUTOEXEC[.]BAT longer than CONFIG[.]SYS$
ECHO == attrib
ATTRIB +R AUTOEXEC.BAT
ATTRIB AUTOEXEC.BAT
ATTRIB -R AUTOEXEC.BAT
ATTRIB AUTOEXEC.BAT
ECHO == chkdsk
CHKDSK A:
IF ERRORLEVEL 1 ECHO FAILED CHKDSK boot disk
ECHO == fc
FC AUTOEXEC.BAT AUTOEXEC.BAT
IF ERRORLEVEL 1 ECHO FAILED FC identical files
FC CONFIG.SYS AUTOEXEC.BAT
IF NOT ERRORLEVEL 1 ECHO FAILED FC different files
