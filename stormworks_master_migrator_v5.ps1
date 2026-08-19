# =================================================
# STORMWORKS STEAM API ONLINE REAL-NAME MIGRATOR
# Created by: The Honoured One
# =================================================

$WorkshopFolder = "$env:USERPROFILE\Desktop\Stormworks workshop downloader and sorter\Steamcmd\steamapps\workshop\content\573090"
$VehicleDir = "$env:APPDATA\Stormworks\data\vehicles"
$MissionDir = "$env:APPDATA\Stormworks\data\missions"
$McDir      = "$env:APPDATA\Stormworks\data\microcontrollers"
$MpDir      = "$env:APPDATA\Stormworks\data\microprocessors"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "     STORMWORKS MASTER MIGRATOR V5 " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. Path Verification Check
if (!(Test-Path $WorkshopFolder)) {
    Write-Host "[CUSTOM PATH DETECTED]" -ForegroundColor Yellow
    Write-Host "Could not find SteamCMD downloads at the default path."
    Write-Host "Default searched: $WorkshopFolder`n"
    
    $WorkshopFolder = Read-Host "Please COPY and PASTE your exact Streamline'573090' folder path"
    
    if (!(Test-Path $WorkshopFolder)) {
        Write-Host "[ERROR] That path does not exist. Exiting." -ForegroundColor Red
        Pause
        Exit
    }
}

# Ensure destination folders exist
$Dirs = @($VehicleDir, $MissionDir, $McDir, $MpDir)
foreach ($Dir in $Dirs) { if (!(Test-Path $Dir)) { New-Item -ItemType Directory -Path $Dir | Out-Null } }

Write-Host "Source Folder: $WorkshopFolder`n"
Write-Host "Fetching workshop names from Steam servers..." -ForegroundColor Green
Write-Host "----------------------------------------------------"

# 2. Main Processing Loop
$ModFolders = Get-ChildItem -Path $WorkshopFolder -Directory

foreach ($Folder in $ModFolders) {
    $ModID = $Folder.Name
    
    # RESTORED: Explicitly using publishedfileids[0] for strict Steam API approval
    $Url = "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/"
    $BodyString = "itemcount=1&publishedfileids[0]=$ModID"
    
    $CreationName = $ModID # Fallback default
    try {
        $Response = Invoke-RestMethod -Method Post -Uri $Url -Body $BodyString -ContentType "application/x-www-form-urlencoded" -ErrorAction SilentlyContinue
        $Title = $Response.response.publishedfiledetails.title
        if ($Title) {
            # Strip out illegal Windows filename characters and spaces
            $CreationName = $Title -replace '[\\/\:\*\?\"\"\<\|\>\ ]', '_'
        }
    } catch {
        $CreationName = $ModID
}

    # Identify Creation Type & Move
    
    # Check for Mission/Playlist (looks deeply inside the folder)
    $PlaylistFile = Get-ChildItem -Path $Folder.FullName -Filter "playlist.xml" -Recurse -File | Select-Object -First 1
    
    if ($PlaylistFile) {
        $PlaylistFolder = $PlaylistFile.Directory.FullName
        Write-Host "[MISSION]   Name: $CreationName - Syncing entire mission folder..." -ForegroundColor Magenta
        Copy-Item -Path $PlaylistFolder -Destination (Join-Path $MissionDir $CreationName) -Recurse -Force
    }
    # Check for Microcontroller
    elseif (Test-Path (Join-Path $Folder.FullName "microcontroller.xml")) {
        Write-Host "[MC/PROC]   Name: $CreationName - Syncing microprocessor logic..." -ForegroundColor Yellow
        
        Copy-Item -Path (Join-Path $Folder.FullName "microcontroller.xml") -Destination (Join-Path $McDir "$CreationName.xml") -Force
        Copy-Item -Path (Join-Path $Folder.FullName "microcontroller.xml") -Destination (Join-Path $MpDir "$CreationName.xml") -Force
        
        # Grab any associated component logic files
        $Components = Get-ChildItem -Path $Folder.FullName -Filter "*.component" -File
        foreach ($Comp in $Components) {
            Copy-Item -Path $Comp.FullName -Destination (Join-Path $McDir "$CreationName.component") -Force
            Copy-Item -Path $Comp.FullName -Destination (Join-Path $MpDir "$CreationName.component") -Force
        }
    }
    # Default to Vehicle Craft
    elseif (Test-Path (Join-Path $Folder.FullName "vehicle.xml")) {
        # Check if Streamline downloaded a preview thumbnail image for this craft
        $PreviewPath = Join-Path $Folder.FullName "workshop_preview.png"
        
        if (Test-Path $PreviewPath) {
            Write-Host "[VEHICLE]   Name: $CreationName - Moving craft + thumbnail preview..." -ForegroundColor Cyan
            Copy-Item -Path (Join-Path $Folder.FullName "vehicle.xml") -Destination (Join-Path $VehicleDir "$CreationName.xml") -Force
            Copy-Item -Path $PreviewPath -Destination (Join-Path $VehicleDir "$CreationName.png") -Force
        } else {
            Write-Host "[VEHICLE]   Name: $CreationName - Moving craft directly..." -ForegroundColor Cyan
            Copy-Item -Path (Join-Path $Folder.FullName "vehicle.xml") -Destination (Join-Path $VehicleDir "$CreationName.xml") -Force
        }
    }
}

Write-Host "----------------------------------------------------"
Write-Host "Success! Everything has been sorted and named via Steam API." -ForegroundColor Green
Write-Host "===================================================="
Read-Host "Press Enter to exit..."
