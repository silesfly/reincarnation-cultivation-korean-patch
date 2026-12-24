<#
Builds and runs the T3 / T5 / T7 verification for the Re-xiuxian Korean patch.

Runs on Windows next to the game install. It only reads the game folder (for
reference assemblies) and works inside -Work. The real game folder is never
passed to install.cmd or uninstall.cmd.

Prerequisites:
  * original 18 game JSON tables extracted (tests/extract_original_json.py)
  * the release zip that carries fonts/ and json/ (default: repo zip)
  * the previous release zip, used as the "installed old build" fixture
    (default: repo ReXiuxianKoreanPatch_v1.1.2.zip); it must exist and differ
    from the current release zip

  pwsh -File tests/run-tests.ps1 -Originals $env:TEMP\rc-orig
  pwsh -File tests/run-tests.ps1 -Zip <current.zip> -OldZip <previous.zip> -Originals $env:TEMP\rc-orig
#>
param(
    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$GameDir = 'C:\Program Files (x86)\Steam\steamapps\common\轮回修仙录',
    [string]$Zip = '',
    [string]$OldZip = '',
    [string]$Originals = '',
    [string]$Work = (Join-Path $env:TEMP 'rc-verify'),
    [string]$Python = 'python',
    # The game ships a Mono-built Newtonsoft.Json that .NET Framework refuses to
    # load (strong name validation). The test process needs a framework build;
    # this one only affects the test binary output folder.
    [string]$TestNewtonsoft = 'C:\Program Files\Microsoft Visual Studio\18\Community\MSBuild\Current\Bin\Newtonsoft.Json.dll'
)

$ErrorActionPreference = 'Stop'
$failures = @()

function Step($name) { Write-Host ('=== ' + $name) }

function Require-File($path) {
    if (![IO.File]::Exists($path)) { throw ('missing: ' + $path) }
    return $path
}

if (!$Zip) { $Zip = Join-Path $RepoRoot 'ReXiuxianKoreanPatch_v1.1.3.zip' }
if (!$OldZip) { $OldZip = Join-Path $RepoRoot 'ReXiuxianKoreanPatch_v1.1.2.zip' }
if (!$Originals) { $Originals = Join-Path $env:TEMP 'rc-orig' }
Require-File $Zip | Out-Null
if (![IO.File]::Exists($OldZip)) { throw ('missing previous release ZIP (-OldZip): ' + $OldZip) }
$zipFull = (Resolve-Path -LiteralPath $Zip).Path
$oldZipFull = (Resolve-Path -LiteralPath $OldZip).Path
if ([string]::Equals($zipFull, $oldZipFull, [StringComparison]::OrdinalIgnoreCase)) {
    throw ('the previous release ZIP must be a different file from the current ZIP: ' + $zipFull)
}
$zipHash = (Get-FileHash -LiteralPath $zipFull -Algorithm SHA256).Hash
$oldZipHash = (Get-FileHash -LiteralPath $oldZipFull -Algorithm SHA256).Hash
if ($zipHash -eq $oldZipHash) {
    throw ('the previous release ZIP has the same contents as the current ZIP (SHA-256 ' + $zipHash + '): ' + $oldZipFull)
}
Write-Host ('current zip: ' + $zipFull + ' SHA-256 ' + $zipHash)
Write-Host ('previous zip: ' + $oldZipFull + ' SHA-256 ' + $oldZipHash)
if (!(Test-Path -LiteralPath (Join-Path $Originals 'AchievementInfo.json'))) {
    throw ('original JSON tables not found in ' + $Originals + ' (tests/extract_original_json.py)')
}

if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }
[IO.Directory]::CreateDirectory($Work) | Out-Null

# --- toolchain --------------------------------------------------------------
Step 'toolchain'
$csc = Get-ChildItem -LiteralPath (Join-Path $env:ProgramFiles 'Microsoft Visual Studio') -Recurse -Filter 'csc.exe' `
    -ErrorAction SilentlyContinue -Depth 8 | Where-Object { $_.FullName -like '*Roslyn\csc.exe' } |
    Select-Object -First 1 -ExpandProperty FullName
if (!$csc) { throw 'Roslyn csc.exe not found' }
Write-Host ('csc: ' + $csc)

# --- reference assemblies (read only, straight from the game) --------------
Step 'reference assemblies'
$refs = Join-Path $Work 'refs'
[IO.Directory]::CreateDirectory($refs) | Out-Null
$managed = Join-Path $GameDir 'Re-xiuxian Legend_Data\Managed'
$core = Join-Path $GameDir 'BepInEx\core'
$refFiles = @(
    "$managed\mscorlib.dll", "$managed\netstandard.dll", "$managed\System.dll",
    "$managed\System.Core.dll", "$managed\Newtonsoft.Json.dll", "$managed\UnityEngine.dll",
    "$managed\UnityEngine.CoreModule.dll", "$managed\UnityEngine.ImageConversionModule.dll",
    "$managed\UnityEngine.TextRenderingModule.dll", "$managed\UnityEngine.TextCoreFontEngineModule.dll",
    "$managed\UnityEngine.UI.dll", "$managed\UnityEngine.UIModule.dll", "$managed\Unity.TextMeshPro.dll",
    "$core\BepInEx.dll", "$core\0Harmony.dll"
)
foreach ($file in $refFiles) {
    Require-File $file | Out-Null
    Copy-Item -LiteralPath $file -Destination $refs -Force
}
$refArgs = @(Get-ChildItem -LiteralPath $refs -Filter '*.dll' | ForEach-Object { '/r:' + $_.FullName })
$refArgs += '/nologo'

function Invoke-Csc($target, $out, $extraRefs, $sources) {
    $cscArgs = @(('/target:' + $target), ('/out:' + $out), '/nostdlib+', '/optimize+', '/warn:4',
        '/langversion:latest', '/deterministic', '/define:RELEASE') + $refArgs
    if ($extraRefs) { $cscArgs += $extraRefs }
    $cscArgs += $sources
    $log = & $csc @cscArgs 2>&1 | Out-String
    $code = $LASTEXITCODE
    $warnings = ([regex]::Matches($log, ': warning CS\d+')).Count
    $errors = ([regex]::Matches($log, ': error CS\d+')).Count
    Write-Host ('  build ' + [IO.Path]::GetFileName($out) + ': errors=' + $errors + ' warnings=' + $warnings +
        ' exit=' + $code)
    if ($log.Trim().Length -gt 0) { Write-Host $log.Trim() }
    if ($code -ne 0 -or $errors -gt 0) { throw ('build failed: ' + $out) }
    if ($warnings -gt 0) { throw ('build produced warnings: ' + $out) }
}

# --- plugin DLL -------------------------------------------------------------
Step 'plugin DLL'
$outDir = Join-Path $Work 'out'
[IO.Directory]::CreateDirectory($outDir) | Out-Null
$srcDir = Join-Path $RepoRoot 'src\ReXiuxianKoreanPatch'
$srcFiles = @(Get-ChildItem -LiteralPath $srcDir -Filter '*.cs' | ForEach-Object { $_.FullName })
$pluginDll = Join-Path $outDir 'ReXiuxianKoreanPatch.dll'
Invoke-Csc 'library' $pluginDll @() $srcFiles

# --- payload (release zip assets + repo sources + fresh DLL) ---------------
Step 'payload'
$payload = Join-Path $Work 'payload'
Expand-Archive -LiteralPath $Zip -DestinationPath $payload -Force
$pkg = Join-Path $payload 'ReXiuxianKoreanPatch'
foreach ($sub in 'strings', 'textures', 'merge') {
    $from = Join-Path $RepoRoot ('ReXiuxianKoreanPatch\' + $sub)
    $to = Join-Path $pkg $sub
    if (Test-Path -LiteralPath $to) { Remove-Item -LiteralPath $to -Recurse -Force }
    Copy-Item -LiteralPath $from -Destination $to -Recurse -Force
}
Copy-Item -LiteralPath $pluginDll -Destination (Join-Path $pkg 'ReXiuxianKoreanPatch.dll') -Force
foreach ($file in 'install.cmd', 'uninstall.cmd', 'install-stage.ps1', 'uninstall-stage.ps1', 'README.md') {
    Copy-Item -LiteralPath (Join-Path $RepoRoot $file) -Destination $payload -Force
}
$oldPayload = Join-Path $Work 'oldpayload'
Expand-Archive -LiteralPath $OldZip -DestinationPath $oldPayload -Force

# --- payload encoding -------------------------------------------------------
# Windows PowerShell 5.1 reads a BOM-less UTF-8 .ps1 as ANSI and garbles every
# Korean message, so the two stage scripts must keep their BOM all the way into
# the distribution copy.
Step 'payload encoding'
$stageScripts = @('install-stage.ps1', 'uninstall-stage.ps1')
$expectedMessages = @{ 'install-stage.ps1' = '설치가 완료되었습니다'; 'uninstall-stage.ps1' = '제거가 끝났습니다' }
$probe = Join-Path $Work 'codepage-probe.ps1'
$probeCode = @'
param([string]$File, [string]$Out)
$ast = [System.Management.Automation.Language.Parser]::ParseFile($File, [ref]$null, [ref]$null)
$values = $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.StringConstantExpressionAst] }, $true) |
    ForEach-Object { $_.Value }
[IO.File]::WriteAllText($Out, ($values -join "`n"), (New-Object Text.UTF8Encoding($false)))
'@
[IO.File]::WriteAllText($probe, $probeCode, (New-Object Text.UTF8Encoding($false)))
$ps51 = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
Require-File $ps51 | Out-Null
foreach ($name in $stageScripts) {
    $copy = Join-Path $payload $name
    $bytes = [IO.File]::ReadAllBytes($copy)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    if ($hasBom) { Write-Host ('  BOM kept in the payload copy: ' + $name) }
    else { Write-Host ('  FAIL payload copy lost the BOM: ' + $name); $failures += ('payload BOM ' + $name) }
    $parsed = Join-Path $Work ('parse-' + $name + '.txt')
    & $ps51 -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $probe $copy $parsed
    $text = [IO.File]::ReadAllText($parsed, [Text.Encoding]::UTF8)
    if ($text.Contains($expectedMessages[$name])) { Write-Host ('  PowerShell 5.1 reads the Korean text of ' + $name) }
    else { Write-Host ('  FAIL PowerShell 5.1 garbles ' + $name); $failures += ('encoding ' + $name) }
}

# --- payload of the previous commit (regression evidence) --------------------
# The previous installer, plugin merge code and its v1 index, used by the T5 and
# T7 steps below to show that they fail the new requirements.
Step 'previous build payload'
$oldCodePayload = Join-Path $Work 'payload-old-code'
Copy-Item -LiteralPath $payload -Destination $oldCodePayload -Recurse -Force
foreach ($name in 'install.cmd', 'uninstall.cmd', 'install-stage.ps1', 'uninstall-stage.ps1') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot ('fixtures\old\' + $name)) `
        -Destination (Join-Path $oldCodePayload $name) -Force
}
& $Python (Join-Path $PSScriptRoot 'fixtures\old\make_v1_index.py') `
    --in (Join-Path $pkg 'merge\index.json') --out (Join-Path $oldCodePayload 'ReXiuxianKoreanPatch\merge\index.json')
if ($LASTEXITCODE -ne 0) { $failures += 'v1 index fixture' }

# --- T3 ---------------------------------------------------------------------
Step 'T3 hook registration'
$t3 = Join-Path $Work 't3'
[IO.Directory]::CreateDirectory($t3) | Out-Null
$hooks = Join-Path $PSScriptRoot 't3\hooks'
Invoke-Csc 'library' (Join-Path $t3 'Targets.dll') @() @((Join-Path $hooks 'Targets.cs'))
Invoke-Csc 'library' (Join-Path $t3 'HooksOk.dll') @('/r:' + (Join-Path $t3 'Targets.dll')) @((Join-Path $hooks 'HooksOk.cs'))
Invoke-Csc 'library' (Join-Path $t3 'MissingTargets.dll') @() @((Join-Path $hooks 'MissingTargets.cs'))
Invoke-Csc 'library' (Join-Path $t3 'HooksMissing.dll') @('/r:' + (Join-Path $t3 'MissingTargets.dll')) @((Join-Path $hooks 'HooksMissing.cs'))
Invoke-Csc 'exe' (Join-Path $t3 'T3Test.exe') @() ($srcFiles + (Join-Path $PSScriptRoot 't3\Program.cs'))
Copy-Item -LiteralPath (Join-Path $refs 'Newtonsoft.Json.dll'), (Join-Path $refs '0Harmony.dll') `
    -Destination $t3 -Force
Remove-Item -LiteralPath (Join-Path $t3 'MissingTargets.dll') -Force
& (Join-Path $t3 'T3Test.exe')
if ($LASTEXITCODE -ne 0) { $failures += 'T3' }

# --- choice label font size (pure, no Unity runtime) -------------------------
Step 'choice label font size'
$choice = Join-Path $Work 'choice'
[IO.Directory]::CreateDirectory($choice) | Out-Null
Invoke-Csc 'exe' (Join-Path $choice 'ChoiceFitTest.exe') @() @(
    (Join-Path $srcDir 'ChoiceLabelFit.cs'),
    (Join-Path $PSScriptRoot 'choice\Program.cs'))
& (Join-Path $choice 'ChoiceFitTest.exe')
if ($LASTEXITCODE -ne 0) { $failures += 'choice label font size' }

# --- T7 ---------------------------------------------------------------------
Step 'T7 JSON merge'
$t7 = Join-Path $Work 't7'
[IO.Directory]::CreateDirectory($t7) | Out-Null
$driver = Join-Path $t7 'T7Driver.exe'
Invoke-Csc 'exe' $driver @() ($srcFiles + (Join-Path $PSScriptRoot 't7\Driver.cs'))
Require-File $TestNewtonsoft | Out-Null
Copy-Item -LiteralPath $TestNewtonsoft -Destination (Join-Path $t7 'Newtonsoft.Json.dll') -Force
$korean = Join-Path $pkg 'json'
$index = Join-Path $pkg 'merge\index.json'
$origDir = $t7
foreach ($file in Get-ChildItem -LiteralPath $Originals -Filter '*.json') {
    Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $t7 $file.Name) -Force
}

Write-Host '-- source tables (force merge path)'
& $driver --index $index --korean $korean --input $Originals --out (Join-Path $t7 'out-source') `
    --fail-out (Join-Path $t7 'out-fail')
if ($LASTEXITCODE -ne 0) { $failures += 'T7 driver (source)' }
& $Python (Join-Path $PSScriptRoot 't7\verify_merge.py') --index $index --korean $korean `
    --input $Originals --merged (Join-Path $t7 'out-source') --mode source
if ($LASTEXITCODE -ne 0) { $failures += 'T7 verify (source)' }

& $Python (Join-Path $PSScriptRoot 't7\verify_merge.py') --index $index --korean $korean `
    --input $Originals --merged (Join-Path $t7 'out-fail') --mode failure
if ($LASTEXITCODE -ne 0) { $failures += 'T7 verify (failure path)' }

Write-Host '-- simulated game update (new item, new field, reworded sentence)'
& $Python (Join-Path $PSScriptRoot 't7\make_modified.py') --orig $Originals --index $index --out (Join-Path $t7 'mod')
if ($LASTEXITCODE -ne 0) { $failures += 'T7 make_modified' }
& $driver --index $index --korean $korean --input (Join-Path $t7 'mod') --out (Join-Path $t7 'out-mod')
if ($LASTEXITCODE -ne 0) { $failures += 'T7 driver (modified)' }
& $Python (Join-Path $PSScriptRoot 't7\verify_merge.py') --index $index --korean $korean `
    --input (Join-Path $t7 'mod') --merged (Join-Path $t7 'out-mod') --mode modified
if ($LASTEXITCODE -ne 0) { $failures += 'T7 verify (modified)' }

Write-Host '-- previous merge code must fail the identifier case'
$oldDriver = Join-Path $t7 'T7OldDriver.exe'
Invoke-Csc 'exe' $oldDriver @() (@((Join-Path $PSScriptRoot 'fixtures\old\JsonMerge.cs')) + (Join-Path $PSScriptRoot 't7\Driver.cs'))
Copy-Item -LiteralPath $TestNewtonsoft -Destination (Join-Path $t7 'Newtonsoft.Json.dll') -Force
$oldIndex = Join-Path $oldCodePayload 'ReXiuxianKoreanPatch\merge\index.json'
& $oldDriver --index $oldIndex --korean $korean --input (Join-Path $t7 'mod') --out (Join-Path $t7 'out-mod-old')
if ($LASTEXITCODE -ne 0) { $failures += 'T7 old driver' }
& $Python (Join-Path $PSScriptRoot 't7\verify_merge.py') --index $index --korean $korean `
    --input (Join-Path $t7 'mod') --merged (Join-Path $t7 'out-mod-old') --mode modified
if ($LASTEXITCODE -ne 0) {
    Write-Host '  previous merge code fails the identifier case as expected'
} else {
    Write-Host '  FAIL the identifier case did not catch the previous merge code'
    $failures += 'T7 old code regression'
}

Write-Host '-- property names that differ only in case'
$caseDir = Join-Path $t7 'case'
$caseIn = Join-Path $caseDir 'input'
$caseKo = Join-Path $caseDir 'korean'
$caseOut = Join-Path $caseDir 'out'
$caseOutOld = Join-Path $caseDir 'out-old'
foreach ($d in $caseIn, $caseKo, $caseOut, $caseOutOld) { [IO.Directory]::CreateDirectory($d) | Out-Null }
$utf8 = New-Object Text.UTF8Encoding($false)
$caseGame = '{"items":[{"Name":"ZhangSan","name":"ZhangSan"}]}'
$caseKoreanText = '장삼'
[IO.File]::WriteAllText((Join-Path $caseIn 'CaseTable.json'), $caseGame, $utf8)
[IO.File]::WriteAllText((Join-Path $caseKo 'CaseTable.json'), '{"items":[{"Name":"' + $caseKoreanText + '","name":"' + $caseKoreanText + '"}]}', $utf8)
$sha = [Security.Cryptography.SHA256]::Create()
$hash = ((($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes('ZhangSan')))[0..7]) | ForEach-Object { $_.ToString('x2') }) -join ''
$sha.Dispose()
$caseIndexJson = '{"format":"rexiuxian-json-merge/2","files":{"CaseTable":{"sha256":"' + ('0' * 64) +
    '","length":0,"props":["Name"],"texts":{"' + $hash + '":"' + $caseKoreanText + '"}}}}'
$caseIndex = Join-Path $caseDir 'index.json'
[IO.File]::WriteAllText($caseIndex, $caseIndexJson, $utf8)
# The previous plugin only understands the v1 index (no property names), so it gets
# its own copy: every known source string is translated wherever it appears.
$caseIndexV1 = Join-Path $caseDir 'index-v1.json'
[IO.File]::WriteAllText($caseIndexV1, ('{"format":"rexiuxian-json-merge/1","files":{"CaseTable":{"length":0,"sha256":"' +
    ('0' * 64) + '","texts":{"' + $hash + '":"' + $caseKoreanText + '"}}}}'), $utf8)
$caseExpected = '{"items":[{"Name":"' + $caseKoreanText + '","name":"ZhangSan"}]}'
$caseExpectedOld = '{"items":[{"Name":"' + $caseKoreanText + '","name":"' + $caseKoreanText + '"}]}'
& $driver --index $caseIndex --korean $caseKo --input $caseIn --out $caseOut
if ($LASTEXITCODE -ne 0) { $failures += 'T7 case driver' }
$caseMerged = [IO.File]::ReadAllText((Join-Path $caseOut 'CaseTable.merge.json'), [Text.Encoding]::UTF8)
if ($caseMerged -ceq $caseExpected) {
    Write-Host '  the translated field is replaced and the case-only field keeps the game text'
} else {
    Write-Host ('  FAIL case-only property names: got ' + $caseMerged)
    $failures += 'T7 case-sensitive property names'
}
& $oldDriver --index $caseIndexV1 --korean $caseKo --input $caseIn --out $caseOutOld
if ($LASTEXITCODE -ne 0) {
    $failures += 'T7 case old driver'
} else {
    $caseMergedOld = [IO.File]::ReadAllText((Join-Path $caseOutOld 'CaseTable.merge.json'), [Text.Encoding]::UTF8)
    if ($caseMergedOld -ceq $caseExpectedOld) {
        Write-Host '  previous merge code merges the case-only field as expected'
    } else {
        Write-Host ('  FAIL previous merge code did not merge the case-only field as expected: got ' + $caseMergedOld)
        $failures += 'T7 case old code regression'
    }
}

# --- T5 ---------------------------------------------------------------------
Step 'T5 install / uninstall'
& (Join-Path $PSScriptRoot 't5\Test-InstallUninstall.ps1') -Payload $payload -OldPayload $oldPayload `
    -Scratch (Join-Path $Work 't5site') -OldCodePayload $oldCodePayload
if ($LASTEXITCODE -ne 0) { $failures += 'T5' }

Step 'summary'
if ($failures.Count -gt 0) {
    Write-Host ('FAILED: ' + ($failures -join ', '))
    exit 1
}
Write-Host 'ALL PASS'
exit 0
