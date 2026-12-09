# ============================================================
#  BGInfo setup - skryta slozka na plose, stazeni konfigurace
#  a pozadi z GitHubu, nastaveni pozadi a uloha pri prihlaseni
# ============================================================

# --- NASTAVENI: dopln RAW odkazy na soubory v GitHubu ---
# (raw.githubusercontent.com, ne odkaz /blob/ na webovou stranku)
$BgiUrl       = "https://raw.githubusercontent.com/notonecz/cw/main/bginfostup.bgi"
$WallpaperUrl = "https://raw.githubusercontent.com/notonecz/cw/main/background.jpg"
$BginfoUrl    = "https://live.sysinternals.com/Bginfo64.exe"
$TaskName     = "BgChanger"

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# --- Cesty ---
$Desktop      = [Environment]::GetFolderPath("Desktop")
$EnvDir       = Join-Path $Desktop "bginfoenv"
$WallDir      = Join-Path $EnvDir "wallpaper"
$BgiPath      = Join-Path $EnvDir "bginfostup.bgi"
$WallPath     = Join-Path $WallDir "background.jpg"
$BginfoExe    = Join-Path $EnvDir "Bginfo64.exe"

# --- 1) Skryta slozka bginfoenv na plose ---
New-Item -ItemType Directory -Path $EnvDir -Force | Out-Null
$folder = Get-Item $EnvDir -Force
$folder.Attributes = $folder.Attributes -bor [IO.FileAttributes]::Hidden

# --- 2) Stazeni konfigurace .bgi ---
Invoke-WebRequest -Uri $BgiUrl -OutFile $BgiPath -UseBasicParsing

# --- 3) Slozka wallpaper + stazeni obrazku ---
New-Item -ItemType Directory -Path $WallDir -Force | Out-Null
Invoke-WebRequest -Uri $WallpaperUrl -OutFile $WallPath -UseBasicParsing

# --- 4) Bginfo64.exe (stahne se ze Sysinternals, pokud chybi) ---
if (-not (Test-Path $BginfoExe)) {
    Invoke-WebRequest -Uri $BginfoUrl -OutFile $BginfoExe -UseBasicParsing
}

# --- 5) Nastaveni pozadi ---
# Nejdriv nastavi background.jpg jako pozadi Windows,
# pak pres nej BGInfo vykresli informace podle .bgi
Add-Type @"
using System.Runtime.InteropServices;
public class Wallpaper {
    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
"@
[Wallpaper]::SystemParametersInfo(20, 0, $WallPath, 3) | Out-Null

$BginfoArgs = "`"$BgiPath`" /timer:0 /silent /nolicprompt"
Start-Process -FilePath $BginfoExe -ArgumentList $BginfoArgs -Wait

# --- 6) Planovac uloh: spustit pri kazdem prihlaseni tohoto uzivatele ---
$User      = "$env:USERDOMAIN\$env:USERNAME"
$Action    = New-ScheduledTaskAction -Execute $BginfoExe -Argument $BginfoArgs -WorkingDirectory $EnvDir
$Trigger   = New-ScheduledTaskTrigger -AtLogOn -User $User
$Principal = New-ScheduledTaskPrincipal -UserId $User -LogonType Interactive -RunLevel Limited
$Settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)

Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger `
    -Principal $Principal -Settings $Settings -Force | Out-Null

# --- Hotovo ---
echo "DONE"
exit
