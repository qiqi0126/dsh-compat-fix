#requires -Version 5.1
<#
  DSH profile compatibility fix — rollback
  Restores package.json / pnpm-lock.yaml / pnpm-workspace.yaml /
  cordis.patch.yml from .compat-fix-snapshot, then reinstalls from the restored
  lockfile. Idempotent and safe to repeat.

  Overrides (all optional): DSH_HOME, DSH_PROFILE_DIR, DSH_NODE_EXECUTABLE,
  DSH_PNPM_CJS, DSH_TARGET_VERSION (see apply.ps1).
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

Write-Host '=== DSH compatibility fix / rollback ===' -ForegroundColor Cyan
Write-Host "profile: $ProfileDir"

if (-not (Test-Path -LiteralPath $SnapshotDir)) {
    Write-Host '[1/3] No snapshot found: apply has never run, nothing to roll back.' -ForegroundColor Green
    exit 0
}
if (-not $NodeExe) { throw 'node.exe not found. Set DSH_NODE_EXECUTABLE or add node to PATH.' }
if (-not $PnpmCjs) { throw 'pnpm.cjs not found. Set DSH_PNPM_CJS or add pnpm to PATH.' }

# ---------- 1) Restore files ----------
Write-Host "[1/3] Restoring files from snapshot: $SnapshotDir" -ForegroundColor Cyan
$restored = 0
foreach ($f in $BackupFiles) {
    $bak = Join-Path $SnapshotDir $f
    $dst = Join-Path $ProfileDir $f
    if (Test-Path -LiteralPath $bak) {
        Copy-Item -LiteralPath $bak -Destination $dst -Force
        Write-Host "      restored $f" -ForegroundColor Gray
        $restored++
    } else {
        Write-Host "      snapshot has no $f, skipped" -ForegroundColor Yellow
    }
}
if ($restored -eq 0) { throw 'Snapshot is empty; rollback aborted.' }

# ---------- 2) Reinstall from the restored lockfile ----------
Write-Host '[2/3] pnpm install --frozen-lockfile ...' -ForegroundColor Cyan
$env:CI = '1'
$code = 1
Push-Location $ProfileDir
try {
    & $NodeExe $PnpmCjs install --frozen-lockfile --config.confirm-modules-purge=false --reporter=append-only
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}
if ($code -ne 0) {
    Write-Host "pnpm install --frozen-lockfile failed (exit $code)." -ForegroundColor Red
    Write-Host 'Files were restored; re-run pnpm install --frozen-lockfile manually in the profile directory if needed.' -ForegroundColor Yellow
    exit $code
}

# ---------- 3) Report ----------
Write-Host '[3/3] Post-rollback state ...' -ForegroundColor Cyan
& $NodeExe (Join-Path $Here 'verify.js') --baseline --profile $ProfileDir --target-version $TargetVersion

Write-Host ''
Write-Host 'rollback finished. Restart DeepSeek Harness to return to the old versions (this script does not restart it).' -ForegroundColor Green
Write-Host 'The snapshot is kept in .compat-fix-snapshot (repeat rollback is safe; delete manually once confirmed).' -ForegroundColor Gray
exit 0