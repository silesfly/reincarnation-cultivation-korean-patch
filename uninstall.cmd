@echo off
chcp 65001 >nul
setlocal
set "DEFAULT_DIR=C:\Program Files (x86)\Steam\steamapps\common\轮回修仙录"
if exist "%DEFAULT_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch" (
    set "GAME_DIR=%DEFAULT_DIR%"
) else (
    set /p "GAME_DIR=게임 설치 폴더 경로를 입력하세요: "
)
if exist "%GAME_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch" (
    rmdir /s /q "%GAME_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch"
    echo [완료] 한국어 패치 폴더를 제거했습니다.
) else (
    echo [안내] 설치된 한국어 패치를 찾지 못했습니다.
)
if exist "%GAME_DIR%\BepInEx\config\com.hyupwiki.rexiuxian.koreanpatch.cfg" (
    del /q "%GAME_DIR%\BepInEx\config\com.hyupwiki.rexiuxian.koreanpatch.cfg"
)
pause
