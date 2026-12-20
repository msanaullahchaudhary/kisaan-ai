@echo off
rem Kisaan AI - step 2: get packages, check the code, build the Android install file (APK).
rem If a phone is plugged in with USB debugging on, it is also installed on it.
rem Everything is written to step2_log.txt so Claude can read it.
rem Runs from the project folder (two levels above this script).
cd /d "%~dp0..\.."
echo === packages === > step2_log.txt
call flutter pub get >> step2_log.txt 2>&1
echo === code check === >> step2_log.txt
call flutter analyze lib >> step2_log.txt 2>&1
echo === build apk === >> step2_log.txt
call flutter build apk --release >> step2_log.txt 2>&1
if not exist build\app\outputs\flutter-apk\app-release.apk (
  echo === BUILD FAILED === >> step2_log.txt
  goto end
)
copy /y build\app\outputs\flutter-apk\app-release.apk "%USERPROFILE%\Downloads\FYP Documents\Kisaan_AI.apk" >> step2_log.txt
echo === apk copied to Downloads\FYP Documents\Kisaan_AI.apk === >> step2_log.txt
echo === install on phone (only if one is plugged in) === >> step2_log.txt
call flutter install --release >> step2_log.txt 2>&1
:end
echo === done === >> step2_log.txt
