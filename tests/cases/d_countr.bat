REM Driver: COUNTRY.SYS with country 049 changes the date and time format
REM @expect ^Current date is .* [0-9]{2}[.][0-9]{2}[.][0-9]{4}$
REM @expect Enter new date [(]dd[.]mm[.]yyyy[)]
REM @expect ^CONFIG +SYS +[0-9]+ +[0-9]{2}[.][0-9]{2}[.][0-9]{4} +[0-9]+[.][0-9]{2}
DATE < A:\CR.TXT
DIR A:\CONFIG.SYS
