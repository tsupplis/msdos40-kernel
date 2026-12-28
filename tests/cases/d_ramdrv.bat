REM Driver: RAMDRIVE.SYS 64 KB becomes drive C:, copy a file in and compare it
REM @expect ^Volume MS-RAMDRIVE created
REM @expect 62,464 bytes total disk space
REM @expect ^FC: no differences encountered$
REM @expect ^T +BAT +[0-9]
CHKDSK C:
IF ERRORLEVEL 1 ECHO FAILED CHKDSK RAM drive
COPY A:\AUTOEXEC.BAT C:\T.BAT
IF NOT EXIST C:\T.BAT ECHO FAILED RAM drive copy
FC /B A:\AUTOEXEC.BAT C:\T.BAT
IF ERRORLEVEL 1 ECHO FAILED RAM drive contents
DIR C:
