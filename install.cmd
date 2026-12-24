@echo off
chcp 65001 >nul
setlocal EnableExtensions DisableDelayedExpansion
set "GAME_DIR=%REXIUXIAN_GAME_DIR%"
if defined GAME_DIR goto :have_dir
set "DEFAULT_DIR=C:\Program Files (x86)\Steam\steamapps\common\轮回修仙录"
if exist "%DEFAULT_DIR%\BepInEx\plugins" (
    set "GAME_DIR=%DEFAULT_DIR%"
) else (
    echo [안내] 기본 Steam 경로에서 윤회수선전을 찾지 못했습니다.
    set /p "GAME_DIR=게임 설치 폴더 경로를 입력하세요 (예: D:\SteamLibrary\steamapps\common\轮回修仙录): "
)
:have_dir
if not defined GAME_DIR goto :fail
set "GAME_DIR=%GAME_DIR:"=%"
if not defined GAME_DIR goto :fail
if not exist "%GAME_DIR%\." goto :fail
if not exist "%GAME_DIR%\BepInEx\plugins\." goto :fail
set "TARGET=%GAME_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch"
set "SOURCE=%~dp0ReXiuxianKoreanPatch"
set "HELPER=%~dp0install-stage.ps1"
set "WORK=%GAME_DIR%\BepInEx\ReXiuxian-install-%RANDOM%-%RANDOM%"
set "STAGE=%WORK%\new"
set "BACKUP_DIR=%GAME_DIR%\BepInEx\ReXiuxian-backup"
set "BACKUP=%BACKUP_DIR%\previous"
if not exist "%HELPER%" goto :fail
if exist "%WORK%" goto :fail
mkdir "%WORK%"
if errorlevel 1 goto :fail
echo [설치] 임시 폴더에 복사 중...
xcopy /E /I /H /Y /V "%SOURCE%" "%STAGE%" >nul
if errorlevel 1 goto :fail

rem Validate the payload, move the live plugin aside, install and clean up.
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%HELPER%"
if errorlevel 1 goto :fail
pause
exit /b 0

:fail
echo [오류] 설치 실패: 게임 경로, 배포 파일, 권한, 게임 실행 여부를 확인하세요.
pause
exit /b 1
