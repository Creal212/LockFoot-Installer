@echo off
setlocal

set "INSTALL_ROOT=%LOCALAPPDATA%\LockFoot"
set "BIN_DIR=%INSTALL_ROOT%\bin"
set "DOCS_DIR=%INSTALL_ROOT%\docs"

echo ============================================================================
echo LockFoot Sovereign PQC Workstation Uninstaller
echo ============================================================================
echo.

if exist "%USERPROFILE%\Desktop\LockFoot Console.cmd" (
    del /f /q "%USERPROFILE%\Desktop\LockFoot Console.cmd"
)
if exist "%INSTALL_ROOT%\LockFoot Console.cmd" (
    del /f /q "%INSTALL_ROOT%\LockFoot Console.cmd"
)
if exist "%BIN_DIR%" (
    rmdir /s /q "%BIN_DIR%"
)
if exist "%DOCS_DIR%" (
    rmdir /s /q "%DOCS_DIR%"
)

echo Removed LockFoot binaries and launchers.
echo Your encrypted vault directory at "%INSTALL_ROOT%\vault" was intentionally preserved.
echo Delete that folder manually only after confirming offline recovery sheets or custodian shares.
endlocal
