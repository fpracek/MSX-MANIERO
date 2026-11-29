@echo off
:: ____________________________________________________________________________
::  IL MANIERO - Creator: compilazione
::  Richiede Visual Studio 2019/2022 (o i Build Tools) con .NET Framework 4.7.2.
::  Uscita: bin\Release\Creator.exe
:: ____________________________________________________________________________
setlocal
set VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe
set MSBUILD=

if exist "%VSWHERE%" (
	for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.Component.MSBuild -find MSBuild\**\Bin\MSBuild.exe`) do set MSBUILD=%%i
)
if "%MSBUILD%"=="" (
	echo MSBuild non trovato: installa Visual Studio o i Build Tools.
	exit /b 1
)

"%MSBUILD%" "%~dp0Creator.csproj" /p:Configuration=Release /v:minimal /nologo || exit /b 1
echo.
echo ---- Creato: %~dp0bin\Release\Creator.exe
exit /b 0
