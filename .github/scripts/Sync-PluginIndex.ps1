[CmdletBinding()]
param([switch] $Probe)
$ErrorActionPreference = 'Stop'
$owner = $env:GITHUB_REPOSITORY_OWNER
if ($owner -cne 'WayneXXDD') { throw 'Unexpected repository owner.' }
$githubHeaders = @{ Accept = 'application/vnd.github+json'; 'User-Agent' = 'WayneXXDD-DalamudPlugins'; 'Cache-Control' = 'no-cache' }
if (-not [string]::IsNullOrWhiteSpace($env:GH_TOKEN)) { $githubHeaders.Authorization = "Bearer $env:GH_TOKEN" }
. (Join-Path $PSScriptRoot 'Index-Checks.ps1')
$path = Join-Path $env:GITHUB_WORKSPACE 'pluginmaster.json'
$previous = @()
if (Test-Path -LiteralPath $path) { $previous = @(Get-Content -LiteralPath $path -Raw | ConvertFrom-Json) }
$noClippy = @(Read-DistributionJson NoClippy)
$reAction = @(Read-DistributionJson ReActionEX)
$dsr = @(Read-DistributionJson DSREyeLocator)
$portrait = @(Read-DistributionJson XIVPlugins)
$combo = @(Read-DistributionJson Combo)
$native = @(Read-DistributionJson NativeChatTabs)
$guildhest = @(Read-DistributionJson GuildhestQueue)
$buffOff = @(Read-DistributionJson RaidBuffOff)
$timer = @(Read-DistributionJson ComboTimer)
$qolBar = @(Read-DistributionJson QoLBar)
$bocchi = @(Read-DistributionJson BOCCHI)
$hunting = @(Read-DistributionJson AutomaticHuntingGlobal AutomaticHunting.json main)
$avarice = @(Read-DistributionJson Avarice)
$vote = @(Read-DistributionJson XIVoteck)
$party = @(Read-DistributionJson xivPartyIcons)
foreach ($check in @(
    @{ Entries = $noClippy; Id = 'NoClippy'; Minimum = '0.5.0.25' },
    @{ Entries = $reAction; Id = 'ReActionEx'; Minimum = '1.0.1.3' },
    @{ Entries = $dsr; Id = 'DSREyeLocator'; Minimum = '2.0.1.11' }
)) {
    if ($check.Entries.Count -ne 1 -or $check.Entries[0].InternalName -cne $check.Id -or [int]$check.Entries[0].DalamudApiLevel -ne 15 -or [version]$check.Entries[0].AssemblyVersion -lt [version]$check.Minimum) {
        throw "Invalid native-hook compatibility build: $($check.Id)."
    }
}
if ($portrait.Count -ne 1 -or $portrait[0].InternalName -cne 'PortraitFixer' -or [int]$portrait[0].DalamudApiLevel -ne 15 -or [version]$portrait[0].AssemblyVersion -lt [version]'1.0.1.8') { throw 'Expected the PortraitFixer compatibility build.' }
if ($qolBar.Count -ne 1 -or $qolBar[0].InternalName -cne 'WayneQoLBar' -or [int]$qolBar[0].DalamudApiLevel -ne 15 -or [version]$qolBar[0].AssemblyVersion -lt [version]'2.3.3.11') { throw 'Expected the Wayne QoLBar compatibility build.' }
if ($timer.Count -ne 1 -or $timer[0].InternalName -cne 'WayneComboTimer') { throw 'Expected Combo Timer.' }
if ($bocchi.Count -ne 1 -or $bocchi[0].InternalName -cne 'BOCCHI' -or [int]$bocchi[0].DalamudApiLevel -ne 15) { throw 'Expected the Wayne BOCCHI Global build.' }
if ($hunting.Count -ne 1 -or $hunting[0].InternalName -ne 'AutomaticHunting') { throw 'Expected AutomaticHunting.' }
if ($hunting[0].Name -cne 'AutomaticHunting Global' -or [version]$hunting[0].AssemblyVersion -lt [version]'2.4.5.3') { throw 'Expected the Global compatibility build.' }
if ($combo.Count -ne 2 -or ((@($combo.InternalName | Sort-Object) -join ',') -ne 'Oracle,XIVComboExpandedest')) { throw 'Expected Combo and Oracle.' }
if ($native.Count -ne 1 -or $native[0].InternalName -ne 'NativeChatTabs') { throw 'Expected Native Chat Tabs.' }
if ($guildhest.Count -ne 1 -or $guildhest[0].InternalName -ne 'GuildhestQueue') { throw 'Expected Guildhest Queue.' }
if ($buffOff.Count -ne 1 -or $buffOff[0].InternalName -ne 'RaidBuffOff') { throw 'Expected Raid Buff Off.' }
$bmrRelease = Invoke-RestMethod -Uri "https://api.github.com/repos/$owner/BossmodRebornCN/releases/latest" -Headers $githubHeaders
$bmrVersion = $bmrRelease.tag_name
if ($bmrRelease.draft -or $bmrRelease.prerelease -or $bmrVersion -notmatch '^\d+\.\d+\.\d+\.\d+$') { throw 'Expected a published version of the BossModReborn fork.' }
$bmrBase = "https://github.com/$owner/BossmodRebornCN/releases/download/$bmrVersion"
$bmrManifests = @($bmrRelease.assets | Where-Object { $_.name -ceq 'BossModReborn.json' -and $_.browser_download_url -ceq "$bmrBase/BossModReborn.json" })
$bmrPackages = @($bmrRelease.assets | Where-Object { $_.name -ceq 'latest.zip' -and $_.browser_download_url -ceq "$bmrBase/latest.zip" })
if ($bmrManifests.Count -ne 1 -or $bmrPackages.Count -ne 1 -or $bmrPackages[0].size -le 0) { throw 'BossModReborn release is missing its manifest or package.' }
$bmrResponse = (Invoke-WebRequest -Uri $bmrManifests[0].browser_download_url).Content
if ($bmrResponse -is [byte[]]) { $bmrResponse = [Text.Encoding]::UTF8.GetString($bmrResponse) }
$bmr = $bmrResponse | ConvertFrom-Json
if ($bmr.InternalName -cne 'BossModReborn' -or $bmr.AssemblyVersion -ne $bmrVersion -or [int]$bmr.DalamudApiLevel -ne 15) { throw 'BossModReborn package identity, version, or API does not match.' }
if ($bmr.DownloadLinkInstall -cne $bmrPackages[0].browser_download_url -or $bmr.DownloadLinkUpdate -cne $bmrPackages[0].browser_download_url) { throw 'BossModReborn download links do not match its verified release.' }
if ($avarice.Count -ne 1 -or $avarice[0].InternalName -cne 'Avarice' -or [int]$avarice[0].DalamudApiLevel -ne 15 -or [version]$avarice[0].AssemblyVersion -lt [version]'2.2.0.15') { throw 'Expected the v13-based Avarice Viper fix.' }
if ($vote.Count -ne 1 -or $vote[0].InternalName -cne 'WayneXIVoteck' -or [int]$vote[0].DalamudApiLevel -ne 15 -or [version]$vote[0].AssemblyVersion -lt [version]'0.1.2.0') { throw 'Expected the WayneXIVoteck plugin package.' }
if ($party.Count -ne 1 -or $party[0].InternalName -cne 'WaynePartyIcons' -or
    [int]$party[0].DalamudApiLevel -ne 15 -or [version]$party[0].AssemblyVersion -lt [version]'1.2.3.7') {
    throw 'Invalid PartyIcons manifest.'
}
$regular = $combo + $native + $guildhest + $buffOff + $hunting + @($bmr) + $timer + $bocchi + $qolBar + $portrait + $vote + $noClippy + $reAction + $dsr + $avarice + $party
$standalone = @('ZanFocus','PlateStudio','FriendPulse','SimpleTweaksPlugin','DalamudPlugins')
if ($Probe) {
    # A probe never writes the catalog or downloads a package. All changes require the full job.
    $extra = @(foreach ($repo in $standalone) { Read-DistributionJson $repo })
    $snapshot = @(($regular + $extra) | Sort-Object InternalName)
    $changed = ((ConvertTo-Json -InputObject $snapshot -Depth 30 -Compress) -cne (ConvertTo-Json -InputObject $previous -Depth 30 -Compress))
    if ($env:GITHUB_OUTPUT) { "changed=$($changed.ToString().ToLowerInvariant())" >> $env:GITHUB_OUTPUT }
    Write-Output "Manifest probe: $($snapshot.Count) entries, changed=$changed."
    return
}

& (Join-Path $PSScriptRoot 'Validate-ExternalPlugin.ps1') -Manifest $hunting[0]
$packageHashes = @{}
# Validate the manifest, build report and ZIP from the same distribution commit.
$standalonePlugins = foreach ($repositoryName in $standalone) {
    $name = switch -CaseSensitive ($repositoryName) {
        'SimpleTweaksPlugin' { 'WayneSimpleTweaks' }
        'DalamudPlugins' { 'NexusTranslate' }
        default { $repositoryName }
    }
    $ref = Invoke-RestMethod -Uri "https://api.github.com/repos/$owner/$repositoryName/git/ref/heads/plugin-repo" -Headers $githubHeaders
    $revision = $ref.object.sha
    if ($revision -cnotmatch '^[0-9a-f]{40}$') { throw "Cannot resolve $name release." }
    $base = "https://raw.githubusercontent.com/$owner/$repositoryName/$revision"
    $client = [Net.Http.HttpClient]::new()
    try {
        $rows = @($client.GetStringAsync("$base/build-manifest.json").GetAwaiter().GetResult() | ConvertFrom-Json)
        $report = $client.GetStringAsync("$base/validation-report.json").GetAwaiter().GetResult() | ConvertFrom-Json
        $payload = $client.GetByteArrayAsync("$base/plugins/$name/latest.zip").GetAwaiter().GetResult()
    } finally { $client.Dispose() }
    $manifest = $rows[0]
    if ($rows.Count -ne 1 -or $manifest.InternalName -cne $name -or [int]$manifest.DalamudApiLevel -ne 15 -or
        $manifest.AssemblyVersion -notmatch '^\d+\.\d+\.\d+\.\d+$' -or $report.InternalName -cne $name -or
        $report.AssemblyVersion -cne $manifest.AssemblyVersion -or $report.ZipSha256 -cne [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($payload))) {
        throw "Invalid $name release or package checksum."
    }
    $archive = [IO.Compression.ZipArchive]::new([IO.MemoryStream]::new($payload,$false), [IO.Compression.ZipArchiveMode]::Read)
    try {
        $expectedFiles = if ($name -ceq 'WayneSimpleTweaks') {
            @(
                'Decorations/xmashat.png'
                'images/icon.png'
                'KamiToolKit.dll'
                'LICENSE'
                'TweakPreviews/SortWorldList.png'
                'TweakPreviews/TooltipTweaks@BlueActionInfo.png'
                'TweakPreviews/TooltipTweaks@CraftingActionInfo.png'
                'TweakPreviews/TooltipTweaks@FoodStats.png'
                'TweakPreviews/TooltipTweaks@PaintingPreview.png'
                'TweakPreviews/UiAdjustments@BufflistVerticalGrowth.png'
                'TweakPreviews/UiAdjustments@LimitBreakAdjustments.png'
                'WayneSimpleTweaks.deps.json'
                'WayneSimpleTweaks.dll'
                'WayneSimpleTweaks.json'
            ) -join ','
        } elseif ($name -ceq 'NexusTranslate') {
            @(
                'Microsoft.IdentityModel.Abstractions.dll'
                'Microsoft.IdentityModel.JsonWebTokens.dll'
                'Microsoft.IdentityModel.Logging.dll'
                'Microsoft.IdentityModel.Tokens.dll'
                'NexusTranslate.deps.json'
                'NexusTranslate.dll'
                'NexusTranslate.json'
                'System.Security.Cryptography.ProtectedData.dll'
            ) -join ','
        } else { "$name.dll,$name.json" }
        if (($archive.Entries.FullName | Sort-Object) -join ',' -cne $expectedFiles -or
            $archive.GetEntry("$name.dll").Length -le 0) { throw "Invalid $name package." }
        $reader = [IO.StreamReader]::new($archive.GetEntry("$name.json").Open())
        try { $embedded = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
        if (($embedded | ConvertTo-Json -Depth 15) -cne ($manifest | ConvertTo-Json -Depth 15)) { throw "$name manifest mismatch." }
        $stream = $archive.GetEntry("$name.dll").Open()
        try { $dllHash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream)) } finally { $stream.Dispose() }
        if ($report.DllSha256 -cne $dllHash) { throw "$name DLL mismatch." }
    } finally { $archive.Dispose() }
    $packageHashes[$name] = $report.ZipSha256
    $manifest
}
$entries = @(($regular + $standalonePlugins) | Sort-Object InternalName)
if ($entries.Count -ne 22 -or ((@($entries.InternalName | Sort-Object) -join ',') -ne 'AutomaticHunting,Avarice,BOCCHI,BossModReborn,DSREyeLocator,FriendPulse,GuildhestQueue,NativeChatTabs,NexusTranslate,NoClippy,Oracle,PlateStudio,PortraitFixer,RaidBuffOff,ReActionEx,WayneComboTimer,WaynePartyIcons,WayneQoLBar,WayneSimpleTweaks,WayneXIVoteck,XIVComboExpandedest,ZanFocus')) { throw 'Plugin index is incomplete or duplicated.' }
foreach ($entry in $entries) {
    if ([version]$entry.AssemblyVersion -le [version]'0.0.0.0' -or [int]$entry.DalamudApiLevel -le 0) { throw 'Invalid version or API level.' }
    if ($entry.InternalName -eq 'AutomaticHunting') { continue } # Verified against the Global build release and ZIP above.
    if ($entry.InternalName -ceq 'BossModReborn') { continue } # Version and release asset URLs checked above.
    $repository = switch ($entry.InternalName) {
        'Avarice' { 'Avarice' }
        'WaynePartyIcons' { 'xivPartyIcons' }
        'NativeChatTabs' { 'NativeChatTabs' }
        'GuildhestQueue' { 'GuildhestQueue' }
        'RaidBuffOff' { 'RaidBuffOff' }
        'WayneComboTimer' { 'ComboTimer' }
        'BOCCHI' { 'BOCCHI' }
        'WayneQoLBar' { 'QoLBar' }
        'WayneSimpleTweaks' { 'SimpleTweaksPlugin' }
        'PortraitFixer' { 'XIVPlugins' }
        'FriendPulse' { 'FriendPulse' }
        'NexusTranslate' { 'DalamudPlugins' }
        'PlateStudio' { 'PlateStudio' }
        'ZanFocus' { 'ZanFocus' }
        'NoClippy' { 'NoClippy' }
        'ReActionEx' { 'ReActionEX' }
        'DSREyeLocator' { 'DSREyeLocator' }
        'WayneXIVoteck' { 'XIVoteck' }
        default { 'Combo' }
    }
    $expected = "https://raw.githubusercontent.com/$owner/$repository/plugin-repo/plugins/$($entry.InternalName)/latest.zip"
    if ($entry.InternalName -ceq 'WayneXIVoteck') {
        $expected = "https://raw.githubusercontent.com/$owner/XIVoteck/plugin-repo/plugins/WayneXIVoteck/$([version]$entry.AssemblyVersion).zip"
    }
    $downloadKeys = @('DownloadLinkInstall','DownloadLinkUpdate')
    if ($entry.InternalName -notin @('RaidBuffOff','WayneComboTimer','BOCCHI','WayneQoLBar','WayneSimpleTweaks','PortraitFixer','WayneXIVoteck','NoClippy','ReActionEx','DSREyeLocator','Avarice','WaynePartyIcons','ZanFocus','PlateStudio','FriendPulse','NexusTranslate')) { $downloadKeys += 'DownloadLinkTesting' }
    foreach ($key in $downloadKeys) {
        if ($entry.$key -ne $expected) { throw "Unexpected download URL for $($entry.InternalName)." }
    }
    if ($entry.InternalName -in @('NativeChatTabs','GuildhestQueue')) {
        if (-not $entry.IsTestingExclusive -or [int]$entry.TestingDalamudApiLevel -ne [int]$entry.DalamudApiLevel -or
            [version]$entry.TestingAssemblyVersion -ne [version]$entry.AssemblyVersion) { throw "Testing metadata is invalid for $($entry.InternalName)." }
    }
    if ($entry.InternalName -in @('RaidBuffOff','WayneComboTimer','BOCCHI','WayneQoLBar','WayneSimpleTweaks','PortraitFixer','WayneXIVoteck','NoClippy','ReActionEx','DSREyeLocator','Avarice','WaynePartyIcons','ZanFocus','PlateStudio','FriendPulse','NexusTranslate')) {
        if ($entry.IsTestingExclusive -or $entry.Name -match 'Testing' -or
            @($entry.PSObject.Properties.Name | Where-Object { $_ -in @('TestingAssemblyVersion','TestingDalamudApiLevel','DownloadLinkTesting') }).Count -ne 0) {
            throw "$($entry.InternalName) must use stable-channel metadata."
        }
    }
}
# Do not advertise an updated package until its exact client-facing URL serves the new build.
foreach ($entry in (Get-IndexChanges $previous $entries)) {
    if ($entry.InternalName -in @('AutomaticHunting','BossModReborn')) { continue } # Versioned release URLs checked above.
    if ($entry.InternalName -ceq 'ReActionEx') {
        $report = Read-DistributionJson ReActionEX validation-report.json
        if ($report.Plugin -cne 'ReActionEx' -or $report.Version -cne $entry.AssemblyVersion -or
            $report.ZipSha256 -notmatch '^[a-f0-9]{64}$') { throw 'ReActionEx release report mismatch.' }
        $packageHashes.ReActionEx = $report.ZipSha256
    }
    Confirm-PublicPackage $entry $packageHashes[$entry.InternalName]
}
[IO.File]::WriteAllText($path,(ConvertTo-Json -InputObject $entries -Depth 30) + [char]10,[Text.UTF8Encoding]::new($false))
Write-Output ('Validated index: ' + ($entries.InternalName -join ', '))
