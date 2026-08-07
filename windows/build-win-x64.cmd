@echo off
setlocal
title Water Reminder - Windows x64 Build

where dotnet.exe >nul 2>nul
if errorlevel 1 goto missing_dotnet

dotnet --list-sdks | findstr /r /b "10\." >nul
if errorlevel 1 goto wrong_sdk

set "PROJECT=%~dp0src\WaterReminder.Windows\WaterReminder.Windows.csproj"
set "OUTPUT=%~dp0artifacts\win-x64"

echo BUILD STARTED: Creating the Windows x64 test app...
echo.
dotnet publish "%PROJECT%" --configuration Release --runtime win-x64 --self-contained true --output "%OUTPUT%" /p:PublishSingleFile=true /p:IncludeNativeLibrariesForSelfExtract=true /p:EnableCompressionInSingleFile=true
if errorlevel 1 goto build_failed

if not exist "%OUTPUT%\WaterReminder.exe" goto output_missing

echo.
echo BUILD SUCCEEDED.
echo App file: %OUTPUT%\WaterReminder.exe
echo The output folder will open now. Double-click WaterReminder.exe to test it.
start "" explorer.exe "%OUTPUT%"
echo.
pause
exit /b 0

:missing_dotnet
echo BUILD STOPPED: Microsoft .NET 10 SDK is NOT installed.
echo WaterReminder.exe was NOT created.
echo Run CHECK-WINDOWS.cmd and send a screenshot of its result.
echo Nothing was installed or changed.
echo.
pause
exit /b 10

:wrong_sdk
echo BUILD STOPPED: Microsoft .NET is installed, but the .NET 10 SDK is missing.
echo Installed SDKs:
dotnet --list-sdks
echo.
echo Run CHECK-WINDOWS.cmd and send a screenshot of its result.
echo Nothing was installed or changed.
echo.
pause
exit /b 11

:build_failed
echo.
echo BUILD FAILED: WaterReminder.exe was NOT created.
echo Send a screenshot showing the error messages above.
echo.
pause
exit /b 20

:output_missing
echo.
echo BUILD FAILED: The build ended without WaterReminder.exe.
echo Expected file: %OUTPUT%\WaterReminder.exe
echo Send a screenshot of this window.
echo.
pause
exit /b 21
