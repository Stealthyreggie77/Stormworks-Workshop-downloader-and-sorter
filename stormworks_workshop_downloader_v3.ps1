# ========================================
# STORMWORKS STEAM WORKSHOP DOWNLOADER V3
# Created by: The Honoured One
# ========================================


$ErrorActionPreference = "Stop"

Clear-Host
$Host.UI.RawUI.WindowTitle = "Stormworks Workshop Downloader v3"

# ------------------------------
# SETTINGS
# ------------------------------

$GameID = "573090"

# Change this if your SteamCMD is elsewhere
$SteamCMD = Join-Path $PSScriptRoot "Steamcmd\steamcmd.exe"

# Steam Workshop download folder
$WorkshopFolder = Join-Path $PSScriptRoot "steamapps\workshop\content\$GameID"

# Steam API Endpoints
$CollectionAPI = "https://api.steampowered.com/ISteamRemoteStorage/GetCollectionDetails/v1/"
$DetailsAPI    = "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/"

# ------------------------------
# CHECK STEAMCMD
# ------------------------------

function Test-SteamCMD
{
    if (!(Test-Path $SteamCMD))
    {
        Write-Host ""
        Write-Host "SteamCMD not found!" -ForegroundColor Red
        Write-Host ""
        Write-Host $SteamCMD
        Write-Host ""
        Pause
        exit
    }

    Write-Host "SteamCMD Found" -ForegroundColor Green
}

# ------------------------------
# URL INPUT
# ------------------------------

function Get-WorkshopURL
{
    do
    {
        Write-Host ""
        $url = Read-Host "Paste Workshop Item or Collection URL"

        if ($url -match "^https?:\/\/")
        {
            return $url
        }

        Write-Host ""
        Write-Host "Invalid URL." -ForegroundColor Yellow

    } while ($true)
}

# ------------------------------
# DETECT URL TYPE
# ------------------------------

function Test-IsCollection
{
    param($WorkshopID)

    $Body = @{
        collectioncount = 1
        "publishedfileids[0]" = $WorkshopID
    }

    try
    {
        $Response = Invoke-RestMethod `
            -Uri $CollectionAPI `
            -Method Post `
            -Body $Body

        if ($Response.response.collectiondetails.Count -gt 0)
        {
            $Children = $Response.response.collectiondetails[0].children

            if ($Children.Count -gt 0)
            {
                return $true
            }
        }
    }
    catch
    {
    }

    return $false
}

function Get-CollectionItems
{
    param($CollectionID)

    $Body = @{
        collectioncount = 1
        "publishedfileids[0]" = $CollectionID
    }

    $Response = Invoke-RestMethod `
        -Uri $CollectionAPI `
        -Method Post `
        -Body $Body

    $Items = @()

    foreach($Child in $Response.response.collectiondetails[0].children)
    {
        $Items += $Child.publishedfileid
    }

    return $Items
}

function Download-WorkshopItems
{
    param(
        [string[]]$WorkshopIDs
    )

    $ScriptFile = Join-Path $PSScriptRoot "steamcmd_script.txt"

    $Commands = @()

    $Commands += "force_install_dir `"$PSScriptRoot`""
    $Commands += "login anonymous"

    foreach($ID in $WorkshopIDs)
{
    $Commands += "workshop_download_item $GameID $ID"
}

    $Commands += "quit"

    $Commands | Set-Content $ScriptFile -Encoding ASCII

  Write-Host ""
  Write-Host "========================================" -ForegroundColor Cyan
  Write-Host "Preparing download..." -ForegroundColor Green
  Write-Host "Items to download : $($WorkshopIDs.Count)" -ForegroundColor Yellow
  Write-Host "========================================" -ForegroundColor Cyan
  Write-Host ""

    Start-Process `
        -FilePath $SteamCMD `
        -ArgumentList "+runscript `"$ScriptFile`"" `
        -Wait `
        -NoNewWindow

    if (Test-Path $ScriptFile)
{
    Remove-Item $ScriptFile -Force
}
}


function Get-WorkshopDetails
{
    param($WorkshopID)

    $Body = @{
        itemcount = 1
        "publishedfileids[0]" = $WorkshopID
    }

    try
    {
        $Response = Invoke-RestMethod `
            -Uri $DetailsAPI `
            -Method Post `
            -Body $Body

        return $Response.response.publishedfiledetails[0]
    }
    catch
    {
        throw "Unable to contact Steam API."
    }
}

function Get-WorkshopInfo
{
    param($URL)

    if ($URL -notmatch "[?&]id=(\d+)")
    {
        throw "Invalid Workshop URL."
    }

    $ID = $Matches[1]

    $Type = "Item"

    if (Test-IsCollection $ID)
    {
        $Type = "Collection"
    }

    return @{
        ID = $ID
        Type = $Type
    }
}

function Show-Menu
{
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "        DOWNLOAD COMPLETE" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "[1] Download another Workshop URL"
    Write-Host "[2] Launch Stormworks Master Migrator"
    Write-Host "[3] Exit"
    Write-Host ""

    return (Read-Host "Choice")
}


# ------------------------------
# START
# ------------------------------

Test-SteamCMD

while ($true)
{
    Clear-Host

    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host " STORMWORKS WORKSHOP DOWNLOADER V3" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan

    $Workshop = Get-WorkshopURL

    $Info = Get-WorkshopInfo $Workshop

    $Details = Get-WorkshopDetails $Info.ID

    Write-Host ""
    Write-Host "Name : $($Details.title)" -ForegroundColor Green
    Write-Host "Type : $($Info.Type)" -ForegroundColor Cyan
    Write-Host ""

    if ($Info.Type -eq "Item")
    {
        $DownloadList = @($Info.ID)
    }
    else
    {
        $DownloadList = Get-CollectionItems $Info.ID

        Write-Host "Collection contains $($DownloadList.Count) items." -ForegroundColor Yellow
        Write-Host ""
    }

    Download-WorkshopItems $DownloadList

    $Choice = Show-Menu

switch ($Choice)
{
    "1"
    {
        continue
    }

    "2"
    {
        $Sorter = Join-Path $PSScriptRoot "stormworks_master_migrator_v5.ps1"

        if (Test-Path $Sorter)
        {
            Start-Process powershell.exe `
                -ArgumentList "-ExecutionPolicy Bypass -File `"$Sorter`"" `
                -Wait
        }
        else
        {
            Write-Host ""
            Write-Host "Sorter not found!" -ForegroundColor Red
            Read-Host "Press Enter"
        }

        "2"
{
    $Sorter = Join-Path $PSScriptRoot "stormworks_master_migrator_v5.ps1"

    if (Test-Path $Sorter)
    {
        Start-Process powershell.exe `
            -ArgumentList "-ExecutionPolicy Bypass -File `"$Sorter`"" `
            -Wait
    }

    Read-Host "`nSorter finished. Press Enter to return to the downloader..."
    continue
}
    }

    "3"
{
    Write-Host ""
    Write-Host "Goodbye!" -ForegroundColor Green
    return
}

    default
    {
        Write-Host ""
        Write-Host "Invalid choice." -ForegroundColor Yellow
        Read-Host "Press Enter"
        continue
    }
}
}