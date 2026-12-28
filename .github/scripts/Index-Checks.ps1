# Read small manifests via GitHub rather than the independently cached raw CDN.
function Read-DistributionJson([string]$Repository, [string]$File='build-manifest.json', [string]$Ref='plugin-repo') {
    $uri = "https://api.github.com/repos/$owner/$Repository/contents/${File}?ref=$Ref"
    $blob = Invoke-RestMethod -Uri $uri -Headers $githubHeaders -TimeoutSec 30 -MaximumRetryCount 1 -RetryIntervalSec 3
    if ($blob.type -cne 'file' -or $blob.encoding -cne 'base64' -or !$blob.content) {
        throw "Unavailable manifest: $Repository/$File."
    }
    $json = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($blob.content)).TrimStart([char]0xfeff)
    $json | ConvertFrom-Json
}

function Get-IndexChanges([array]$Previous, [array]$Entries) {
    foreach ($entry in $Entries) {
        $old = $Previous | Where-Object InternalName -eq $entry.InternalName | Select-Object -First 1
        if ($old -and [version]$entry.AssemblyVersion -lt [version]$old.AssemblyVersion) {
            throw "Refusing version downgrade: $($entry.InternalName)."
        }
        if (!$old -or ($entry | ConvertTo-Json -Depth 30 -Compress) -cne ($old | ConvertTo-Json -Depth 30 -Compress)) {
            $entry
        }
    }
}

function Confirm-PublicPackage($Entry, [string]$ExpectedHash) {
    # Use exactly the URL in the validated catalog, without a cache-busting query.
    # Never pass GH_TOKEN to the CDN or execute/extract DLLs from this response.
    $name = $Entry.InternalName
    $file = [IO.Path]::GetTempFileName()
    try {
        Invoke-WebRequest -Uri $Entry.DownloadLinkUpdate -OutFile $file -TimeoutSec 60 -MaximumRetryCount 1 -RetryIntervalSec 3
        if ($ExpectedHash -and (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $ExpectedHash) {
            throw "Public ZIP digest mismatch for $name. Keeping the current index until the CDN catches up."
        }
        $zip = [IO.Compression.ZipFile]::OpenRead($file)
        try {
            $metadata = @($zip.Entries | Where-Object FullName -ceq "$name.json")
            if ($metadata.Count -ne 1 -or $metadata[0].Length -gt 1MB) { throw "Missing or invalid metadata for $name." }
            $reader = [IO.StreamReader]::new($metadata[0].Open())
            try { $inside = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
            if ($inside.InternalName -cne $name -or $inside.AssemblyVersion -cne $Entry.AssemblyVersion -or
                [int]$inside.DalamudApiLevel -ne [int]$Entry.DalamudApiLevel) {
                throw "Public ZIP does not match $name $($Entry.AssemblyVersion). Keeping the current index."
            }
        } finally { $zip.Dispose() }
    } finally { [IO.File]::Delete($file) }
    Write-Output "Public ZIP verified: $name $($Entry.AssemblyVersion)"
}
