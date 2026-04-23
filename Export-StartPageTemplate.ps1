[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$SourceSiteUrl,

    [Parameter(Mandatory = $false)]
    [string]$OutputFolder = ".\output",

    [Parameter(Mandatory = $false)]
    [string]$TemplateFileName = "startpage-template.pnp",

    [Parameter(Mandatory = $false)]
    [string[]]$Handlers = @("ClientSidePages", "PageContents", "Files"),

    [Parameter(Mandatory = $false)]
    [switch]$PersistBrandingFiles,

    [Parameter(Mandatory = $false)]
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Ensure-PnPModule {
    if (-not (Get-Module -ListAvailable -Name PnP.PowerShell)) {
        throw "PnP.PowerShell is not installed. Run: Install-Module PnP.PowerShell -Scope CurrentUser"
    }
}

try {
    Ensure-PnPModule

    if (-not (Test-Path $OutputFolder)) {
        New-Item -ItemType Directory -Path $OutputFolder | Out-Null
    }

    $templatePath = Join-Path $OutputFolder $TemplateFileName

    Write-Host "Connecting to source site: $SourceSiteUrl" -ForegroundColor Cyan
    Connect-PnPOnline -Url $SourceSiteUrl -Interactive

    Write-Host "Exporting site template to $templatePath" -ForegroundColor Cyan
    $params = @{
        Out      = $templatePath
        Handlers = $Handlers
        Force    = $Force.IsPresent
    }

    if ($PersistBrandingFiles.IsPresent) {
        $params.PersistBrandingFiles = $true
    }

    Get-PnPSiteTemplate @params

    Write-Host "Template export complete: $templatePath" -ForegroundColor Green
}
catch {
    Write-Error $_
    exit 1
}
