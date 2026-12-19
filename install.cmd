@echo off
chcp 65001 >nul
setlocal EnableExtensions DisableDelayedExpansion
set "GAME_DIR="
set "DEFAULT_DIR=C:\Program Files (x86)\Steam\steamapps\common\轮回修仙录"
if exist "%DEFAULT_DIR%\BepInEx\plugins" (
    set "GAME_DIR=%DEFAULT_DIR%"
) else (
    echo [안내] 기본 Steam 경로에서 윤회수선전을 찾지 못했습니다.
    set /p "GAME_DIR=게임 설치 폴더 경로를 입력하세요 (예: D:\SteamLibrary\steamapps\common\轮回修仙录): "
)
if not defined GAME_DIR goto :fail
set "GAME_DIR=%GAME_DIR:"=%"
if not defined GAME_DIR goto :fail
if not exist "%GAME_DIR%\." goto :fail
if not exist "%GAME_DIR%\BepInEx\plugins\." goto :fail
set "TARGET=%GAME_DIR%\BepInEx\plugins\ReXiuxianKoreanPatch"
set "SOURCE=%~dp0ReXiuxianKoreanPatch"
set "WORK=%GAME_DIR%\BepInEx\ReXiuxian-install-%RANDOM%-%RANDOM%"
set "STAGE=%WORK%\new"
set "BACKUP=%WORK%\previous"
if exist "%WORK%" goto :fail
mkdir "%WORK%"
if errorlevel 1 goto :fail
echo [설치] 임시 폴더에 복사 중...
xcopy /E /I /H /Y /V "%SOURCE%" "%STAGE%" >nul
if errorlevel 1 goto :fail

rem Validate the complete payload before moving the live plugin.
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference='Stop'; $root=$env:STAGE; $utf8=[Text.Encoding]::UTF8;" ^
  "function RequireFile($rel) { $f=[IO.FileInfo]::new([IO.Path]::Combine($root,$rel)); if (!$f.Exists -or $f.Length -eq 0) { throw $rel }; return $f.FullName };" ^
  "function DecodeJsonKey($raw) { if ($raw.IndexOf([char]92) -lt 0) { return $raw }; $sb=[Text.StringBuilder]::new(); $i=0; $bs=[char]92; while ($i -lt $raw.Length) { $ch=$raw[$i]; if ($ch -eq $bs -and ($i+1) -lt $raw.Length) { $e=$raw[$i+1]; $i+=2; if ($e -eq [char]117 -and ($i+4) -le $raw.Length) { $null=$sb.Append(([char][Convert]::ToInt32($raw.Substring($i,4),16))); $i+=4 } elseif ($e -eq [char]110) { $null=$sb.Append([char]10) } elseif ($e -eq [char]114) { $null=$sb.Append([char]13) } elseif ($e -eq [char]116) { $null=$sb.Append([char]9) } elseif ($e -eq [char]98) { $null=$sb.Append([char]8) } elseif ($e -eq [char]102) { $null=$sb.Append([char]12) } else { $null=$sb.Append($e) } } else { $null=$sb.Append($ch); $i++ } }; return $sb.ToString() };" ^
  "function AssertNoDupKeys($text,$rel) { $frames=[Collections.Generic.Stack[object]]::new(); $i=0; $n=$text.Length; $q=[char]34; $bs=[char]92; while ($i -lt $n) { $c=$text[$i]; if ($c -eq $q) { $j=$i+1; while ($j -lt $n) { $ch=$text[$j]; if ($ch -eq $bs) { $j+=2 } elseif ($ch -eq $q) { break } else { $j++ } }; if ($j -ge $n) { throw ($rel+' invalid JSON string') }; $j2=$j+1; while ($j2 -lt $n -and [char]::IsWhiteSpace($text[$j2])) { $j2++ }; if ($j2 -lt $n -and $text[$j2] -eq ':') { if ($frames.Count -eq 0 -or $frames.Peek().Kind -ne 'o') { throw ($rel+' invalid JSON key') }; $key=(DecodeJsonKey ($text.Substring($i+1,$j-$i-1))); if (!$frames.Peek().Keys.Add($key)) { throw ($rel+' duplicate JSON key: '+$key) } }; $i=$j+1 } elseif ($c -eq '{') { $frames.Push(@{Kind='o'; Keys=[Collections.Generic.HashSet[string]]::new()}); $i++ } elseif ($c -eq '[') { $frames.Push(@{Kind='a'}); $i++ } elseif ($c -eq '}' -or $c -eq ']') { if ($frames.Count -gt 0) { $null=$frames.Pop() }; $i++ } else { $i++ } } };" ^
  "function ReadJson($rel) { $path=RequireFile $rel; $text=[IO.File]::ReadAllText($path,$utf8); AssertNoDupKeys $text $rel; $data=ConvertFrom-Json -InputObject $text; if (!$data) { throw $rel }; return $data };" ^
  "$dll=RequireFile 'ReXiuxianKoreanPatch.dll'; try { $an=[System.Reflection.AssemblyName]::GetAssemblyName($dll) } catch { throw ('ReXiuxianKoreanPatch.dll is not a managed assembly: '+$_.Exception.Message) };" ^
  "$anVer=if ($an.Version) { $an.Version.ToString() } else { '' }; if (-not [string]::Equals($an.Name, 'ReXiuxianKoreanPatch', [StringComparison]::Ordinal) -or -not [string]::Equals($anVer, '1.1.2.0', [StringComparison]::Ordinal)) { throw ('ReXiuxianKoreanPatch.dll assembly identity mismatch: '+$an.Name+' '+$anVer) };" ^
  "foreach ($file in 'fonts\NotoSansKR-Medium.ttf','fonts\SongMyung-Regular.ttf') { $null=RequireFile $file };" ^
  "foreach ($file in 'exact','patterns','inline') { $null=ReadJson ('strings\'+$file+'.json') };" ^
  "foreach ($name in 'AchievementInfo AlchemyInfo AttributeInfo BirthInfo BuffBaseInfo DialogueInfo EndingInfo EnemyInfo EventInfo ItemInfo NameInfo RealmInfo RefineInfo SceneInfo Sheet1 ShopInfo SkillInfo TalentInfo'.Split(' ')) { $null=ReadJson ('json\'+$name+'.json') };" ^
  "$map=ReadJson 'textures\manifest.json'; $entries=@($map.PSObject.Properties); if ($entries.Count -ne 38) { throw ('textures\manifest.json entries: '+$entries.Count) };" ^
  "$names=@($entries | ForEach-Object { [string]$_.Name }); $files=@($entries | ForEach-Object { [string]$_.Value }); if (($names | Sort-Object -Unique).Count -ne 38 -or ($files | Sort-Object -Unique).Count -ne 38) { throw 'textures\manifest.json duplicates' };" ^
  "foreach ($entry in $entries) { $null=RequireFile ('textures\'+[string]$entry.Value) };" ^
  "foreach ($name in @('talent_01','talent_02','talent_03','talent_04','talent_05','talent_07','talent_17')) { if ($names -notcontains $name) { throw ('textures\manifest.json missing '+$name) }; if ([string]$map.$name -ne ($name+'.png')) { throw ('textures\manifest.json mapping '+$name) }; $null=RequireFile ('textures\'+$name+'.png') };" ^
  "$old=[IO.Directory]::Exists($env:TARGET); if ($old) { [IO.Directory]::Move($env:TARGET,$env:BACKUP) };" ^
  "try { [IO.Directory]::Move($root,$env:TARGET) } catch { if ($old) { [IO.Directory]::Move($env:BACKUP,$env:TARGET) }; throw }"
if errorlevel 1 goto :fail
if exist "%BACKUP%\." echo [백업] "%BACKUP%"
echo [완료] 윤회수선전 한국어 패치 v1.1.2 설치가 완료되었습니다.
pause
exit /b 0

:fail
echo [오류] 설치 실패: 게임 경로, 배포 파일, 권한, 게임 실행 여부를 확인하세요.
if defined BACKUP if exist "%BACKUP%\." echo [복원 필요] 이전 패치 위치: "%BACKUP%"
pause
exit /b 1
