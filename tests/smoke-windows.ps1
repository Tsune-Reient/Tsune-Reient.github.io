$ErrorActionPreference = 'Stop'
$root = Join-Path ([IO.Path]::GetTempPath()) ('esh-smoke-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $root | Out-Null
try {
    $fixture = Join-Path $root 'install-windows.ps1'
    $env:ESH_SMOKE_MARKER = Join-Path $root 'marker.txt'
    'Set-Content -LiteralPath $env:ESH_SMOKE_MARKER -Value $PSScriptRoot' | Set-Content -LiteralPath $fixture -Encoding ASCII
    $script:fixtureZip = Join-Path $root 'fixture.zip'
    Compress-Archive -LiteralPath $fixture -DestinationPath $script:fixtureZip
    $script:failDownload = $false
    function Invoke-WebRequest {
        param([switch]$UseBasicParsing, [string]$Uri, [string]$OutFile)
        if ($Uri -ne 'https://github.com/Tsune-Reient/mpv-extended-subtitle-helper/releases/latest/download/install-windows.zip') { throw 'Unexpected installer URL' }
        $script:bootstrapTemp = Split-Path -Parent $OutFile
        if ($script:failDownload) { throw 'Mock download failed' }
        Copy-Item -LiteralPath $script:fixtureZip -Destination $OutFile
    }
    # Exercise the same expression pipeline as the public command, without installing ESH.
    Get-Content -LiteralPath (Join-Path $PSScriptRoot '../esh.ps1') -Raw | Invoke-Expression
    if (!(Test-Path -LiteralPath $env:ESH_SMOKE_MARKER)) { throw 'Installer did not run' }
    if (Test-Path -LiteralPath $script:bootstrapTemp) { throw 'Temporary directory not cleaned up' }
    Remove-Item -LiteralPath $env:ESH_SMOKE_MARKER
    $script:failDownload = $true
    $failed = $false
    try { Get-Content -LiteralPath (Join-Path $PSScriptRoot '../esh.ps1') -Raw | Invoke-Expression } catch { $failed = $_.Exception.Message -like '*Mock download failed*' }
    if (!$failed -or (Test-Path -LiteralPath $env:ESH_SMOKE_MARKER) -or (Test-Path -LiteralPath $script:bootstrapTemp)) { throw 'Download failure was not handled safely' }
    Write-Host 'Windows bootstrap smoke tests passed.'
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
