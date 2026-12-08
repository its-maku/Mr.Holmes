
@ECHO OFF
SETLOCAL

:: ORIGINAL CREATOR: Luca Garofalo (Lucksi)
:: AUTHOR: Luca Garofalo (Lucksi)
:: Copyright (C) 2021-2023 Lucksi
:: License: GNU General Public License v3.0

TITLE Mr.Holmes - Requirements Installer

:: Get the project root directory
SET "ROOT=%~dp0.."
FOR %%I IN ("%ROOT%") DO SET "ROOT=%%~fI"

ECHO.
ECHO ========================================
ECHO       MR.HOLMES REQUIREMENTS
ECHO ========================================
ECHO.

:: Check Python launcher
WHERE py >NUL 2>NUL

IF %ERRORLEVEL% EQU 0 (
    SET "PYTHON=py -3"
) ELSE (
    WHERE python >NUL 2>NUL

    IF ERRORLEVEL 1 (
        ECHO ERROR: Python was not found.
        ECHO Please install Python 3 and try again.
        PAUSE
        EXIT /B 1
    )

    SET "PYTHON=python"
)

:: Check requirements.txt
IF NOT EXIST "%ROOT%\requirements.txt" (
    ECHO ERROR: requirements.txt was not found.
    PAUSE
    EXIT /B 1
)

:: Install requirements
ECHO Installing Python requirements...
%PYTHON% -m pip install --upgrade pip

IF ERRORLEVEL 1 (
    ECHO ERROR: Could not update pip.
    PAUSE
    EXIT /B 1
)

%PYTHON% -m pip install -r "%ROOT%\requirements.txt"

IF ERRORLEVEL 1 (
    ECHO ERROR: Requirements installation failed.
    PAUSE
    EXIT /B 1
)

:: Create required directories
IF NOT EXIST "%ROOT%\Configuration" MKDIR "%ROOT%\Configuration"
IF NOT EXIST "%ROOT%\Display" MKDIR "%ROOT%\Display"

:: Save project path
> "%ROOT%\Display\Display.txt" ECHO Desktop

ECHO.
ECHO Requirements installed successfully.
ECHO.

PAUSE
ENDLOCAL
EXIT /B 0
