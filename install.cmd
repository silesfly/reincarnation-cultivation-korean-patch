@echo off
chcp 65001 >nul
setlocal
set "DEFAULT_DIR=C:\Program Files (x86)\Steam\steamapps\common\轮回修仙录"
if exist "%DEFAULT_DIR%\BepInEx\plugins" (
    set "GAME_DIR=%DEFAULT_DIR%"
) else (
    echo [안내] 기본 Steam 경로에서 윤회수선전을 찾지 못했습니다.
    set /p "GAME_DIR=게임 설치 폴더 경로를 입력하세요 (예: D:\SteamLibrary\steamapps\common\轮回修仙录): "
)
if not exist "%GAME_DIR%\BepInEx\plugins" (
    echo [오류] "%GAME_DIR%\BepInEx\plugins" 폴더를 찾을 수 없습니다.
    pause
    exit /b 1
)
echo [설치] ReXiuxianKoreanPatch 복사 중...
if exist "%GAME_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch\textures" rmdir /s /q "%GAME_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch\textures"
xcopy /E /I /Y "%~dp0ReXiuxianKoreanPatch" "%GAME_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch" >nul
echo [완료] 윤회수선전 한국어 패치 v1.1.0 설치가 완료되었습니다.
pause
