[CmdletBinding()]
param(
    [Parameter()]
    [string]$DriverInf,

    [Parameter()]
    [switch]$DeleteDriverPackages,

    [Parameter()]
    [switch]$NoReboot
)

$ErrorActionPreference = 'Stop'

function Assert-Administrator {
    $currentUser = [Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()
    $isAdmin = $currentUser.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        throw 'Run this script from an elevated PowerShell window (Run as administrator).'
    }
}

function Get-WifiDevices {
    return Get-PnpDevice -Class 'Network adapters' -ErrorAction SilentlyContinue |
        Where-Object {
            ($_.FriendlyName -match 'Wi-Fi|Wireless|Atheros|Qualcomm|Killer') -or
            ($_.InstanceId -match 'VEN_168C|DEV_003E')
        }
}

function Remove-WifiDevice {
    param([string]$InstanceId)

    try {
        Disable-PnpDevice -InstanceId $InstanceId -Confirm:$false -ErrorAction Stop | Out-Null
    }
    catch {
        Write-Verbose "Disable-PnpDevice failed for $InstanceId: $($_.Exception.Message)"
    }

    try {
        Remove-PnpDevice -InstanceId $InstanceId -Confirm:$false -ErrorAction Stop | Out-Null
        Write-Host "Removed device: $InstanceId"
    }
    catch {
        Write-Warning "Remove-PnpDevice failed for $InstanceId: $($_.Exception.Message)"
    }
}

function Backup-AndRenameDriverPackages {
    param([string]$DriverRoot)

    $backupDir = Join-Path $env:TEMP 'alienware-wifi-driver-backup'
    New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

    $matchingFiles = Get-ChildItem -Path $DriverRoot -Filter 'oem*.inf' -File -ErrorAction SilentlyContinue |
        Where-Object {
            $content = Get-Content -Path $_.FullName -Raw -ErrorAction SilentlyContinue
            ($content -match 'Qcamain|vwifibus|Atheros|Qualcomm|168C')
        }

    foreach ($file in $matchingFiles) {
        $backupPath = Join-Path $backupDir $file.Name
        Copy-Item -Path $file.FullName -Destination $backupPath -Force
        Rename-Item -Path $file.FullName -NewName ($file.Name + '.bak') -Force
        Write-Host "Backed up and renamed: $($file.FullName)"
    }
}

function Install-DriverPackage {
    param([string]$InfPath)

    if (-not (Test-Path $InfPath)) {
        throw "Driver INF not found: $InfPath"
    }

    & pnputil.exe /add-driver $InfPath /install
    if ($LASTEXITCODE -ne 0) {
        throw "pnputil failed to install $InfPath"
    }

    Write-Host 'Driver package installed.'
}

Assert-Administrator

$devices = Get-WifiDevices
if (-not $devices) {
    Write-Host 'No matching wireless devices were found. Check the device name in Device Manager and rerun with a custom -DriverInf path if needed.'
    return
}

Write-Host 'Found the following wireless devices:'
$devices | Select-Object FriendlyName, InstanceId | Format-Table -AutoSize | Out-String | Write-Host

foreach ($device in $devices) {
    Remove-WifiDevice -InstanceId $device.InstanceId
}

if ($DeleteDriverPackages) {
    Backup-AndRenameDriverPackages -DriverRoot $env:WINDIR\INF
}

if ($DriverInf) {
    Install-DriverPackage -InfPath $DriverInf
}

if (-not $NoReboot) {
    Write-Host 'Restarting the machine now so Windows can rediscover the adapter...'
    Restart-Computer -Force
}
