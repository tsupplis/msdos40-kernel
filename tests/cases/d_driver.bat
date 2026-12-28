REM DRIVER.SYS aliases on B:; DRVPARMS selects E: before reading the same disk.
REM @seconds 30
MEM /DEBUG
echo ALIAS-CONTENT>B:\MARKER.TXT
if not exist A:\DRVPARMS.COM goto failed
A:\DRVPARMS.COM
if errorlevel 1 goto failed
find "ALIAS-CONTENT" E:\MARKER.TXT
if errorlevel 1 goto readfail
echo PASS DRIVER.SYS device parameters and alias read
goto done
:failed
echo FAILED DRIVER.SYS device parameters
goto done
:readfail
echo FAILED DRIVER.SYS alias read
:done
