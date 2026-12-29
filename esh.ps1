# Fetch and run the latest official ESH Windows installer.
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('esh-bootstrap-' + [Guid]::NewGuid().ToString('N'))
    $protocol = [Net.ServicePointManager]::SecurityProtocol
    try {
        [Net.ServicePointManager]::SecurityProtocol = $protocol -bor [Net.SecurityProtocolType]::Tls12
        New-Item -ItemType Directory -Path $temp | Out-Null
        $archive = Join-Path $temp 'install-windows.zip'
        Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/Tsune-Reient/mpv-extended-subtitle-helper/releases/latest/download/install-windows.zip' -OutFile $archive
        Expand-Archive -LiteralPath $archive -DestinationPath $temp
        $installer = Join-Path $temp 'install-windows.ps1'
        if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw 'ESH Windows installer not found in the release archive.' }
        # Match the official .bat launcher. The policy is scoped to the child process.
        $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        & $powershell -NoProfile -ExecutionPolicy Bypass -File $installer
        if ($LASTEXITCODE -ne 0) { throw "ESH installer exited with code $LASTEXITCODE." }
    } finally {
        [Net.ServicePointManager]::SecurityProtocol = $protocol
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
