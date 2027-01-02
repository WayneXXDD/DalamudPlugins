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
$ntNew = $ntOld.PSObject.Copy()
$ntNew.AssemblyVersion = '0.3.0.0'
$ntChanges = @(Get-IndexChanges @($v1,$ntOld) @($v1,$ntNew))
if ($ntChanges.Count -ne 1 -or $ntChanges[0].InternalName -cne 'NexusTranslate' -or
    $ntChanges[0].AssemblyVersion -cne $ntNew.AssemblyVersion) { throw 'Missed in-place Nexus Translate update.' }
if (@(Get-IndexChanges @($v1,$ntNew) @($v1,$ntNew)).Count) { throw 'Repeated Nexus Translate update.' }

# A maintenance update changes only the fourth component. Reordering the
# catalog must neither mask that update nor allow an older revision back in.
$ntPatch = $ntNew.PSObject.Copy()
$ntPatch.AssemblyVersion = '0.3.0.1'
$changes = @(Get-IndexChanges @($v1,$ntNew) @($ntPatch,$v1))
if ($changes.Count -ne 1 -or $changes[0].InternalName -cne 'NexusTranslate' -or
    $changes[0].AssemblyVersion -cne $ntPatch.AssemblyVersion) { throw 'Missed Nexus Translate revision.' }
Assert-Rejected { Get-IndexChanges @($ntPatch,$v1) @($v1,$ntNew) } 'Refusing version downgrade: NexusTranslate'

# Returning to the old menu is a forward release. A client already on the
# one-click build must get the chooser again without accepting a downgrade.
$ntRestore = $ntNew.PSObject.Copy()
$ntRestore.AssemblyVersion = '0.3.0.2'
foreach ($installed in @($ntNew, $ntPatch)) {
    $updates = @(Get-IndexChanges @($installed, $v1) @($ntRestore, $v1))
    if ($updates.Count -ne 1 -or $updates[0].AssemblyVersion -cne $ntRestore.AssemblyVersion) {
        throw 'Missed Nexus Translate restoration build.'
    }
}
Assert-Rejected { Get-IndexChanges @($ntRestore) @($ntPatch) } 'Refusing version downgrade: NexusTranslate'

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
