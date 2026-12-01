REM Oversized expansions must not disturb the stack or skip the next line.
set piece=1234567890123456789012345678901234567890123456789012345678901234567890
rem %piece%%piece%
set matched=ok
if not "%matched%"=="ok" echo FAILED environment expansion overflow
rem 1234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678%abcdef
set unmatched=ok
if not "%unmatched%"=="ok" echo FAILED unmatched percent overflow
