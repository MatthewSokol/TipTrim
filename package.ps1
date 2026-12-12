# Builds dist\TipTrim-<version>.zip for uploading to CurseForge. The version comes from the vX.Y.Z tag on HEAD
# and fills the .toc's @project-version@ (the BigWigs packager does the same from the tag).
# Test build from an untagged commit: -Version 1.2.3-test
# The zip holds one top-level TipTrim/ folder. Lessons from earlier releases (WaterboyReimagined\release.ps1):
# entries use forward slashes (Compress-Archive on Windows PowerShell 5.1 writes backslashes) and are dated
# 00:00 UTC of today, like the commits, so the zip doesn't show when you worked.
param([string]$Version)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$src = Join-Path $PSScriptRoot "TipTrim"

$tag = $null
if (-not $Version) {
    # git writes to stderr on an untagged commit, which "Stop" would turn into an error
    $ErrorActionPreference = "Continue"
    $tag = git -C $PSScriptRoot describe --tags --exact-match --match "v[0-9]*.[0-9]*.[0-9]*" --exclude "*-*" 2>$null
    $ErrorActionPreference = "Stop"
    if (-not $tag) { Write-Error "HEAD has no release tag. Tag the release on main first (git tag vX.Y.Z), or pass -Version for a test build."; exit 1 }
    $Version = $tag -replace "^v", ""
}
$tocVersion = if ($tag) { $tag } else { $Version }

$dist = Join-Path $PSScriptRoot "dist"
New-Item -ItemType Directory -Force $dist | Out-Null

# The release notes for the upload: this version's CHANGELOG.md entry down to the previous release tag's entry
# (dev-routine gives each candidate its own), or one entry for a test build. Written next to the zip.
$changelog = [IO.File]::ReadAllText((Join-Path $PSScriptRoot "CHANGELOG.md"))
$start = [regex]::Match($changelog, "(?m)^## \[" + [regex]::Escape($Version) + "\]")
if ($start.Success) {
    $rest = $changelog.Substring($start.Index)
    $prev = $null
    if ($tag) {
        $ErrorActionPreference = "Continue"
        $prev = git -C $PSScriptRoot describe --tags --abbrev=0 --match "v[0-9]*.[0-9]*.[0-9]*" --exclude "*-*" "$tag^" 2>$null
        $ErrorActionPreference = "Stop"
    }
    $next = if ($tag -and $prev) { "(?m)^## \[" + [regex]::Escape(($prev -replace '^v', '')) + "\]" } elseif ($tag) { "(?!)" } else { "(?m)(?<!\A)^## \[" }
    $end = [regex]::Match($rest, $next)
    $notes = if ($end.Success) { $rest.Substring(0, $end.Index) } else { $rest }
    [IO.File]::WriteAllText((Join-Path $dist "TipTrim-$Version-changelog.md"), $notes.Trim() + "`n")
} elseif ($tag) {
    Write-Error "CHANGELOG.md has no '## [$Version]' entry"; exit 1
}
$zipPath = Join-Path $dist "TipTrim-$Version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

$stamp = [DateTimeOffset]::new([DateTime]::UtcNow.Date, [TimeSpan]::Zero)
# Dev-only files stay out, as the BigWigs packager leaves them out (.pkgmeta ignore, do-not-package blocks):
# DemoShots.lua is the demo's screenshot mode, which hides its DEMO markers.
$devOnly = @("DemoShots.lua")
$files = @(Get-ChildItem $src -Recurse -File | Where-Object { $devOnly -notcontains $_.Name })
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($f in $files) {
        $name = "TipTrim/" + $f.FullName.Substring($src.Length + 1).Replace('\', '/')
        $entry = $zip.CreateEntry($name, [System.IO.Compression.CompressionLevel]::Optimal)
        $entry.LastWriteTime = $stamp
        if ($f.Extension -eq ".toc") {
            # fill the version token and drop do-not-package blocks, keeping the file's bytes otherwise
            $toc = [IO.File]::ReadAllText($f.FullName).Replace("@project-version@", $tocVersion)
            $toc = [string]($toc -replace "(?s)#@do-not-package@.*?#@end-do-not-package@\r?\n?", "")
            $bytes = [Text.Encoding]::UTF8.GetBytes($toc)
        } else {
            $bytes = [IO.File]::ReadAllBytes($f.FullName)
        }
        $out = $entry.Open()
        try { $out.Write($bytes, 0, $bytes.Length) } finally { $out.Dispose() }
    }
} finally { $zip.Dispose() }

Write-Host "Built $zipPath ($($files.Count) files, version $tocVersion)"
