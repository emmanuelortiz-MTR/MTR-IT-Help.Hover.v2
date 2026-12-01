# deploy.ps1 - Hover Version (Device-Wide)
# Run this in Atera as "SYSTEM"

# Your exact URL (Update to your new release URL if it changed)
$ReleaseUrl = "https://github.com/emmanuelortiz-MTR/MTR-IT-Help.Hover/releases/download/v1.0.0/MTR_IT_Help_Hover.exe"
$InstallPath = "C:\ProgramData\MTR_IT_Help"
$ExeName = "MTR_IT_Help_Hover.exe"
$ProcessName = "MTR_IT_Help_Hover"

# 1. Create folder
New-Item -ItemType Directory -Force -Path $InstallPath | Out-Null
$ExePath = Join-Path $InstallPath $ExeName

# 2. Download the new executable
Write-Host "Downloading $ExeName from GitHub..." -ForegroundColor Yellow
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $ReleaseUrl -OutFile $ExePath -UseBasicParsing -ErrorAction Stop
    Write-Host "✅ Download successful!" -ForegroundColor Green
} catch {
    Write-Host "❌ Download failed: $_" -ForegroundColor Red
    exit 1
}

# 3. Stop any currently running instances
Write-Host "Stopping existing instances..." -ForegroundColor Yellow
Stop-Process -Name $ProcessName -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

# 4. Add to startup registry (HKLM for Device-wide)
$RegPath = "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run"
Set-ItemProperty -Path $RegPath -Name "MTR_IT_Help_Hover" -Value $ExePath -Force
Write-Host "✅ Added to device-wide startup registry (HKLM)" -ForegroundColor Green

# 5. Start the app visibly on the CURRENT user's desktop
Write-Host "Starting application on the user's desktop..." -ForegroundColor Yellow
try {
    $TaskName = "Start_MTR_IT_Help_Hover_Now"
    $Action = New-ScheduledTaskAction -Execute $ExePath
    
    # Because we are running as SYSTEM, we get the active logged-in user's name to launch the UI
    $CurrentUser = (Get-CimInstance Win32_ComputerSystem).UserName
    $Principal = New-ScheduledTaskPrincipal -UserId $CurrentUser -LogonType Interactive
    
    # Create the task, run it, and immediately delete it
    Register-ScheduledTask -TaskName $TaskName -Action $Action -Principal $Principal -Force | Out-Null
    Start-ScheduledTask -TaskName $TaskName
    Start-Sleep -Seconds 3
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    
    Write-Host "✅ Application launched for $CurrentUser!" -ForegroundColor Green
} catch {
    Write-Host "⚠️ Could not launch via Task Scheduler: $_" -ForegroundColor Yellow
}

Write-Host "✅ Deployment complete!" -ForegroundColor Green
