@echo off
if "%XCOM2SDKPATH%" == "" (echo Set XCOM2SDKPATH to the XCOM 2 WOTC SDK folder & exit /b 1)
if "%XCOM2GAMEPATH%" == "" (echo Set XCOM2GAMEPATH to the XCom2-WarOfTheChosen folder & exit /b 1)
rem The trailing backslash after %~dp0 is important, otherwise PowerShell thinks the " is being escaped!
powershell.exe -NonInteractive -ExecutionPolicy Unrestricted -file "%~dp0.scripts\build-lwotc.ps1" -srcDirectory "%~dp0\" -sdkPath "%XCOM2SDKPATH%" -gamePath "%XCOM2GAMEPATH%" -config default %*
