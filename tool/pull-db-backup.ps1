[CmdletBinding()]
param(
  [string]$Repo = 'salahaldensherief/playspot_V2',
  [string]$Workflow = 'db-backup.yml',
  [string]$Branch = 'main',
  [string]$ArtifactName = 'db-backup',
  [string]$OneDriveDest = $(if ($env:OneDrive) { Join-Path $env:OneDrive 'KAZMO\db-backups' } else { '' }),
  [string]$LocalDest = 'D:\PlaySpotWork\backups\durable',
  [string]$LogPath = 'D:\PlaySpotWork\backups\pull.log'
)

$ErrorActionPreference = 'Stop'

function Write-PullLog {
  param(
    [string]$RunId,
    [string]$Archive,
    [string]$Sha256,
    [string]$Destinations,
    [string]$Result
  )
  $logDir = Split-Path -Path $LogPath -Parent
  if ($logDir -and -not (Test-Path $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
  }
  $ts = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
  $line = "$ts | run=$RunId | archive=$Archive | sha256=$Sha256 | dests=$Destinations | result=$Result"
  Add-Content -Path $LogPath -Value $line -Encoding UTF8
  Write-Output $line
}

function Get-ExpectedSha256 {
  param([string]$ShaFilePath)
  $raw = (Get-Content -Path $ShaFilePath -Raw).Trim()
  if (-not $raw) {
    throw "Empty sha256 file: $ShaFilePath"
  }
  return ($raw -split '\s+')[0].ToLowerInvariant()
}

function Test-ArchiveAtDest {
  param(
    [string]$Dest,
    [string]$ArchiveName,
    [string]$SumName,
    [string]$ExpectedSha
  )
  $arcPath = Join-Path $Dest $ArchiveName
  $sumPath = Join-Path $Dest $SumName
  if (-not (Test-Path $arcPath) -or -not (Test-Path $sumPath)) {
    return $false
  }
  $actual = (Get-FileHash -Path $arcPath -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($ExpectedSha -and $actual -ne $ExpectedSha) {
    throw "Existing archive hash mismatch at $arcPath (expected $ExpectedSha, got $actual)"
  }
  $recorded = Get-ExpectedSha256 -ShaFilePath $sumPath
  return ($actual -eq $recorded)
}

# Build destination list (Option A: OneDrive + local durable folder)
$destinations = @()
if ($OneDriveDest -and $env:OneDrive -and (Test-Path $env:OneDrive)) {
  $destinations += $OneDriveDest
} elseif ($OneDriveDest -and (Test-Path (Split-Path -Path $OneDriveDest -Parent))) {
  $destinations += $OneDriveDest
}
if ($LocalDest) {
  $destinations += $LocalDest
}
$destinations = $destinations | Select-Object -Unique
$destSummary = ($destinations -join ';')

if ($destinations.Count -eq 0) {
  Write-PullLog -RunId 'none' -Archive 'none' -Sha256 'none' -Destinations 'none' -Result 'FAIL:no_valid_destination'
  exit 1
}

# 1. Verify gh CLI and authentication
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
  Write-PullLog -RunId 'none' -Archive 'none' -Sha256 'none' -Destinations $destSummary -Result 'FAIL:gh_not_installed'
  Write-Error 'GitHub CLI (gh) is not installed or not on PATH.'
  exit 1
}

$prevPref = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$null = & gh auth status 2>&1
$authExit = $LASTEXITCODE
$ErrorActionPreference = $prevPref
if ($authExit -ne 0) {
  Write-PullLog -RunId 'none' -Archive 'none' -Sha256 'none' -Destinations $destSummary -Result 'FAIL:gh_not_authenticated'
  Write-Error 'GitHub CLI is not authenticated. Run "gh auth login" and retry.'
  exit 1
}

# 2. Find newest successful db-backup run on main
$prevPref = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$runJson = (& gh run list -R $Repo -w $Workflow -b $Branch -s success -L 1 --json databaseId 2>&1 | Out-String).Trim()
$listExit = $LASTEXITCODE
$ErrorActionPreference = $prevPref
if ($listExit -ne 0) {
  Write-PullLog -RunId 'none' -Archive 'none' -Sha256 'none' -Destinations $destSummary -Result "FAIL:gh_run_list_exit_$listExit"
  Write-Error "Failed to list workflow runs: $runJson"
  exit 1
}

$runs = @($runJson | ConvertFrom-Json)
if ($runs.Count -eq 0 -or -not $runs[0].databaseId) {
  Write-PullLog -RunId 'none' -Archive 'none' -Sha256 'none' -Destinations $destSummary -Result 'FAIL:no_successful_run_found'
  Write-Error "No successful $Workflow run found on branch $Branch in $Repo."
  exit 1
}
$runId = [string]$runs[0].databaseId

# Fast idempotency check: if pull.log already recorded this runId and all destinations still have valid files, skip download
if (Test-Path $LogPath) {
  $prevMatch = Get-Content -Path $LogPath |
    Where-Object { $_ -match "\|\s*run=$([regex]::Escape($runId))\s*\|" -and $_ -match 'result=(LANDED|SKIPPED_ALREADY_PRESENT)' } |
    Select-Object -Last 1
  if ($prevMatch) {
    $arcMatch = [regex]::Match($prevMatch, 'archive=([^\s|]+)')
    $shaMatch = [regex]::Match($prevMatch, 'sha256=([0-9a-f]{64})')
    if ($arcMatch.Success -and $shaMatch.Success) {
      $knownArchive = $arcMatch.Groups[1].Value
      $knownSha = $shaMatch.Groups[1].Value
      $knownSum = $knownArchive -replace '\.tar\.gz\.age$', '.sha256'
      $allHaveIt = $true
      foreach ($dest in $destinations) {
        if (-not (Test-ArchiveAtDest -Dest $dest -ArchiveName $knownArchive -SumName $knownSum -ExpectedSha $knownSha)) {
          $allHaveIt = $false
          break
        }
      }
      if ($allHaveIt) {
        Write-PullLog -RunId $runId -Archive $knownArchive -Sha256 $knownSha -Destinations $destSummary -Result 'SKIPPED_ALREADY_PRESENT'
        exit 0
      }
    }
  }
}

# 3. Download artifact to a throwaway temp folder and verify sha256
$tempDir = Join-Path $env:TEMP ("kazmo-db-backup-pull-" + $runId + "-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null

$archiveName = 'unknown'
$expectedSha = 'unknown'

try {
  $prevPref = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $dlOut = (& gh run download $runId -R $Repo -n $ArtifactName -D $tempDir 2>&1 | Out-String).Trim()
  $dlExit = $LASTEXITCODE
  $ErrorActionPreference = $prevPref
  if ($dlExit -ne 0) {
    throw "gh run download failed (exit $dlExit): $dlOut"
  }

  $arcFiles = @(Get-ChildItem -Path $tempDir -Filter 'ps-backup-*.tar.gz.age')
  $sumFiles = @(Get-ChildItem -Path $tempDir -Filter 'ps-backup-*.sha256')
  if ($arcFiles.Count -ne 1 -or $sumFiles.Count -ne 1) {
    throw "Expected 1 archive and 1 sha256 file in artifact, found $($arcFiles.Count) archive(s) and $($sumFiles.Count) sha256 file(s)."
  }

  $arcFile = $arcFiles[0]
  $sumFile = $sumFiles[0]
  $archiveName = $arcFile.Name
  $sumName = $sumFile.Name

  $expectedSha = Get-ExpectedSha256 -ShaFilePath $sumFile.FullName
  $actualSha = (Get-FileHash -Path $arcFile.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actualSha -ne $expectedSha) {
    throw "Downloaded archive checksum mismatch (expected $expectedSha, got $actualSha)"
  }

  # 4. Copy into each destination without overwriting existing archives, and re-hash after each copy
  $copiedAny = $false
  foreach ($dest in $destinations) {
    if (-not (Test-Path $dest)) {
      New-Item -ItemType Directory -Force -Path $dest | Out-Null
    }
    if (Test-ArchiveAtDest -Dest $dest -ArchiveName $archiveName -SumName $sumName -ExpectedSha $expectedSha) {
      continue
    }

    $destArc = Join-Path $dest $archiveName
    $destSum = Join-Path $dest $sumName
    if (Test-Path $destArc) {
      $existingSha = (Get-FileHash -Path $destArc -Algorithm SHA256).Hash.ToLowerInvariant()
      if ($existingSha -ne $expectedSha) {
        throw "Refusing to overwrite existing archive $destArc with different hash ($existingSha vs $expectedSha)"
      }
    }

    $tmpArc = "$destArc.tmp"
    $tmpSum = "$destSum.tmp"
    if (Test-Path $tmpArc) { Remove-Item -Path $tmpArc -Force }
    if (Test-Path $tmpSum) { Remove-Item -Path $tmpSum -Force }

    Copy-Item -Path $arcFile.FullName -Destination $tmpArc -Force
    Copy-Item -Path $sumFile.FullName -Destination $tmpSum -Force

    $copiedSha = (Get-FileHash -Path $tmpArc -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($copiedSha -ne $expectedSha) {
      Remove-Item -Path $tmpArc, $tmpSum -Force -ErrorAction SilentlyContinue
      throw "Post-copy checksum mismatch at $dest (expected $expectedSha, got $copiedSha)"
    }

    Move-Item -Path $tmpArc -Destination $destArc -Force
    Move-Item -Path $tmpSum -Destination $destSum -Force

    $finalSha = (Get-FileHash -Path $destArc -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($finalSha -ne $expectedSha) {
      throw "Final checksum mismatch at $destArc (expected $expectedSha, got $finalSha)"
    }
    $copiedAny = $true
  }

  $result = if ($copiedAny) { 'LANDED' } else { 'SKIPPED_ALREADY_PRESENT' }
  Write-PullLog -RunId $runId -Archive $archiveName -Sha256 $expectedSha -Destinations $destSummary -Result $result
  exit 0
} catch {
  $msg = ($_.Exception.Message -replace '[\r\n]+', ' ').Trim()
  Write-PullLog -RunId $runId -Archive $archiveName -Sha256 $expectedSha -Destinations $destSummary -Result "FAIL:$msg"
  Write-Error $msg
  exit 1
} finally {
  if (Test-Path $tempDir) {
    Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
  }
}
