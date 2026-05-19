@echo off
REM ============================================================
REM Prerequisite Status Check - Batch Script
REM Output: C:\shared_files\prereq_status.json
REM ============================================================

setlocal EnableDelayedExpansion

set "outputFile=C:\shared_files\prereq_status.json"
set "outputDir=C:\shared_files"

REM Ensure output directory exists
if not exist "%outputDir%" (
    mkdir "%outputDir%" 2>nul
)

echo Starting prerequisite checks...

REM Start JSON array (overwrite file)
> "%outputFile%" echo [

set "first=1"

REM ========== 1. WMI Service Running ==========
set "status=not available"
sc query winmgmt 2>nul | findstr /I /C:"RUNNING" >nul && set "status=available"
call :AddResult "WMI Service Running" "!status!"

REM ========== 2. WMI Startup Type Automatic ==========
set "status=not available"
sc qc winmgmt 2>nul | findstr /I /C:"AUTO_START" >nul && set "status=available"
call :AddResult "WMI Startup Automatic" "!status!"

REM ========== 3. Firewall - WMI Rule ==========
set "status=not available"
for /f "tokens=1,* delims=:" %%a in ('netsh advfirewall firewall show rule group^="Windows Management Instrumentation (WMI)" 2^>nul ^| findstr /I /C:"Enabled"') do (
    echo %%b | findstr /I /C:"Yes" >nul && set "status=available"
)
call :AddResult "Firewall WMI Rule" "!status!"

REM ========== 4. Firewall - Remote Administration ==========
set "status=not available"
for /f "tokens=1,* delims=:" %%a in ('netsh advfirewall firewall show rule group^="Remote Administration" 2^>nul ^| findstr /I /C:"Enabled"') do (
    echo %%b | findstr /I /C:"Yes" >nul && set "status=available"
)
call :AddResult "Firewall Remote Administration" "!status!"

REM ========== 5. Firewall - DCOM-In Rule ==========
set "status=not available"
for /f "tokens=1,* delims=:" %%a in ('netsh advfirewall firewall show rule name^="COM+ Network Access (DCOM-In)" 2^>nul ^| findstr /I /C:"Enabled"') do (
    echo %%b | findstr /I /C:"Yes" >nul && set "status=available"
)
call :AddResult "Firewall DCOM-In Rule" "!status!"

REM ========== 6. DCOM Enabled (Registry) ==========
set "status=not available"
for /f "tokens=3" %%a in ('reg query "HKLM\Software\Microsoft\Ole" /v EnableDCOM 2^>nul ^| findstr /I "EnableDCOM"') do (
    if /I "%%a"=="Y" set "status=available"
)
call :AddResult "DCOM Enabled" "!status!"

REM ========== 7. Admin Privileges ==========
set "status=not available"
net session >nul 2>&1 && set "status=available"
call :AddResult "Admin Privileges" "!status!"

REM Close JSON array
>> "%outputFile%" echo.
>> "%outputFile%" echo ]

echo.
echo Prerequisite check completed.
echo Output stored in %outputFile%

endlocal
exit /b 0

REM ============================================================
REM Subroutine: AddResult
REM   %1 = package name
REM   %2 = status
REM ============================================================
:AddResult
if "!first!"=="1" (
    set "first=0"
    >> "%outputFile%" echo   { "package": "%~1", "status": "%~2" }
) else (
    >> "%outputFile%" echo   ,{ "package": "%~1", "status": "%~2" }
)
exit /b 0
