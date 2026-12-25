#requires -Version 5.1
<#
  DSH profile compatibility fix — apply
  Aligns three @deepseek-ai dependencies in the profile package.json to the
  target host version (default 0.2.2-rc.5), then runs pnpm install.
  Does not touch bundle order, cordis.patch.yml or other plugins. Idempotent:
  the snapshot is created once and never overwritten; patching and installing
  can be re-run safely.

  Overrides (all optional):
    DSH_HOME             DSH home directory (default: %USERPROFILE%\.dsh)
    DSH_PROFILE_DIR      profile directory (default: %DSH_HOME%\profiles\desktop)
    DSH_NODE_EXECUTABLE  path to node.exe (default: bundled DSH Node, then PATH)
    DSH_PNPM_CJS         path to pnpm.cjs (default: bundled DSH pnpm, then PATH)
    DSH_TARGET_VERSION   target version for the three packages (default: 0.2.2-rc.5)
#>
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Resolve-DshCommand {
    param([string]$EnvPath, [string]$DefaultPath, [string]$CommandName)
    if ($EnvPath -and (Test-Path -LiteralPath $EnvPath)) { return $EnvPath }
    if ($DefaultPath -and (Test-Path -LiteralPath $DefaultPath)) { return $DefaultPath }
    $cmd = Get-Command $CommandName -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    return $null
}

$DshHome = if ($env:DSH_HOME) { $env:DSH_HOME } else { Join-Path $env:USERPROFILE '.dsh' }
$ProfileDir = if ($env:DSH_PROFILE_DIR) { $env:DSH_PROFILE_DIR } else { Join-Path $DshHome 'profiles\desktop' }
$SnapshotDir = Join-Path $ProfileDir '.compat-fix-snapshot'
$DshRuntime = Join-Path $env:LOCALAPPDATA 'Programs\DeepSeek Harness\resources\runtime\primary-runtime\dependencies'
$NodeExe = Resolve-DshCommand $env:DSH_NODE_EXECUTABLE (Join-Path $DshRuntime 'node\bin\node.exe') 'node'
$PnpmCjs = Resolve-DshCommand $env:DSH_PNPM_CJS (Join-Path $DshRuntime 'pnpm\bin\pnpm.cjs') 'pnpm'
$TargetVersion = if ($env:DSH_TARGET_VERSION) { $env:DSH_TARGET_VERSION } else { '0.2.2-rc.5' }
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$BackupFiles = @('package.json', 'pnpm-lock.yaml', 'pnpm-workspace.yaml', 'cordis.patch.yml')

Write-Host '=== DSH compatibility fix / apply ===' -ForegroundColor Cyan
Write-Host "profile: $ProfileDir"
Write-Host "target:  $TargetVersion"

if (-not (Test-Path -LiteralPath $ProfileDir)) { throw "Profile directory not found: $ProfileDir" }
if (-not $NodeExe) { throw 'node.exe not found. Set DSH_NODE_EXECUTABLE or add node to PATH.' }
if (-not $PnpmCjs) { throw 'pnpm.cjs not found. Set DSH_PNPM_CJS or add pnpm to PATH.' }
if (-not (Test-Path -LiteralPath (Join-Path $ProfileDir 'package.json'))) { throw "package.json not found in $ProfileDir" }

# ---------- 1) Snapshot (created once, never overwritten) ----------
if (-not (Test-Path -LiteralPath $SnapshotDir)) {
    New-Item -ItemType Directory -Path $SnapshotDir | Out-Null
    foreach ($f in $BackupFiles) {
        $src = Join-Path $ProfileDir $f
        if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $SnapshotDir $f) }
    }
    $meta = "created=" + (Get-Date -Format o) + "`ntarget=$TargetVersion`nreason=peer-range-mismatch"
    Set-Content -LiteralPath (Join-Path $SnapshotDir 'snapshot-meta.txt') -Value $meta -Encoding UTF8
    Write-Host "[1/4] Snapshot created: $SnapshotDir" -ForegroundColor Green
} else {
    Write-Host "[1/4] Snapshot already exists (kept, not overwritten): $SnapshotDir" -ForegroundColor Yellow
    Write-Host '      Run rollback first if you want a completely fresh apply.' -ForegroundColor Yellow
}

# ---------- 2) Patch package.json ----------
Write-Host '[2/4] Patching package.json ...' -ForegroundColor Cyan
& $NodeExe (Join-Path $Here 'patch-apply.js') --profile $ProfileDir --target-version $TargetVersion
if ($LASTEXITCODE -ne 0) { throw "patch-apply.js failed with exit code $LASTEXITCODE" }

# ---------- 3) Install ----------
Write-Host '[3/4] pnpm install (hoisted layout; may take several minutes, do not interrupt) ...' -ForegroundColor Cyan
$env:CI = '1'
$code = 1
Push-Location $ProfileDir
try {
    & $NodeExe $PnpmCjs install --config.confirm-modules-purge=false --reporter=append-only
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}
if ($code -ne 0) {
    Write-Host "pnpm install failed (exit $code). Run rollback.bat to restore." -ForegroundColor Red
    exit $code
}

# ---------- 4) Verify ----------
Write-Host '[4/4] Verifying ...' -ForegroundColor Cyan
& $NodeExe (Join-Path $Here 'verify.js') --profile $ProfileDir --target-version $TargetVersion
$vcode = $LASTEXITCODE
if ($vcode -ne 0) {
    Write-Host 'Verification failed. Run rollback.bat to restore.' -ForegroundColor Red
    exit $vcode
}

Write-Host ''
Write-Host 'apply finished. Restart DeepSeek Harness to load the new versions (this script does not restart it).' -ForegroundColor Green
Write-Host 'To undo: run rollback.bat' -ForegroundColor Gray
exit 0