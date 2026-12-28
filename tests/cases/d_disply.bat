REM Driver: DISPLAY.SYS with EGA.CPI, code page 437 prepared and selected
REM @expect ^MODE prepare code page function completed$
REM @expect ^MODE select code page function completed$
REM @expect ^Active code page for device CON is 437$
REM @expect ^Prepared code pages:
REM @expect ^ +code page 437$
REM @expect ^Active code page: 437$
MODE CON CP PREP=((437) A:\EGA.CPI)
MODE CON CP SEL=437
MODE CON CP /STATUS
CHCP
