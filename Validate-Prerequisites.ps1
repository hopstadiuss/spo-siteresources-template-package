[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

try {
    Write-Host "Checking PowerShell version..."
    $psVersion = $PSVersionTable.PSVersion.ToString()
    Write-Host "PowerShell version: $psVersion"

    Write-Host "Checking for PnP.PowerShell module..."
    $module = Get-Module -ListAvailable -Name PnP.PowerShell | Sort-Object Version -Descending | Select-Object -First 1
    if ($null -eq $module) {
        Write-Warning "PnP.PowerShell is not installed. Install it with: Install-Module PnP.PowerShell -Scope CurrentUser"
    }
    else {
        Write-Host "PnP.PowerShell version found: $($module.Version)" -ForegroundColor Green
    }

    Write-Host "Checking execution policy..."
    $policy = Get-ExecutionPolicy -List
    $policy | Format-Table -AutoSize

    Write-Host "Prerequisite check completed." -ForegroundColor Green
}
catch {
    Write-Error $_
    exit 1
}
