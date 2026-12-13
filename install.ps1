$ErrorActionPreference = 'Stop'

$name = 'NowPlayingRpc'
$framework = 'net10.0-windows10.0.19041.0'
$project = Join-Path $PSScriptRoot $name
$published = Join-Path $project "bin\Release\$framework\win-x64\publish\$name.exe"
$installDir = Join-Path $env:LOCALAPPDATA "Programs\$name"
$exe = Join-Path $installDir "$name.exe"
$shortcutPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'NowPlaying RPC.lnk'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$approvedKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'

Write-Host 'Building...'
dotnet publish $project -c Release -f $framework -r win-x64 --self-contained -p:PublishSingleFile=true
if ($LASTEXITCODE -ne 0) { throw 'The build failed. Nothing was installed.' }

# Stop every copy, not only the installed one: two copies would both write to Discord.
$running = Get-Process -Name $name -ErrorAction SilentlyContinue
if ($running) {
    $running | Stop-Process -Force
    $running | Wait-Process -Timeout 10
}

Write-Host "Installing to $installDir"
New-Item -ItemType Directory -Force $installDir | Out-Null
Copy-Item $published $exe -Force

# Keep these entries the same as Autostart.cs, so that "Start with system" in the tray menu shows the correct state.
foreach ($key in $runKey, $approvedKey) {
    if (-not (Test-Path $key)) { New-Item $key -Force | Out-Null }
}
Set-ItemProperty $runKey $name "`"$exe`""
Set-ItemProperty $approvedKey $name ([byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) -Type Binary

$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($shortcutPath)
$shortcut.TargetPath = $exe
$shortcut.WorkingDirectory = $installDir
$shortcut.Save()

Start-Process $exe -WorkingDirectory $installDir
Write-Host 'Done. NowPlaying RPC is running and starts when you log in.'
