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
