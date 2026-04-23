[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$TemplatePath = ".\templates\startpage-template.pnp",

    [Parameter(Mandatory = $false)]
    [string]$SitesCsvPath = ".\data\sites.csv",

    [Parameter(Mandatory = $false)]
    [string]$LocalAssetsPath = ".\assets",

    [Parameter(Mandatory = $false)]
    [string]$ConfigPath = ".\config\settings.json",

    [Parameter(Mandatory = $false)]
    [switch]$SetStartPage,

    [Parameter(Mandatory = $false)]
    [switch]$WhatIfMode
)

$ErrorActionPreference = 'Stop'

function Ensure-PnPModule {
    if (-not (Get-Module -ListAvailable -Name PnP.PowerShell)) {
        throw "PnP.PowerShell is not installed. Run: Install-Module PnP.PowerShell -Scope CurrentUser"
    }
}

function Load-JsonFile {
    param([string]$Path)
    if (-not (Test-Path $Path)) {
        throw "JSON file not found: $Path"
    }
    return Get-Content -Raw -Path $Path | ConvertFrom-Json
}

function Upload-Assets {
    param(
        [string]$AssetsFolder,
        [string]$SiteAssetsLibrary,
        [string]$SiteUrl,
        [string[]]$FilesToUpload
    )

    $assetMap = @{}

    foreach ($file in $FilesToUpload) {
        $fullPath = Join-Path $AssetsFolder $file
        if (-not (Test-Path $fullPath)) {
            Write-Warning "Asset file not found and will be skipped: $fullPath"
            continue
        }

        Add-PnPFile -Path $fullPath -Folder $SiteAssetsLibrary | Out-Null
        $serverRelative = "/sites/$((New-Object Uri($SiteUrl)).Segments[-1].TrimEnd('/'))/$SiteAssetsLibrary/$file"
        $absoluteUrl = "$SiteUrl/$SiteAssetsLibrary/$file"
        $assetMap[$file] = [PSCustomObject]@{
            AbsoluteUrl       = $absoluteUrl
            ServerRelativeUrl = $serverRelative
        }
        Write-Host "Uploaded asset: $file" -ForegroundColor Yellow
    }

    return $assetMap
}

function Replace-TokenValues {
    param(
        [string]$Content,
        [hashtable]$Tokens
    )

    $result = $Content
    foreach ($key in $Tokens.Keys) {
        $token = "%%$key%%"
        $value = [string]$Tokens[$key]
        $result = $result.Replace($token, $value)
    }
    return $result
}

function Update-TextWebParts {
    param(
        [object]$Page,
        [hashtable]$Tokens
    )

    foreach ($control in $Page.Controls) {
        if ($control.Type -eq "Text" -and $null -ne $control.Text) {
            $updated = Replace-TokenValues -Content $control.Text -Tokens $Tokens
            if ($updated -ne $control.Text) {
                $control.Text = $updated
            }
        }
    }
}

try {
    Ensure-PnPModule

    if (-not (Test-Path $TemplatePath)) {
        throw "Template file not found: $TemplatePath"
    }
    if (-not (Test-Path $SitesCsvPath)) {
        throw "Sites CSV not found: $SitesCsvPath"
    }

    $config = Load-JsonFile -Path $ConfigPath
    $sites = Import-Csv -Path $SitesCsvPath

    foreach ($site in $sites) {
        Write-Host "`nProcessing site: $($site.Url)" -ForegroundColor Cyan

        if ($WhatIfMode.IsPresent) {
            Write-Host "WhatIfMode enabled. Skipping connection and changes for $($site.Url)" -ForegroundColor DarkYellow
            continue
        }

        Connect-PnPOnline -Url $site.Url -Interactive

        $assetFiles = @()
        if ($config.assets.files) {
            $assetFiles = @($config.assets.files)
        }

        $assetMap = Upload-Assets -AssetsFolder $LocalAssetsPath -SiteAssetsLibrary $config.assets.targetLibrary -SiteUrl $site.Url -FilesToUpload $assetFiles

        Write-Host "Applying template: $TemplatePath" -ForegroundColor Cyan
        Invoke-PnPSiteTemplate -Path $TemplatePath

        $tokenMap = @{
            SiteTitle       = $site.Title
            SiteUrl         = $site.Url
            WelcomeMessage  = $site.WelcomeMessage
            ContactEmail    = $site.ContactEmail
        }

        foreach ($assetName in $assetMap.Keys) {
            $tokenMap[$assetName] = $assetMap[$assetName].AbsoluteUrl
        }

        $pageName = if ([string]::IsNullOrWhiteSpace($config.page.pageName)) { "Home.aspx" } else { $config.page.pageName }
        $page = Get-PnPPage -Identity $pageName
        Update-TextWebParts -Page $page -Tokens $tokenMap
        $page.Save()

        if ($SetStartPage.IsPresent -or $config.page.setAsStartPage -eq $true) {
            Set-PnPHomePage -RootFolderRelativeUrl "SitePages/$pageName"
            Write-Host "Set SitePages/$pageName as start page" -ForegroundColor Green
        }

        Write-Host "Completed site: $($site.Url)" -ForegroundColor Green
    }
}
catch {
    Write-Error $_
    exit 1
}
