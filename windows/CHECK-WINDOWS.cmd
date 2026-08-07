@echo off
setlocal
title Water Reminder - Windows Check

echo ========================================
echo WATER REMINDER - WINDOWS CHECK
echo ========================================
echo.
echo Windows information:
powershell.exe -NoProfile -Command "$os = Get-CimInstance Win32_OperatingSystem; Write-Output ('Name: ' + $os.Caption); Write-Output ('Version: ' + $os.Version); Write-Output ('Build: ' + $os.BuildNumber); Write-Output ('Architecture: ' + $os.OSArchitecture)"
if errorlevel 1 goto basic_windows_info
goto dotnet_check

:basic_windows_info
ver
echo Architecture: %PROCESSOR_ARCHITECTURE%

:dotnet_check
echo.
echo .NET SDK information:
where dotnet.exe >nul 2>nul
if errorlevel 1 goto no_dotnet
set "SDK_FOUND="
for /f "delims=" %%S in ('dotnet --list-sdks 2^>nul') do (
  echo %%S
  set "SDK_FOUND=1"
)
if not defined SDK_FOUND goto no_sdk
goto finished

:no_sdk
echo dotnet.exe was found, but NO SDK is installed.
goto finished

:no_dotnet
echo dotnet.exe was NOT FOUND.

:finished
echo.
echo This check did not install or change anything.
echo Please send a screenshot of this complete window.
echo.
pause
exit /b 0
