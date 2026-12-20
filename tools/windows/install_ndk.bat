@echo off
rem Kisaan AI - install the Android NDK 28.2 that Flutter needs.
rem Google's new tool splits "ndk;28.2..." at the semicolon when called through
rem sdkmanager, so here we call it directly with the name in quotes.
rem Everything is written to ndk_log.txt so Claude can read it.
rem Runs from the project folder (two levels above this script).
cd /d "%~dp0..\.."
set SDK=%LOCALAPPDATA%\Android\sdk
echo === installed NDK folders === > ndk_log.txt
dir /b "%SDK%\ndk" >> ndk_log.txt 2>&1
echo === tools found === >> ndk_log.txt
dir /s /b "%SDK%\cmdline-tools\*.bat" >> ndk_log.txt 2>&1
dir /s /b "%SDK%\cmdline-tools\*android*" >> ndk_log.txt 2>&1
set ANDROIDCLI=
for /f "delims=" %%i in ('dir /s /b "%SDK%\cmdline-tools\android.bat" 2^>nul') do set ANDROIDCLI=%%i
if "%ANDROIDCLI%"=="" for /f "delims=" %%i in ('dir /s /b "%SDK%\cmdline-tools\android.exe" 2^>nul') do set ANDROIDCLI=%%i
echo android tool: %ANDROIDCLI% >> ndk_log.txt
echo === android sdk help === >> ndk_log.txt
call "%ANDROIDCLI%" sdk --help >> ndk_log.txt 2>&1
echo === try 1: quoted name === >> ndk_log.txt
call "%ANDROIDCLI%" sdk install "ndk;28.2.13676358" >> ndk_log.txt 2>&1
if exist "%SDK%\ndk\28.2.13676358\source.properties" goto ok
echo === try 2: slash name === >> ndk_log.txt
call "%ANDROIDCLI%" sdk install ndk/28.2.13676358 >> ndk_log.txt 2>&1
if exist "%SDK%\ndk\28.2.13676358\source.properties" goto ok
echo === try 3: old sdkmanager with escaped name === >> ndk_log.txt
for /f "delims=" %%i in ('dir /s /b "%SDK%\cmdline-tools\sdkmanager.bat" 2^>nul') do set SDKMAN=%%i
(echo y) | call "%SDKMAN%" "ndk;28.2.13676358" >> ndk_log.txt 2>&1
if exist "%SDK%\ndk\28.2.13676358\source.properties" goto ok
echo === NDK NOT INSTALLED === >> ndk_log.txt
goto end
:ok
echo === NDK 28.2 INSTALLED OK === >> ndk_log.txt
:end
dir /b "%SDK%\ndk" >> ndk_log.txt 2>&1
echo === done === >> ndk_log.txt
