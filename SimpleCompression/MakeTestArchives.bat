@echo off
setlocal EnableExtensions
title FAExtract - SimpleCompression test archives

rem ---------------------------------------------------------------------------
rem Paths. Put arc.exe and srep64.exe into the Tools folder.
rem unarc.exe is optional and is used to test/list the created archives.
rem ---------------------------------------------------------------------------
set "ROOT=%~dp0"
set "INPUT=%ROOT%_TestInput"
set "OUTPUT=%ROOT%Output"
set "TOOLS=%ROOT%Tools"
set "ARC=%TOOLS%\arc.exe"
set "SREP=%TOOLS%\srep64.exe"
set "UNARC="
set "ARCINI=%ROOT%arc.ini"

if not exist "%TOOLS%" mkdir "%TOOLS%"
if not exist "%OUTPUT%" mkdir "%OUTPUT%"

rem Rebuild only this script-owned test folder, leaving any user Input folder untouched.
if exist "%INPUT%" rmdir /s /q "%INPUT%"
if exist "%INPUT%" (
  echo [ERROR] Could not recreate the test input folder:
  echo   "%INPUT%"
  goto :finish_error
)
mkdir "%INPUT%"
if errorlevel 1 goto :finish_error

if not exist "%ARC%" (
  where arc.exe >nul 2>nul
  if errorlevel 1 (
    echo [ERROR] arc.exe was not found.
    echo Put FreeArc-C arc.exe into:
    echo   "%TOOLS%"
    echo Or add its directory to PATH.
    goto :finish_error
  )
  set "ARC=arc.exe"
)

if exist "%TOOLS%\unarc.exe" set "UNARC=%TOOLS%\unarc.exe"
if not defined UNARC (
  where unarc.exe >nul 2>nul
  if not errorlevel 1 set "UNARC=unarc.exe"
)

if not exist "%ARCINI%" (
  echo [ERROR] arc.ini not found:
  echo   "%ARCINI%"
  goto :finish_error
)

rem Make SREP visible to arc.exe and unarc.exe.
set "PATH=%TOOLS%;%PATH%"

call :PrepareTestData
if errorlevel 1 goto :finish_error

:menu
cls
echo ============================================================
echo                  FAExtract - SimpleCompression
echo ============================================================
echo.
echo Input : "%INPUT%"
echo Output: "%OUTPUT%"
echo.
echo [1] Create all test archives
echo [2] data1.arc - without SREP
echo [3] data2.arc - with SREP + LZMA
echo [4] data3.arc - folder path test: data\lang\eng
echo [5] Exit
echo.
set "CHOICE="
set /p "CHOICE=Select: "

if "%CHOICE%"=="1" goto :all
if "%CHOICE%"=="2" goto :plain
if "%CHOICE%"=="3" goto :srep
if "%CHOICE%"=="4" goto :folder
if "%CHOICE%"=="5" exit /b 0
goto :menu

:all
call :CreatePlain
if errorlevel 1 goto :operation_error
call :CreateSrep
if errorlevel 1 goto :operation_error
call :CreateFolder
if errorlevel 1 goto :operation_error
goto :success

:plain
call :CreatePlain
if errorlevel 1 goto :operation_error
goto :success

:srep
call :CreateSrep
if errorlevel 1 goto :operation_error
goto :success

:folder
call :CreateFolder
if errorlevel 1 goto :operation_error
goto :success

:CreatePlain
echo.
echo [1/1] Creating data1.arc without SREP...
if exist "%OUTPUT%\data1.arc" del /f /q "%OUTPUT%\data1.arc" >nul
if exist "%OUTPUT%\data1.arc" exit /b 1
set "FAILED_STAGE=data1.arc creation"
pushd "%INPUT%" || exit /b 1
"%ARC%" a --config "%ARCINI%" --logfile="%OUTPUT%\data1.log" -r -ed -m5 "%OUTPUT%\data1.arc" "*"
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" exit /b %RC%
set "FAILED_STAGE=data1.arc verification"
call :VerifyArchive "%OUTPUT%\data1.arc"
if errorlevel 1 exit /b 1
echo Created: "%OUTPUT%\data1.arc"
exit /b 0

:CreateSrep
if not exist "%SREP%" (
  echo.
  echo [ERROR] srep64.exe was not found:
  echo   "%SREP%"
  echo Put the 64-bit SREP executable into the Tools folder.
  exit /b 1
)
echo.
echo [1/1] Creating data2.arc with SREP + LZMA...
if exist "%OUTPUT%\data2.arc" del /f /q "%OUTPUT%\data2.arc" >nul
if exist "%OUTPUT%\data2.arc" exit /b 1
set "FAILED_STAGE=data2.arc creation (SREP + LZMA)"
pushd "%INPUT%" || exit /b 1
"%ARC%" a --config "%ARCINI%" --logfile="%OUTPUT%\data2.log" -r -ed -m srep+lzma "%OUTPUT%\data2.arc" "*"
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" exit /b %RC%
set "FAILED_STAGE=data2.arc verification"
call :VerifyArchive "%OUTPUT%\data2.arc"
if errorlevel 1 exit /b 1
echo Created: "%OUTPUT%\data2.arc"
exit /b 0

:CreateFolder
echo.
echo [1/1] Creating data3.arc with the archive path data\lang\eng...
if exist "%OUTPUT%\data3.arc" del /f /q "%OUTPUT%\data3.arc" >nul
if exist "%OUTPUT%\data3.arc" exit /b 1
set "FAILED_STAGE=data3.arc creation"
pushd "%INPUT%" || exit /b 1
"%ARC%" a --config "%ARCINI%" --logfile="%OUTPUT%\data3.log" -r -ed -m5 "%OUTPUT%\data3.arc" "data"
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" exit /b %RC%
set "FAILED_STAGE=data3.arc verification"
call :VerifyArchive "%OUTPUT%\data3.arc"
if errorlevel 1 exit /b 1
echo.
echo Expected archive paths for AddArchiveFolder:
echo   data\lang\eng\messages.ini
echo   data\lang\eng\subfolder\help.txt
echo   data\lang\rus\messages.ini
echo.
echo Use:
echo   Extractor.AddArchiveFolder(ArchiveName, Password, 'data\lang\eng')
echo Created: "%OUTPUT%\data3.arc"
exit /b 0

:VerifyArchive
if not defined UNARC (
  echo [INFO] unarc.exe was not found. Archive test/list was skipped.
  exit /b 0
)
echo.
echo Testing archive integrity: "%~1"
"%UNARC%" t --config "%ARCINI%" "%~1"
if errorlevel 1 exit /b 1
echo.
echo Archive contents:
"%UNARC%" l --config "%ARCINI%" "%~1"
if errorlevel 1 exit /b 1
exit /b 0

:PrepareTestData
if not exist "%INPUT%\data\lang\eng\subfolder" mkdir "%INPUT%\data\lang\eng\subfolder"
if not exist "%INPUT%\data\lang\rus" mkdir "%INPUT%\data\lang\rus"
if not exist "%INPUT%\common" mkdir "%INPUT%\common"

if not exist "%INPUT%\root.txt" (
  >"%INPUT%\root.txt" echo FAExtract SimpleCompression test payload.
)
if not exist "%INPUT%\data\lang\eng\messages.ini" (
  >"%INPUT%\data\lang\eng\messages.ini" echo [Messages]
  >>"%INPUT%\data\lang\eng\messages.ini" echo Welcome=Welcome
  >>"%INPUT%\data\lang\eng\messages.ini" echo Exit=Exit
)
if not exist "%INPUT%\data\lang\eng\subfolder\help.txt" (
  >"%INPUT%\data\lang\eng\subfolder\help.txt" echo English help file for AddArchiveFolder test.
)
if not exist "%INPUT%\data\lang\rus\messages.ini" (
  >"%INPUT%\data\lang\rus\messages.ini" echo [Messages]
  >>"%INPUT%\data\lang\rus\messages.ini" echo Welcome=Добро пожаловать
  >>"%INPUT%\data\lang\rus\messages.ini" echo Exit=Выход
)
if not exist "%INPUT%\common\repeated.txt" (
  for /L %%N in (1,1,1500) do >>"%INPUT%\common\repeated.txt" echo Repeated test data line for SREP compression.
)
exit /b 0

:success
echo.
echo ============================================================
echo Archive creation completed.
echo Files are in: "%OUTPUT%"
echo ============================================================
echo.
pause
goto :menu

:operation_error
echo.
echo [ERROR] Failed stage: %FAILED_STAGE%
echo Check the command output above and these FreeArc logs if present:
echo   "%OUTPUT%\data1.log"
echo   "%OUTPUT%\data2.log"
echo   "%OUTPUT%\data3.log"
echo.
pause
goto :menu

:finish_error
echo.
pause
exit /b 1
