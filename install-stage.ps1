<#
Install stage for the Re-xiuxian Legend Korean patch.

Called by install.cmd after the payload was copied to a temporary folder. It
validates the payload, moves the live plugin folder aside, installs the new one,
deletes the backup again once the new folder is in place and removes every
temporary folder it created. The backup only exists to undo a failed install;
uninstall.cmd never restores it.

Environment (set by install.cmd): GAME_DIR, TARGET, SOURCE, WORK, STAGE,
BACKUP_DIR, BACKUP.
#>
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)
try { [Console]::OutputEncoding = $utf8 } catch { }
$root = $env:STAGE
$gameDir = $env:GAME_DIR
$bepRoot = [IO.Path]::Combine($gameDir, 'BepInEx')
$target = $env:TARGET
$work = $env:WORK
$backupDir = $env:BACKUP_DIR
$backup = $env:BACKUP
$ownerMarker = 'owner=ReXiuxianKoreanPatch'
$pluginDll = 'ReXiuxianKoreanPatch.dll'

function RequireFile($rel) {
    $f = [IO.FileInfo]::new([IO.Path]::Combine($root, $rel))
    if (!$f.Exists -or $f.Length -eq 0) { throw $rel }
    return $f.FullName
}

function DecodeJsonKey($raw) {
    if ($raw.IndexOf([char]92) -lt 0) { return $raw }
    $sb = [Text.StringBuilder]::new()
    $i = 0
    $bs = [char]92
    while ($i -lt $raw.Length) {
        $ch = $raw[$i]
        if ($ch -eq $bs -and ($i + 1) -lt $raw.Length) {
            $e = $raw[$i + 1]
            $i += 2
            if ($e -eq [char]117 -and ($i + 4) -le $raw.Length) { $null = $sb.Append(([char][Convert]::ToInt32($raw.Substring($i, 4), 16))); $i += 4 }
            elseif ($e -eq [char]110) { $null = $sb.Append([char]10) }
            elseif ($e -eq [char]114) { $null = $sb.Append([char]13) }
            elseif ($e -eq [char]116) { $null = $sb.Append([char]9) }
            elseif ($e -eq [char]98) { $null = $sb.Append([char]8) }
            elseif ($e -eq [char]102) { $null = $sb.Append([char]12) }
            else { $null = $sb.Append($e) }
        } else {
            $null = $sb.Append($ch)
            $i++
        }
    }
    return $sb.ToString()
}

function AssertNoDupKeys($text, $rel) {
    $frames = [Collections.Generic.Stack[object]]::new()
    $i = 0
    $n = $text.Length
    $q = [char]34
    $bs = [char]92
    while ($i -lt $n) {
        $c = $text[$i]
        if ($c -eq $q) {
            $j = $i + 1
            while ($j -lt $n) {
                $ch = $text[$j]
                if ($ch -eq $bs) { $j += 2 } elseif ($ch -eq $q) { break } else { $j++ }
            }
            if ($j -ge $n) { throw ($rel + ' invalid JSON string') }
            $j2 = $j + 1
            while ($j2 -lt $n -and [char]::IsWhiteSpace($text[$j2])) { $j2++ }
            if ($j2 -lt $n -and $text[$j2] -eq ':') {
                if ($frames.Count -eq 0 -or $frames.Peek().Kind -ne 'o') { throw ($rel + ' invalid JSON key') }
                $key = (DecodeJsonKey ($text.Substring($i + 1, $j - $i - 1)))
                if (!$frames.Peek().Keys.Add($key)) { throw ($rel + ' duplicate JSON key: ' + $key) }
            }
            $i = $j + 1
        } elseif ($c -eq '{') {
            $frames.Push(@{Kind = 'o'; Keys = [Collections.Generic.HashSet[string]]::new() })
            $i++
        } elseif ($c -eq '[') {
            $frames.Push(@{Kind = 'a' })
            $i++
        } elseif ($c -eq '}' -or $c -eq ']') {
            if ($frames.Count -gt 0) { $null = $frames.Pop() }
            $i++
        } else {
            $i++
        }
    }
}

function ReadJson($rel) {
    $path = RequireFile $rel
    $text = [IO.File]::ReadAllText($path, $utf8)
    AssertNoDupKeys $text $rel
    $data = ConvertFrom-Json -InputObject $text
    if (!$data) { throw $rel }
    return $data
}

function Test-PluginOwnerDll($dir) {
    $candidates = @(
        [IO.Path]::Combine($dir, 'previous', 'ReXiuxianKoreanPatch', $pluginDll),
        [IO.Path]::Combine($dir, 'previous', $pluginDll),
        [IO.Path]::Combine($dir, 'new', $pluginDll),
        [IO.Path]::Combine($dir, $pluginDll)
    )
    foreach ($path in $candidates) {
        if (![IO.File]::Exists($path)) { continue }
        try {
            $an = [System.Reflection.AssemblyName]::GetAssemblyName($path)
        } catch {
            continue
        }
        if ([string]::Equals($an.Name, 'ReXiuxianKoreanPatch', [StringComparison]::Ordinal)) { return $true }
    }
    return $false
}

function Test-OwnerBackupDir($dir) {
    $state = [IO.Path]::Combine($dir, 'state.txt')
    if ([IO.File]::Exists($state)) {
        foreach ($line in [IO.File]::ReadAllLines($state, $utf8)) {
            if ([string]::Equals($line.Trim(), $ownerMarker, [StringComparison]::Ordinal)) { return $true }
        }
        return $false
    }
    # A stop right after the folder was created leaves it empty; a stop between
    # moving the live folder and older builds writing the marker leaves previous\
    # only, which still has to be our plugin.
    if ([IO.Directory]::Exists([IO.Path]::Combine($dir, 'previous'))) { return Test-PluginOwnerDll $dir }
    return (@([IO.Directory]::GetFileSystemEntries($dir)).Count -eq 0)
}

function Remove-LegacyWorkDirs() {
    $removed = 0
    $kept = 0
    foreach ($dir in [IO.Directory]::GetDirectories($bepRoot, 'ReXiuxian-install-*')) {
        if ([string]::Equals($dir, $work, [StringComparison]::OrdinalIgnoreCase)) { continue }
        if (!(Test-PluginOwnerDll $dir)) {
            Write-Host ('[안내] 이 패치가 만든 폴더로 확인되지 않아 남겨 둡니다: ' + $dir)
            $kept++
            continue
        }
        try {
            [IO.Directory]::Delete($dir, $true)
            $removed++
        } catch {
            Write-Host ('[안내] 예전 임시 폴더를 지우지 못했습니다: ' + $dir + ' (' + $_.Exception.Message + ')')
        }
    }
    if ($removed -gt 0) { Write-Host ('[정리] 예전 임시 폴더 ' + $removed + '개를 지웠습니다.') }
    if ($kept -gt 0) { Write-Host ('[안내] 확인되지 않은 폴더 ' + $kept + '개는 그대로 두었습니다.') }
}

# --- payload validation (unchanged checks plus the merge index) -------------
$hadPrevious = $false
try {
$dll = RequireFile $pluginDll
try {
    $an = [System.Reflection.AssemblyName]::GetAssemblyName($dll)
} catch {
    throw ('ReXiuxianKoreanPatch.dll is not a managed assembly: ' + $_.Exception.Message)
}
$anVer = if ($an.Version) { $an.Version.ToString() } else { '' }
if (-not [string]::Equals($an.Name, 'ReXiuxianKoreanPatch', [StringComparison]::Ordinal) -or
    -not [string]::Equals($anVer, '1.1.3.0', [StringComparison]::Ordinal)) {
    throw ('ReXiuxianKoreanPatch.dll assembly identity mismatch: ' + $an.Name + ' ' + $anVer)
}
foreach ($file in 'fonts\NotoSansKR-Medium.ttf', 'fonts\SongMyung-Regular.ttf') { $null = RequireFile $file }
foreach ($file in 'exact', 'patterns', 'inline') { $null = ReadJson ('strings\' + $file + '.json') }
$tableNames = 'AchievementInfo AlchemyInfo AttributeInfo BirthInfo BuffBaseInfo DialogueInfo EndingInfo EnemyInfo EventInfo ItemInfo NameInfo RealmInfo RefineInfo SceneInfo Sheet1 ShopInfo SkillInfo TalentInfo'.Split(' ')
foreach ($name in $tableNames) { $null = ReadJson ('json\' + $name + '.json') }
$map = ReadJson 'textures\manifest.json'
$entries = @($map.PSObject.Properties)
if ($entries.Count -ne 38) { throw ('textures\manifest.json entries: ' + $entries.Count) }
$names = @($entries | ForEach-Object { [string]$_.Name })
$files = @($entries | ForEach-Object { [string]$_.Value })
if (($names | Sort-Object -Unique).Count -ne 38 -or ($files | Sort-Object -Unique).Count -ne 38) { throw 'textures\manifest.json duplicates' }
foreach ($entry in $entries) { $null = RequireFile ('textures\' + [string]$entry.Value) }
foreach ($name in @('talent_01', 'talent_02', 'talent_03', 'talent_04', 'talent_05', 'talent_07', 'talent_17')) {
    if ($names -notcontains $name) { throw ('textures\manifest.json missing ' + $name) }
    if ([string]$map.$name -ne ($name + '.png')) { throw ('textures\manifest.json mapping ' + $name) }
    $null = RequireFile ('textures\' + $name + '.png')
}
$merge = ReadJson 'merge\index.json'
if (![string]::Equals([string]$merge.format, 'rexiuxian-json-merge/2', [StringComparison]::Ordinal)) { throw 'merge\index.json format' }
$mergeFiles = @($merge.files.PSObject.Properties)
if ($mergeFiles.Count -ne $tableNames.Count) { throw ('merge\index.json files: ' + $mergeFiles.Count) }
foreach ($name in $tableNames) {
    $entry = $merge.files.$name
    if (!$entry) { throw ('merge\index.json missing ' + $name) }
    if ([string]$entry.sha256 -notmatch '^[0-9a-f]{64}$') { throw ('merge\index.json sha256 ' + $name) }
    if (@($entry.texts.PSObject.Properties).Count -lt 1) { throw ('merge\index.json texts ' + $name) }
    $props = @($entry.props)
    if ($props.Count -lt 1) { throw ('merge\index.json props ' + $name) }
    foreach ($prop in $props) {
        if ([string]::IsNullOrEmpty([string]$prop)) { throw ('merge\index.json props ' + $name) }
    }
    if (($props | Sort-Object -Unique).Count -ne $props.Count) { throw ('merge\index.json props duplicate ' + $name) }
}

# --- install ---------------------------------------------------------------
Remove-LegacyWorkDirs

# A backup folder can only be left over from an install that was interrupted
# before it finished. Put the game back first, then start over.
if ([IO.Directory]::Exists($backupDir)) {
    if (!(Test-OwnerBackupDir $backupDir)) {
        throw ('이 패치가 만든 폴더가 아니어서 설치를 중단했습니다: ' + $backupDir)
    }
    if ([IO.Directory]::Exists($backup) -and ![IO.Directory]::Exists($target)) {
        [IO.Directory]::Move($backup, $target)
        Write-Host ('[복구] 중단된 설치를 되돌렸습니다: ' + $target)
    }
    [IO.Directory]::Delete($backupDir, $true)
}

$hadPrevious = [IO.Directory]::Exists($target)
if ($hadPrevious) {
    # The owner marker is written before the folder moves, so an interruption
    # between the two steps still leaves a backup this patch may touch.
    [IO.Directory]::CreateDirectory($backupDir) | Out-Null
    [IO.File]::WriteAllText([IO.Path]::Combine($backupDir, 'state.txt'),
        ($ownerMarker + [Environment]::NewLine), $utf8)
    [IO.Directory]::Move($target, $backup)
}

[IO.Directory]::Move($root, $target)
}
catch {
    # Any failure, including a rejected payload, must leave the game folder and
    # the temporary folder exactly as they were before install.cmd started.
    if ($hadPrevious -and [IO.Directory]::Exists($backup) -and ![IO.Directory]::Exists($target)) {
        try { [IO.Directory]::Move($backup, $target) } catch { }
    }
    if ([IO.Directory]::Exists($backupDir) -and (Test-OwnerBackupDir $backupDir) -and
        ![IO.Directory]::Exists($backup)) {
        try { [IO.Directory]::Delete($backupDir, $true) } catch { }
    }
    try { if ([IO.Directory]::Exists($work)) { [IO.Directory]::Delete($work, $true) } } catch { }
    throw
}

if ([IO.Directory]::Exists($backupDir)) {
    try {
        [IO.Directory]::Delete($backupDir, $true)
        Write-Host '[정리] 설치 전 폴더 사본을 지웠습니다(설치가 끝났으므로 필요 없습니다).'
    } catch {
        Write-Host ('[안내] 설치 전 폴더 사본을 지우지 못했습니다: ' + $backupDir + ' (' + $_.Exception.Message + ')')
    }
}

try {
    if ([IO.Directory]::Exists($work)) { [IO.Directory]::Delete($work, $true) }
} catch {
    Write-Host ('[안내] 임시 폴더를 지우지 못했습니다: ' + $work + ' (' + $_.Exception.Message + ')')
}

Write-Host '[완료] 윤회수선전 한국어 패치 v1.1.3 설치가 완료되었습니다.'
exit 0
