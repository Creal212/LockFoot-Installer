@echo off
setlocal enabledelayedexpansion

set "SRC_DIR=%~dp0"
set "INSTALL_ROOT=%LOCALAPPDATA%\LockFoot"
set "BIN_DIR=%INSTALL_ROOT%\bin"
set "DOCS_DIR=%INSTALL_ROOT%\docs"
set "VAULT_DIR=%INSTALL_ROOT%\vault"

echo ============================================================================
echo LockFoot Sovereign PQC Offline Workstation Installer
echo ============================================================================
echo.

if not exist "%SRC_DIR%spqc.exe" (
    echo Error: spqc.exe was not found next to install-lockfoot.cmd.
    echo Extract the complete LockFoot release archive before running this installer.
    exit /b 1
)

echo [1/4] Creating local user installation folders in "%INSTALL_ROOT%" ...
mkdir "%BIN_DIR%" 2>nul
mkdir "%DOCS_DIR%" 2>nul
mkdir "%VAULT_DIR%" 2>nul

echo [2/4] Copying standalone spqc.exe binary and specifications ...
copy /y "%SRC_DIR%spqc.exe" "%BIN_DIR%\spqc.exe" >nul
if errorlevel 1 (
    echo Error: Failed to copy spqc.exe into "%BIN_DIR%".
    exit /b 1
)
if exist "%SRC_DIR%ENVELOPE_SPEC.md" copy /y "%SRC_DIR%ENVELOPE_SPEC.md" "%DOCS_DIR%\ENVELOPE_SPEC.md" >nul
if exist "%SRC_DIR%COMPLIANCE_MAPPING.md" copy /y "%SRC_DIR%COMPLIANCE_MAPPING.md" "%DOCS_DIR%\COMPLIANCE_MAPPING.md" >nul
if exist "%SRC_DIR%SHA384SUMS.txt" copy /y "%SRC_DIR%SHA384SUMS.txt" "%INSTALL_ROOT%\SHA384SUMS.txt" >nul
if exist "%SRC_DIR%uninstall-lockfoot.cmd" copy /y "%SRC_DIR%uninstall-lockfoot.cmd" "%INSTALL_ROOT%\uninstall-lockfoot.cmd" >nul

echo [3/4] Running hardware VirtualLock and FIPS 203/204 diagnostic self test ...
"%BIN_DIR%\spqc.exe" selftest
if errorlevel 1 (
    echo Error: Target machine failed the LockFoot cryptographic self test.
    exit /b 1
)

echo [4/4] Creating local 127.0.0.1 Sovereign Console launchers ...
set "LAUNCHER=%INSTALL_ROOT%\LockFoot Console.cmd"
(
    echo @echo off
    echo setlocal
    echo echo Starting LockFoot Sovereign PQC Console on http://127.0.0.1:7878 ...
    echo start "" "http://127.0.0.1:7878"
    echo "%%LOCALAPPDATA%%\LockFoot\bin\spqc.exe" ui --vault "%%LOCALAPPDATA%%\LockFoot\vault" --port 7878
) > "%LAUNCHER%"

if exist "%USERPROFILE%\Desktop" (
    copy /y "%LAUNCHER%" "%USERPROFILE%\Desktop\LockFoot Console.cmd" >nul
)

echo.
echo Installation complete.
echo Binary   : %BIN_DIR%\spqc.exe
echo Vault    : %VAULT_DIR%
echo Launcher : %LAUNCHER%
echo Run "LockFoot Console.cmd" on your Desktop to open http://127.0.0.1:7878.
endlocal
