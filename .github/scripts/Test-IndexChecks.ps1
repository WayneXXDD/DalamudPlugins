# Offline regression checks. No GitHub credentials, network calls or plugin execution.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Index-Checks.ps1')
function Assert-Rejected([scriptblock]$Test, [string]$Pattern) {
    try { & $Test } catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        return
    }
    throw "Expected rejection: $Pattern"
}
$v1 = [pscustomobject]@{ InternalName='Example'; AssemblyVersion='1.0.0.1'; DalamudApiLevel=15; DownloadLinkUpdate='mock' }
$v2 = $v1.PSObject.Copy()
$v2.AssemblyVersion = '1.0.0.2'
if (@(Get-IndexChanges @($v1) @($v1)).Count -ne 0) { throw 'Unexpected change.' }
if ((Get-IndexChanges @($v1) @($v2)).AssemblyVersion -cne '1.0.0.2') { throw 'Missed update.' }
Assert-Rejected { Get-IndexChanges @($v2) @($v1) } 'Refusing version downgrade'

# Nexus Translate keeps the same public URL between releases. In a mixed catalog,
# only the new version should be validated and a repeat sync must be a no-op.
$ntOld = [pscustomobject]@{
    InternalName='NexusTranslate'; AssemblyVersion='0.2.0.0'; DalamudApiLevel=15
    DownloadLinkUpdate='https://raw.githubusercontent.com/WayneXXDD/DalamudPlugins/plugin-repo/plugins/NexusTranslate/latest.zip'
}
# Cover skipped releases, fourth-component updates, catalog reordering and
# repeat syncs for every supported upgrade path, with the same latest.zip URL.
$ntReleases = foreach ($version in '0.2.0.0','0.3.0.0','0.3.0.1','0.3.0.2','0.3.0.3','0.3.0.4') {
    $release = $ntOld.PSObject.Copy()
    $release.AssemblyVersion = $version
    $release
}
foreach ($installed in $ntReleases) {
    foreach ($candidate in $ntReleases) {
        $from = [version]$installed.AssemblyVersion
        $to = [version]$candidate.AssemblyVersion
        if ($to -lt $from) {
            Assert-Rejected { Get-IndexChanges @($v1,$installed) @($candidate,$v1) } 'Refusing version downgrade: NexusTranslate'
            continue
        }
        $updates = @(Get-IndexChanges @($v1,$installed) @($candidate,$v1))
        if ($to -eq $from) {
            if ($updates.Count -ne 0) { throw "Repeated Nexus Translate update for $to." }
        } elseif ($updates.Count -ne 1 -or $updates[0].InternalName -cne 'NexusTranslate' -or
                  $updates[0].AssemblyVersion -cne $candidate.AssemblyVersion) {
            throw "Missed Nexus Translate update from $from to $to."
        }
    }
}

# Shadow the network command only within this test script.
function Invoke-WebRequest($Uri,$OutFile,$TimeoutSec,$MaximumRetryCount,$RetryIntervalSec) {
    if ($Uri -ne 'mock') { throw 'Unexpected network request.' }
    if (!$fixture) { throw 'Simulated network failure.' }
    $zip = [IO.Compression.ZipFile]::Open($OutFile, [IO.Compression.ZipArchiveMode]::Update)
    try {
        $writer = [IO.StreamWriter]::new($zip.CreateEntry('Example.json').Open())
        try { $writer.Write(($fixture | ConvertTo-Json)) } finally { $writer.Dispose() }
    } finally { $zip.Dispose() }
}
$fixture = $v1
Assert-Rejected { Confirm-PublicPackage $v2 } 'Public ZIP does not match'
$fixture = $v2
Assert-Rejected { Confirm-PublicPackage $v2 ('0' * 64) } 'digest mismatch'
Confirm-PublicPackage $v2
$fixture = $null
Assert-Rejected { Confirm-PublicPackage $v2 } 'Simulated network failure'
Write-Output 'PASS: unchanged, update, downgrade, stale CDN, checksum, valid package, offline.'
