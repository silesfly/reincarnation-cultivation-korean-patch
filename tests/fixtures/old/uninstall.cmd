@echo off
chcp 65001 >nul
setlocal EnableExtensions DisableDelayedExpansion
set "GAME_DIR=%REXIUXIAN_GAME_DIR%"
if defined GAME_DIR goto :have_dir
set "DEFAULT_DIR=C:\Program Files (x86)\Steam\steamapps\common\轮回修仙录"
if exist "%DEFAULT_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch" (
    set "GAME_DIR=%DEFAULT_DIR%"
) else (
    set /p "GAME_DIR=게임 설치 폴더 경로를 입력하세요: "
)
:have_dir
if not defined GAME_DIR goto :fail
set "GAME_DIR=%GAME_DIR:"=%"
if not defined GAME_DIR goto :fail
if not exist "%GAME_DIR%\." goto :fail
if not exist "%GAME_DIR%\BepInEx\plugins\." goto :fail
set "TARGET=%GAME_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch"
set "HELPER=%~dp0uninstall-stage.ps1"
set "BACKUP_DIR=%GAME_DIR%\BepInEx\ReXiuxian-backup"
set "BACKUP=%BACKUP_DIR%\previous"
set "CFG=%GAME_DIR%\BepInEx\config\com.hyupwiki.rexiuxian.koreanpatch.cfg"
if not exist "%HELPER%" goto :fail

"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%HELPER%"
if errorlevel 1 goto :fail
pause
exit /b 0

:fail
echo [오류] 제거 실패: 게임 경로와 파일, 쓰기 권한, 게임 실행 여부를 확인하세요.
pause
exit /b 1
