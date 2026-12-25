[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$owner = $env:GITHUB_REPOSITORY_OWNER
if ([string]::IsNullOrWhiteSpace($owner)) { throw 'Missing repository owner.' }
$noClippyUrl = "https://raw.githubusercontent.com/$owner/NoClippy/plugin-repo/build-manifest.json"
$reActionUrl = "https://raw.githubusercontent.com/$owner/ReActionEX/plugin-repo/build-manifest.json"
$dsrUrl = "https://raw.githubusercontent.com/$owner/DSREyeLocator/plugin-repo/build-manifest.json"
$noClippy = @((Invoke-WebRequest -Uri $noClippyUrl).Content | ConvertFrom-Json)
$reAction = @((Invoke-WebRequest -Uri $reActionUrl).Content | ConvertFrom-Json)
$dsr = @((Invoke-WebRequest -Uri $dsrUrl).Content | ConvertFrom-Json)
foreach ($check in @(
    @{ Entries = $noClippy; Id = 'NoClippy'; Minimum = '0.5.0.25' },
    @{ Entries = $reAction; Id = 'ReActionEx'; Minimum = '1.0.1.3' },
    @{ Entries = $dsr; Id = 'DSREyeLocator'; Minimum = '2.0.1.11' }
)) {
    if ($check.Entries.Count -ne 1 -or $check.Entries[0].InternalName -cne $check.Id -or [int]$check.Entries[0].DalamudApiLevel -ne 15 -or [version]$check.Entries[0].AssemblyVersion -lt [version]$check.Minimum) {
        throw "Invalid native-hook compatibility build: $($check.Id)."
    }
}
$portraitUrl = "https://raw.githubusercontent.com/$owner/XIVPlugins/plugin-repo/build-manifest.json"
$portrait = @((Invoke-WebRequest -Uri $portraitUrl).Content | ConvertFrom-Json)
if ($portrait.Count -ne 1 -or $portrait[0].InternalName -cne 'PortraitFixer' -or [int]$portrait[0].DalamudApiLevel -ne 15 -or [version]$portrait[0].AssemblyVersion -lt [version]'1.0.1.8') { throw 'Expected the PortraitFixer compatibility build.' }
$comboUrl = "https://raw.githubusercontent.com/$owner/Combo/plugin-repo/build-manifest.json"
$nativeUrl = "https://raw.githubusercontent.com/$owner/NativeChatTabs/plugin-repo/build-manifest.json"
$guildhestUrl = "https://raw.githubusercontent.com/$owner/GuildhestQueue/plugin-repo/build-manifest.json"
$buffOffUrl = "https://raw.githubusercontent.com/$owner/RaidBuffOff/plugin-repo/build-manifest.json"
$bocchiUrl = "https://raw.githubusercontent.com/$owner/BOCCHI/plugin-repo/build-manifest.json"
$timerUrl = "https://raw.githubusercontent.com/$owner/ComboTimer/plugin-repo/build-manifest.json"
$qolBarUrl = "https://raw.githubusercontent.com/$owner/QoLBar/plugin-repo/build-manifest.json"
$avariceUrl = "https://raw.githubusercontent.com/$owner/Avarice/plugin-repo/build-manifest.json"
$voteUrl = "https://raw.githubusercontent.com/$owner/XIVoteck/plugin-repo/build-manifest.json"
$huntingUrl = "https://raw.githubusercontent.com/$owner/AutomaticHuntingGlobal/main/AutomaticHunting.json"
$combo = @((Invoke-WebRequest -Uri $comboUrl).Content | ConvertFrom-Json)
$native = @((Invoke-WebRequest -Uri $nativeUrl).Content | ConvertFrom-Json)
$guildhest = @((Invoke-WebRequest -Uri $guildhestUrl).Content | ConvertFrom-Json)
$buffOff = @((Invoke-WebRequest -Uri $buffOffUrl).Content | ConvertFrom-Json)
$timer = @((Invoke-WebRequest -Uri $timerUrl).Content | ConvertFrom-Json)
$qolBar = @((Invoke-WebRequest -Uri $qolBarUrl).Content | ConvertFrom-Json)
if ($qolBar.Count -ne 1 -or $qolBar[0].InternalName -cne 'WayneQoLBar' -or [int]$qolBar[0].DalamudApiLevel -ne 15 -or [version]$qolBar[0].AssemblyVersion -lt [version]'2.3.3.11') { throw 'Expected the Wayne QoLBar compatibility build.' }
if ($timer.Count -ne 1 -or $timer[0].InternalName -cne 'WayneComboTimer') { throw 'Expected Combo Timer.' }
$bocchi = @((Invoke-WebRequest -Uri $bocchiUrl).Content | ConvertFrom-Json)
if ($bocchi.Count -ne 1 -or $bocchi[0].InternalName -cne 'BOCCHI' -or [int]$bocchi[0].DalamudApiLevel -ne 15) { throw 'Expected the Wayne BOCCHI Global build.' }
$hunting = @((Invoke-WebRequest -Uri $huntingUrl).Content | ConvertFrom-Json)
if ($hunting.Count -ne 1 -or $hunting[0].InternalName -ne 'AutomaticHunting') { throw 'Expected AutomaticHunting.' }
if ($hunting[0].Name -cne 'AutomaticHunting Global' -or [version]$hunting[0].AssemblyVersion -lt [version]'2.4.5.3') { throw 'Expected the Global compatibility build.' }
& (Join-Path $PSScriptRoot 'Validate-ExternalPlugin.ps1') -Manifest $hunting[0]
if ($combo.Count -ne 2 -or ((@($combo.InternalName | Sort-Object) -join ',') -ne 'Oracle,XIVComboExpandedest')) { throw 'Expected Combo and Oracle.' }
if ($native.Count -ne 1 -or $native[0].InternalName -ne 'NativeChatTabs') { throw 'Expected Native Chat Tabs.' }
if ($guildhest.Count -ne 1 -or $guildhest[0].InternalName -ne 'GuildhestQueue') { throw 'Expected Guildhest Queue.' }
if ($buffOff.Count -ne 1 -or $buffOff[0].InternalName -ne 'RaidBuffOff') { throw 'Expected Raid Buff Off.' }
$githubHeaders = @{ Accept = 'application/vnd.github+json'; 'User-Agent' = 'WayneXXDD-DalamudPlugins' }
if (-not [string]::IsNullOrWhiteSpace($env:GH_TOKEN)) { $githubHeaders.Authorization = "Bearer $env:GH_TOKEN" }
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
$avarice = @((Invoke-WebRequest -Uri $avariceUrl).Content | ConvertFrom-Json)
if ($avarice.Count -ne 1 -or $avarice[0].InternalName -cne 'Avarice' -or [int]$avarice[0].DalamudApiLevel -ne 15 -or [version]$avarice[0].AssemblyVersion -lt [version]'2.2.0.15') { throw 'Expected the v13-based Avarice Viper fix.' }
$vote = @((Invoke-WebRequest -Uri $voteUrl).Content | ConvertFrom-Json)
if ($vote.Count -ne 1 -or $vote[0].InternalName -cne 'WayneXIVoteck' -or [int]$vote[0].DalamudApiLevel -ne 15 -or [version]$vote[0].AssemblyVersion -lt [version]'0.1.2.0') { throw 'Expected the WayneXIVoteck plugin package.' }
$partyUrl = "https://raw.githubusercontent.com/$owner/xivPartyIcons/plugin-repo/build-manifest.json"
$party = @(Invoke-RestMethod -Uri $partyUrl | ForEach-Object { $_ })
if ($party.Count -ne 1 -or $party[0].InternalName -cne 'WaynePartyIcons' -or
    [int]$party[0].DalamudApiLevel -ne 15 -or [version]$party[0].AssemblyVersion -lt [version]'1.2.3.7') {
    throw 'Invalid PartyIcons manifest.'
}
# Validate the manifest, build report and ZIP from the same distribution commit.
$standalonePlugins = foreach ($repositoryName in @('ZanFocus','PlateStudio','SimpleTweaksPlugin')) {
    $name = if ($repositoryName -ceq 'SimpleTweaksPlugin') { 'WayneSimpleTweaks' } else { $repositoryName }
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
    $manifest
}
$entries = @(@($combo) + @($native) + @($guildhest) + @($buffOff) + @($hunting) + @($bmr) + @($timer) + @($bocchi) + @($qolBar) + @($portrait) + @($vote) + @($noClippy) + @($reAction) + @($dsr) + @($avarice) + @($party) + @($standalonePlugins) | Sort-Object InternalName)
if ($entries.Count -ne 20 -or ((@($entries.InternalName | Sort-Object) -join ',') -ne 'AutomaticHunting,Avarice,BOCCHI,BossModReborn,DSREyeLocator,GuildhestQueue,NativeChatTabs,NoClippy,Oracle,PlateStudio,PortraitFixer,RaidBuffOff,ReActionEx,WayneComboTimer,WaynePartyIcons,WayneQoLBar,WayneSimpleTweaks,WayneXIVoteck,XIVComboExpandedest,ZanFocus')) { throw 'Plugin index is incomplete or duplicated.' }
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
    if ($entry.InternalName -notin @('RaidBuffOff','WayneComboTimer','BOCCHI','WayneQoLBar','WayneSimpleTweaks','PortraitFixer','WayneXIVoteck','NoClippy','ReActionEx','DSREyeLocator','Avarice','WaynePartyIcons','ZanFocus','PlateStudio')) { $downloadKeys += 'DownloadLinkTesting' }
    foreach ($key in $downloadKeys) {
        if ($entry.$key -ne $expected) { throw "Unexpected download URL for $($entry.InternalName)." }
    }
    if ($entry.InternalName -in @('NativeChatTabs','GuildhestQueue')) {
        if (-not $entry.IsTestingExclusive -or [int]$entry.TestingDalamudApiLevel -ne [int]$entry.DalamudApiLevel -or
            [version]$entry.TestingAssemblyVersion -ne [version]$entry.AssemblyVersion) { throw "Testing metadata is invalid for $($entry.InternalName)." }
    }
    if ($entry.InternalName -in @('RaidBuffOff','WayneComboTimer','BOCCHI','WayneQoLBar','WayneSimpleTweaks','PortraitFixer','WayneXIVoteck','NoClippy','ReActionEx','DSREyeLocator','Avarice','WaynePartyIcons','ZanFocus','PlateStudio')) {
        if ($entry.IsTestingExclusive -or $entry.Name -match 'Testing' -or
            @($entry.PSObject.Properties.Name | Where-Object { $_ -in @('TestingAssemblyVersion','TestingDalamudApiLevel','DownloadLinkTesting') }).Count -ne 0) {
            throw "$($entry.InternalName) must use stable-channel metadata."
        }
    }
}
$path = Join-Path $env:GITHUB_WORKSPACE 'pluginmaster.json'
if (Test-Path -LiteralPath $path) {
    $previous = @(Get-Content -LiteralPath $path -Raw | ConvertFrom-Json)
    foreach ($entry in $entries) {
        $old = $previous | Where-Object InternalName -eq $entry.InternalName | Select-Object -First 1
        if ($old -and [version]$entry.AssemblyVersion -lt [version]$old.AssemblyVersion) { throw "Refusing version downgrade: $($entry.InternalName)." }
    }
}
[IO.File]::WriteAllText($path,(ConvertTo-Json -InputObject $entries -Depth 30) + [char]10,[Text.UTF8Encoding]::new($false))
Write-Output ('Validated index: ' + ($entries.InternalName -join ', '))
