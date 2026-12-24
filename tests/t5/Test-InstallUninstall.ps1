<#
T5 harness: install -> uninstall must leave a fake game folder without a single
patch file, and must keep everything else (game files, other mods) byte
identical. Nothing outside the scratch folder is touched; the real game folder
is never passed to the scripts.

The last two groups deliberately run the *previous* commit's installer and
plugin data. Those runs must fail: they are the regression evidence for the
two reviewer findings (an uninstall that restored an old version, and an
install that stopped after a backup without an owner marker).
#>
param(
    [Parameter(Mandatory = $true)][string]$Payload,
    [Parameter(Mandatory = $true)][string]$OldPayload,
    [Parameter(Mandatory = $true)][string]$Scratch,
    [string]$OldCodePayload = ''
)

$ErrorActionPreference = 'Stop'
$utf8 = [Text.Encoding]::UTF8
$failures = 0
$checks = 0

function Check($condition, $what) {
    $script:checks++
    if ($condition) {
        Write-Host ('PASS ' + $what)
    } else {
        Write-Host ('FAIL ' + $what)
        $script:failures++
    }
}

function New-FakeGame([string]$path) {
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Recurse -Force }
    [IO.Directory]::CreateDirectory([IO.Path]::Combine($path, 'BepInEx', 'plugins')) | Out-Null
    [IO.Directory]::CreateDirectory([IO.Path]::Combine($path, 'BepInEx', 'core')) | Out-Null
    [IO.Directory]::CreateDirectory([IO.Path]::Combine($path, 'BepInEx', 'config')) | Out-Null
    [IO.Directory]::CreateDirectory([IO.Path]::Combine($path, 'Re-xiuxian Legend_Data')) | Out-Null
    $files = @{
        'Re-xiuxian Legend.exe'                     = 'game exe placeholder'
        'winhttp.dll'                               = 'doorstop proxy placeholder'
        'doorstop_config.ini'                       = "[UnityDoorstop]`r`nenabled=true`r`n"
        'BepInEx\core\BepInEx.dll'                  = 'bepinex core placeholder'
        'BepInEx\core\0Harmony.dll'                 = 'harmony placeholder'
        'BepInEx\config\BepInEx.cfg'                = "[Logging]`r`nLogLevels=Info`r`n"
        'Re-xiuxian Legend_Data\resources.assets'   = 'game asset placeholder'
    }
    foreach ($rel in $files.Keys) {
        [IO.File]::WriteAllText([IO.Path]::Combine($path, $rel), $files[$rel], $utf8)
    }
}

function Add-ForeignMod([string]$path) {
    $dir = [IO.Path]::Combine($path, 'BepInEx', 'plugins', 'OtherMod')
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    [IO.File]::WriteAllText([IO.Path]::Combine($dir, 'OtherMod.dll'), 'other mod placeholder', $utf8)
    [IO.File]::WriteAllText([IO.Path]::Combine($dir, 'readme.txt'), 'other mod readme', $utf8)
    [IO.File]::WriteAllText([IO.Path]::Combine($path, 'BepInEx', 'config', 'other.mod.cfg'), "[Other]`r`nKey=1`r`n", $utf8)
}

function Install-OldPatch([string]$path) {
    Copy-Item -LiteralPath ([IO.Path]::Combine($OldPayload, 'ReXiuxianKoreanPatch')) `
        -Destination ([IO.Path]::Combine($path, 'BepInEx', 'plugins')) -Recurse -Force
}

function Add-LegacyWorkDir([string]$path, [string]$name, [bool]$own) {
    $dir = [IO.Path]::Combine($path, 'BepInEx', $name)
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    if ($own) {
        $inner = [IO.Path]::Combine($dir, 'previous', 'ReXiuxianKoreanPatch')
        [IO.Directory]::CreateDirectory($inner) | Out-Null
        Copy-Item -LiteralPath ([IO.Path]::Combine($OldPayload, 'ReXiuxianKoreanPatch', 'ReXiuxianKoreanPatch.dll')) -Destination $inner -Force
    } else {
        [IO.File]::WriteAllText([IO.Path]::Combine($dir, 'foreign.txt'), 'not ours', $utf8)
    }
}

# A stop between "move the live folder aside" and "write the owner marker"
# (previous builds) and a stop right after the backup folder was created.
function Add-CrashedBackupWithPrevious([string]$path) {
    $backupDir = [IO.Path]::Combine($path, 'BepInEx', 'ReXiuxian-backup')
    [IO.Directory]::CreateDirectory($backupDir) | Out-Null
    Move-Item -LiteralPath ([IO.Path]::Combine($path, 'BepInEx', 'plugins', 'ReXiuxianKoreanPatch')) `
        -Destination ([IO.Path]::Combine($backupDir, 'previous'))
}

function Add-CrashedBackupMarkerOnly([string]$path) {
    $backupDir = [IO.Path]::Combine($path, 'BepInEx', 'ReXiuxian-backup')
    [IO.Directory]::CreateDirectory($backupDir) | Out-Null
    [IO.File]::WriteAllText([IO.Path]::Combine($backupDir, 'state.txt'),
        ('owner=ReXiuxianKoreanPatch' + [Environment]::NewLine), $utf8)
}

function Get-TreeSnapshot([string]$root) {
    $snap = @{}
    foreach ($file in [IO.Directory]::GetFiles($root, '*', [IO.SearchOption]::AllDirectories)) {
        $rel = $file.Substring($root.Length).TrimStart('\', '/')
        $snap[$rel] = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
    }
    foreach ($dir in [IO.Directory]::GetDirectories($root, '*', [IO.SearchOption]::AllDirectories)) {
        $rel = $dir.Substring($root.Length).TrimStart('\', '/')
        $snap[$rel + '\'] = 'DIR'
    }
    return $snap
}

function Compare-TreeSnapshot($before, $after, [string[]]$expectedRemoved = @()) {
    $messages = @()
    foreach ($key in $before.Keys) {
        $skip = $false
        foreach ($prefix in $expectedRemoved) {
            if ($key -like ($prefix + '*')) { $skip = $true }
        }
        if ($skip) { continue }
        if (-not $after.ContainsKey($key)) { $messages += ('missing after: ' + $key) }
        elseif ($after[$key] -ne $before[$key]) { $messages += ('changed: ' + $key) }
    }
    foreach ($key in $after.Keys) {
        $known = $before.ContainsKey($key)
        if (-not $known) {
            $extra = $true
            foreach ($prefix in $expectedRemoved) {
                if ($key -like ($prefix + '*')) { $extra = $false }
            }
            if ($extra) { $messages += ('extra after: ' + $key) }
        }
    }
    return $messages
}

# Everything in the game folder that belongs to the Korean patch. A folder that
# only carries our name but none of our files (another tool's folder) is not
# counted, and uninstall has to leave it alone.
function Test-PatchFolder([string]$dir) {
    if ([IO.File]::Exists([IO.Path]::Combine($dir, 'ReXiuxianKoreanPatch.dll')) -or
        [IO.File]::Exists([IO.Path]::Combine($dir, 'new', 'ReXiuxianKoreanPatch.dll')) -or
        [IO.File]::Exists([IO.Path]::Combine($dir, 'previous', 'ReXiuxianKoreanPatch', 'ReXiuxianKoreanPatch.dll')) -or
        [IO.File]::Exists([IO.Path]::Combine($dir, 'previous', 'ReXiuxianKoreanPatch.dll'))) { return $true }
    return $false
}

function Get-PatchLeftovers([string]$gamePath) {
    $list = @()
    $bep = [IO.Path]::Combine($gamePath, 'BepInEx')
    $patchDir = [IO.Path]::Combine($bep, 'plugins', 'ReXiuxianKoreanPatch')
    if ([IO.Directory]::Exists($patchDir)) { $list += 'plugins\ReXiuxianKoreanPatch' }
    if ([IO.Directory]::Exists($bep)) {
        foreach ($dir in [IO.Directory]::GetDirectories($bep, 'ReXiuxian-*')) {
            $name = [IO.Path]::GetFileName($dir)
            if ($name -eq 'ReXiuxian-backup' -or (Test-PatchFolder $dir)) {
                $list += ('BepInEx\' + $name)
            }
        }
    }
    $cfg = [IO.Path]::Combine($bep, 'config', 'com.hyupwiki.rexiuxian.koreanpatch.cfg')
    if ([IO.File]::Exists($cfg)) { $list += 'config\com.hyupwiki.rexiuxian.koreanpatch.cfg' }
    return $list
}

function Invoke-PatchScript([string]$script, [string]$gameDir, [string]$logName) {
    $stdin = [IO.Path]::Combine($Scratch, 'stdin.txt')
    if (-not [IO.File]::Exists($stdin)) { [IO.File]::WriteAllText($stdin, "`r`n", $utf8) }
    $out = [IO.Path]::Combine($Scratch, ($logName + '.out.txt'))
    $err = [IO.Path]::Combine($Scratch, ($logName + '.err.txt'))
    $env:REXIUXIAN_GAME_DIR = $gameDir
    try {
        $proc = Start-Process -FilePath $env:ComSpec -ArgumentList '/c', ('"' + $script + '"') `
            -RedirectStandardInput $stdin -RedirectStandardOutput $out -RedirectStandardError $err `
            -Wait -PassThru -WindowStyle Hidden
    } finally {
        Remove-Item Env:\REXIUXIAN_GAME_DIR -ErrorAction SilentlyContinue
    }
    Write-Host ('  [' + $logName + '] exit=' + $proc.ExitCode)
    foreach ($line in [IO.File]::ReadAllLines($out, $utf8)) {
        if ($line.Trim().Length -gt 0) { Write-Host ('    ' + $line) }
    }
    foreach ($line in [IO.File]::ReadAllLines($err, $utf8)) {
        if ($line.Trim().Length -gt 0) { Write-Host ('    [err] ' + $line) }
    }
    return $proc.ExitCode
}

# install -> uninstall cycle; the game folder gets the patch and then none,
# and everything that was there before must be untouched.
function Test-Cycle([string]$label, [string]$gamePath, [scriptblock]$prepare,
                   [string[]]$expectedRemoved = @(), [int]$installs = 1, [int]$uninstalls = 1,
                   [string]$payloadDir = $Payload) {
    Write-Host ('=== ' + $label)
    New-FakeGame $gamePath
    if ($prepare) { & $prepare $gamePath }
    $before = Get-TreeSnapshot $gamePath

    for ($i = 1; $i -le $installs; $i++) {
        $suffix = if ($i -eq 1) { '' } else { [string]$i }
        $install = Invoke-PatchScript ([IO.Path]::Combine($payloadDir, 'install.cmd')) $gamePath ($label + '-install' + $suffix)
        Check ($install -eq 0) ($label + ': install' + $suffix + ' exit 0')
        $installedDll = [IO.Path]::Combine($gamePath, 'BepInEx', 'plugins', 'ReXiuxianKoreanPatch', 'ReXiuxianKoreanPatch.dll')
        Check ([IO.File]::Exists($installedDll)) ($label + ': plugin installed' + $suffix)
        $backupLeft = [IO.Directory]::Exists([IO.Path]::Combine($gamePath, 'BepInEx', 'ReXiuxian-backup'))
        Check (-not $backupLeft) ($label + ': backup folder removed after install' + $suffix)
    }

    for ($i = 1; $i -le $uninstalls; $i++) {
        $suffix = if ($i -eq 1) { '' } else { [string]$i }
        $uninstall = Invoke-PatchScript ([IO.Path]::Combine($payloadDir, 'uninstall.cmd')) $gamePath ($label + '-uninstall' + $suffix)
        Check ($uninstall -eq 0) ($label + ': uninstall' + $suffix + ' exit 0')
        $left = @(Get-PatchLeftovers $gamePath)
        Check ($left.Count -eq 0) ($label + ': no patch files left after uninstall' + $suffix + ' (' + $left.Count + ')')
        foreach ($item in $left) { Write-Host ('    left: ' + $item) }
    }

    $after = Get-TreeSnapshot $gamePath
    $diff = Compare-TreeSnapshot $before $after $expectedRemoved
    Check ($diff.Count -eq 0) ($label + ': rest of the game folder identical (' + $diff.Count + ' difference(s))')
    foreach ($line in $diff) { Write-Host ('    ' + $line) }
}

function Test-Rejected([string]$label, [string]$gamePath, [scriptblock]$prepare, [string]$payloadDir) {
    Write-Host ('=== ' + $label)
    New-FakeGame $gamePath
    & $prepare $gamePath
    $before = Get-TreeSnapshot $gamePath
    $install = Invoke-PatchScript ([IO.Path]::Combine($payloadDir, 'install.cmd')) $gamePath ($label + '-install')
    Check ($install -ne 0) ($label + ': install refused (exit ' + $install + ')')
    $after = Get-TreeSnapshot $gamePath
    $diff = Compare-TreeSnapshot $before $after
    Check ($diff.Count -eq 0) ($label + ': game folder untouched (' + $diff.Count + ' difference(s))')
    foreach ($line in $diff) { Write-Host ('    ' + $line) }
}

if (Test-Path -LiteralPath $Scratch) { Remove-Item -LiteralPath $Scratch -Recurse -Force }
[IO.Directory]::CreateDirectory($Scratch) | Out-Null

Test-Cycle 'a-bare' ([IO.Path]::Combine($Scratch, 'a', '轮回修仙录')) { param($p) }

Test-Cycle 'b-othermod' ([IO.Path]::Combine($Scratch, 'b', '轮回修仙录')) {
    param($p)
    Add-ForeignMod $p
}

# installing over an older build and then removing it must leave no patch file:
# the old build must not come back.
Test-Cycle 'c-oldversion' ([IO.Path]::Combine($Scratch, 'c', '轮回修仙录')) {
    param($p)
    Install-OldPatch $p
} @('BepInEx\plugins\ReXiuxianKoreanPatch\')

Test-Cycle 'c2-same-version-twice' ([IO.Path]::Combine($Scratch, 'c2', '轮回修仙录')) { param($p) } @() 2 1

Test-Cycle 'c3-uninstall-twice' ([IO.Path]::Combine($Scratch, 'c3', '轮回修仙录')) { param($p) } @() 1 2

Test-Cycle 'd-cjkpath' ([IO.Path]::Combine($Scratch, 'd', '轮回修仙录 中文 테스트')) { param($p) }

# other mod next to an older build: the mod must survive, the patch must not
Test-Cycle 'e-othermod-oldversion' ([IO.Path]::Combine($Scratch, 'e', '轮回修仙录')) {
    param($p)
    Add-ForeignMod $p
    Install-OldPatch $p
} @('BepInEx\plugins\ReXiuxianKoreanPatch\')

Test-Cycle 'f-legacy' ([IO.Path]::Combine($Scratch, 'f', '轮回修仙录')) {
    param($p)
    Install-OldPatch $p
    Add-LegacyWorkDir $p 'ReXiuxian-install-1111-2222' $true
    Add-LegacyWorkDir $p 'ReXiuxian-install-9999-8888' $false
} @('BepInEx\ReXiuxian-install-1111-2222\', 'BepInEx\plugins\ReXiuxianKoreanPatch\')

# a stop between moving the live folder aside and writing the marker (older
# builds): the next install must put the folder back and continue
Test-Cycle 'g-crash-before-marker' ([IO.Path]::Combine($Scratch, 'g', '轮回修仙录')) {
    param($p)
    Install-OldPatch $p
    Add-CrashedBackupWithPrevious $p
} @('BepInEx\ReXiuxian-backup\')

# a stop right after the backup folder was created, before the move
Test-Cycle 'h-crash-before-move' ([IO.Path]::Combine($Scratch, 'h', '轮回修仙录')) {
    param($p)
    Add-CrashedBackupMarkerOnly $p
} @('BepInEx\ReXiuxian-backup\')

# a stop after the new folder was installed, before the backup was deleted:
# the backup holds the old build and the plugins folder holds the new one
Test-Cycle 'h2-crash-after-move' ([IO.Path]::Combine($Scratch, 'h2', '轮回修仙录')) {
    param($p)
    Install-OldPatch $p
    $backupDir = [IO.Path]::Combine($p, 'BepInEx', 'ReXiuxian-backup')
    [IO.Directory]::CreateDirectory($backupDir) | Out-Null
    [IO.File]::WriteAllText([IO.Path]::Combine($backupDir, 'state.txt'),
        ('owner=ReXiuxianKoreanPatch' + [Environment]::NewLine), $utf8)
    Copy-Item -LiteralPath ([IO.Path]::Combine($p, 'BepInEx', 'plugins', 'ReXiuxianKoreanPatch')) `
        -Destination ([IO.Path]::Combine($backupDir, 'previous')) -Recurse -Force
} @('BepInEx\ReXiuxian-backup\', 'BepInEx\plugins\ReXiuxianKoreanPatch\')

# broken payload: the merge index is part of the distribution contract
$brokenPayload = [IO.Path]::Combine($Scratch, 'payload-no-merge')
Copy-Item -LiteralPath $Payload -Destination $brokenPayload -Recurse -Force
Remove-Item -LiteralPath ([IO.Path]::Combine($brokenPayload, 'ReXiuxianKoreanPatch', 'merge')) -Recurse -Force
Test-Rejected 'i-no-merge-index' ([IO.Path]::Combine($Scratch, 'i', '轮回修仙录')) { param($p) } $brokenPayload

# a foreign folder named like our backup must never be deleted
Test-Rejected 'j-foreign-backup' ([IO.Path]::Combine($Scratch, 'j', '轮回修仙录')) {
    param($p)
    $dir = [IO.Path]::Combine($p, 'BepInEx', 'ReXiuxian-backup')
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    [IO.File]::WriteAllText([IO.Path]::Combine($dir, 'foreign.txt'), 'not ours', $utf8)
} $Payload

if ($OldCodePayload) {
    # regression evidence: the previous installer restored the old build on
    # uninstall (k-old-code) and refused to start after a crash (l-old-code).
    Write-Host '=== k-old-code: previous installer restores the old build'
    $path = [IO.Path]::Combine($Scratch, 'k', '轮回修仙录')
    New-FakeGame $path
    Install-OldPatch $path
    $before = Get-TreeSnapshot $path
    $install = Invoke-PatchScript ([IO.Path]::Combine($OldCodePayload, 'install.cmd')) $path 'k-old-code-install'
    Check ($install -eq 0) ('k-old-code: install exit 0')
    $uninstall = Invoke-PatchScript ([IO.Path]::Combine($OldCodePayload, 'uninstall.cmd')) $path 'k-old-code-uninstall'
    Check ($uninstall -eq 0) ('k-old-code: uninstall exit 0')
    $left = @(Get-PatchLeftovers $path)
    # this is the bug: with the old scripts the old build comes back
    Check ($left.Count -gt 0) ('k-old-code: old build comes back as expected (' + $left.Count + ' left)')
    # the old build is back in the plugins folder, which the new tests forbid
    $restored = [IO.File]::Exists([IO.Path]::Combine($path, 'BepInEx', 'plugins', 'ReXiuxianKoreanPatch', 'ReXiuxianKoreanPatch.dll'))
    Check ($restored) ('k-old-code: old plugin folder is back as expected (' + $restored + ')')

    Write-Host '=== l-old-code: previous installer stops after a backup'
    $path = [IO.Path]::Combine($Scratch, 'l', '轮回修仙录')
    New-FakeGame $path
    Install-OldPatch $path
    Add-CrashedBackupWithPrevious $path
    $install = Invoke-PatchScript ([IO.Path]::Combine($OldCodePayload, 'install.cmd')) $path 'l-old-code-install'
    # this is the bug: the old scripts refuse because there is no owner marker
    Check ($install -ne 0) ('l-old-code: install refused as expected (exit ' + $install + ')')
}

Write-Host ('checks=' + $checks + ' failures=' + $failures)
if ($failures -gt 0) { Write-Host 'RESULT FAIL'; exit 1 }
Write-Host 'RESULT PASS'
exit 0
