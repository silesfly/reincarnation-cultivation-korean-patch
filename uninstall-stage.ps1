<#
Uninstall stage for the Re-xiuxian Legend Korean patch.

Removes the plugin folder and every folder this patch created, including the
backup of a failed install. Nothing is restored: the backup folder always holds
an older version of this patch. Folders it cannot prove are its own are left
alone.

Environment (set by uninstall.cmd): GAME_DIR, TARGET, BACKUP_DIR, BACKUP, CFG.
#>
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)
try { [Console]::OutputEncoding = $utf8 } catch { }
$gameDir = $env:GAME_DIR
$bepRoot = [IO.Path]::Combine($gameDir, 'BepInEx')
$target = $env:TARGET
$backupDir = $env:BACKUP_DIR
$cfg = $env:CFG
$ownerMarker = 'owner=ReXiuxianKoreanPatch'
$pluginDll = 'ReXiuxianKoreanPatch.dll'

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

function Remove-PatchFolder($dir, $label) {
    if (![IO.Directory]::Exists($dir)) { return $false }
    [IO.Directory]::Delete($dir, $true)
    if ([IO.Directory]::Exists($dir)) { throw ($label + ' 제거 실패: ' + $dir) }
    return $true
}

# 1. the patch itself
$removed = Remove-PatchFolder $target '한국어 패치 폴더'
if ($removed) { Write-Host '[완료] 한국어 패치 폴더를 제거했습니다.' }
else { Write-Host '[안내] 설치된 한국어 패치를 찾지 못했습니다.' }

# 2. the backup folder of a failed or interrupted install. It always holds an
#    older version of this patch, so it is deleted and never restored.
if ([IO.Directory]::Exists($backupDir)) {
    if (Test-OwnerBackupDir $backupDir) {
        Remove-PatchFolder $backupDir '이 패치의 백업 폴더' | Out-Null
        Write-Host '[정리] 남아 있던 설치 전 폴더 사본을 지웠습니다.'
    } else {
        Write-Host ('[안내] 이 패치가 만든 폴더로 확인되지 않아 남겨 둡니다: ' + $backupDir)
    }
}

# 3. the plugin's own runtime config
if ([IO.File]::Exists($cfg)) {
    [IO.File]::Delete($cfg)
    if ([IO.File]::Exists($cfg)) { throw ('설정 파일 제거 실패: ' + $cfg) }
}

# 4. temporary folders of earlier builds, only when they are provably ours
$legacyRemoved = 0
foreach ($dir in [IO.Directory]::GetDirectories($bepRoot, 'ReXiuxian-install-*')) {
    if (!(Test-PluginOwnerDll $dir)) {
        Write-Host ('[안내] 이 패치가 만든 폴더로 확인되지 않아 남겨 둡니다: ' + $dir)
        continue
    }
    try {
        [IO.Directory]::Delete($dir, $true)
        $legacyRemoved++
    } catch {
        Write-Host ('[안내] 예전 임시 폴더를 지우지 못했습니다: ' + $dir + ' (' + $_.Exception.Message + ')')
    }
}
if ($legacyRemoved -gt 0) { Write-Host ('[정리] 예전 임시 폴더 ' + $legacyRemoved + '개를 지웠습니다.') }

# 5. confirm the result
$left = @()
if ([IO.Directory]::Exists($backupDir) -and (Test-OwnerBackupDir $backupDir)) { $left += $backupDir }
if ([IO.File]::Exists($cfg)) { $left += $cfg }
if ($left.Count -gt 0) { throw ('제거 후에도 이 패치의 파일이 남아 있습니다: ' + ($left -join ', ')) }

Write-Host '[완료] 제거가 끝났습니다. 게임에는 한국어 패치 파일이 하나도 남지 않습니다.'
exit 0
