@echo off
rem ================================================================
rem  Copy MyTranslate subtitle scripts into PotPlayer Translate dir
rem  NOTE: keep this file ASCII-only (cmd mis-parses UTF-8 Chinese)
rem ================================================================
setlocal EnableExtensions
set "script_dir=%~dp0"

rem ---- resolve program-dir vars first: %ProgramFiles(x86)% contains ')' ----
set "pf64=%ProgramFiles%"
if defined ProgramW6432 set "pf64=%ProgramW6432%"
set "pf86=%ProgramFiles(x86)%"

rem ---- admin check (fltmc as fallback so a disabled Server svc is fine) ----
net session >nul 2>&1
if not errorlevel 1 goto :elevated
fltmc >nul 2>&1
if not errorlevel 1 goto :elevated

echo [INFO] Administrator rights required, elevating...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
if errorlevel 1 (
    echo [FAIL] Elevation cancelled or failed.
    pause
)
exit /b

:elevated
echo [INFO] Script dir : "%script_dir%"

rem ---- locate PotPlayer (64-bit / 32-bit / portable) ----
set "pp_root="
call :find_potplayer "%pf64%\DAUM\PotPlayer"
call :find_potplayer "%pf86%\DAUM\PotPlayer"
call :find_potplayer "C:\Program Files\DAUM\PotPlayer"

if not defined pp_root (
    echo [FAIL] PotPlayer not found. Tried:
    echo        "%pf64%\DAUM\PotPlayer"
    echo        "%pf86%\DAUM\PotPlayer"
    pause
    exit /b 1
)

set "target_dir=%pp_root%\Extension\Subtitle\Translate"
echo [INFO] Target dir : "%target_dir%"

if not exist "%target_dir%" (
    mkdir "%target_dir%"
    if not exist "%target_dir%" (
        echo [FAIL] Cannot create target dir. Run as administrator.
        pause
        exit /b 1
    )
)

rem ---- copy + verify ----
set "fail=0"
call :copyone "SubtitleTranslate - MyTranslate.as"
call :copyone "SubtitleTranslate - MyTranslate.ico"
call :copyone "SubtitleTranslate - bing.as"
echo.

if "%fail%"=="0" (
    echo [DONE] All files copied and verified.
) else (
    echo [DONE] Finished with errors, see messages above.
)

rem ---- PotPlayer reloads scripts only at startup ----
set "pp_running="
tasklist /fi "imagename eq PotPlayerMini64.exe" 2>nul | find /i "PotPlayerMini64.exe" >nul && set "pp_running=1"
tasklist /fi "imagename eq PotPlayerMini.exe" 2>nul | find /i "PotPlayerMini.exe" >nul && set "pp_running=1"
if defined pp_running (
    echo [WARN] PotPlayer is running. Scripts load only at startup -
    echo        close PotPlayer completely and reopen it to see MyTranslate.
)

echo.
pause
exit /b 0

rem ---------- sub: find PotPlayer root ----------
:find_potplayer
if defined pp_root goto :eof
if exist "%~1\Extension\Subtitle\Translate" set "pp_root=%~1"
if not defined pp_root if exist "%~1\PotPlayerMini64.exe" set "pp_root=%~1"
if not defined pp_root if exist "%~1\PotPlayerMini.exe" set "pp_root=%~1"
goto :eof

rem ---------- sub: copy one file, then verify content ----------
:copyone
set "src=%script_dir%%~1"
set "dst=%target_dir%\%~1"
if not exist "%src%" (
    echo   [MISS] %~1  -- source not found
    set "fail=1"
    goto :eof
)
copy /y "%src%" "%dst%" >nul 2>&1
if errorlevel 1 (
    echo   [FAIL] %~1  -- copy denied ^(locked or no permission^)
    set "fail=1"
    goto :eof
)
fc /b "%src%" "%dst%" >nul 2>&1
if errorlevel 1 (
    echo   [FAIL] %~1  -- content mismatch after copy
    set "fail=1"
) else (
    echo   [ OK ] %~1
)
goto :eof
