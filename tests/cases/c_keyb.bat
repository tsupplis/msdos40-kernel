REM Command: KEYB (install a French layout, then back to US)
REM @expect ^KEYB has not been installed$
REM @expect ^Current keyboard code: FR +code page: 437$
REM @expect ^Current keyboard code: US +code page: 437$
ECHO == keyb
KEYB
KEYB FR,,A:\KEYBOARD.SYS
KEYB
KEYB US,,A:\KEYBOARD.SYS
KEYB
