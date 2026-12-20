@echo off
rem Kisaan AI - step 1: accept licences, check Flutter, check the code, find the phone.
rem Everything is written to step1_log.txt so Claude can read it.
rem Runs from the project folder (two levels above this script).
cd /d "%~dp0..\.."
echo === licenses === > step1_log.txt
(for /l %%i in (1,1,12) do @echo y) | call flutter doctor --android-licenses >> step1_log.txt 2>&1
echo === doctor === >> step1_log.txt
call flutter doctor >> step1_log.txt 2>&1
echo === packages === >> step1_log.txt
call flutter pub get >> step1_log.txt 2>&1
echo === code check === >> step1_log.txt
call flutter analyze lib >> step1_log.txt 2>&1
echo === devices === >> step1_log.txt
call flutter devices >> step1_log.txt 2>&1
echo === done === >> step1_log.txt
