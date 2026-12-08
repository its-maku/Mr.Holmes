
# ORIGINAL CREATOR: Luca Garofalo (Lucksi)
# AUTHOR: Luca Garofalo (Lucksi)
# Copyright (C) 2021-2023 Lucksi
# License: GNU General Public License v3.0

# Mr.Holmes Windows Installer
# Requires Windows PowerShell 5.1 or newer.

$ErrorActionPreference = "Stop"

# Always work from the project root.
$RootPath = Split-Path -Parent $PSScriptRoot

if (-not $RootPath -or -not (Test-Path $RootPath)) {
    Write-Host "[ERROR] Cannot find the project folder." -ForegroundColor Red
    exit 1
}

Set-Location -LiteralPath $RootPath

$ConfigPath = Join-Path $RootPath "Configuration\Configuration.ini"
$RequirementsPath = Join-Path $RootPath "requirements.txt"

# --------------------------------------------------
# FILE HELPERS
# --------------------------------------------------

function Write-TextFile {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [string]$Content
    )

    $Directory = Split-Path -Parent $Path

    if (-not (Test-Path $Directory)) {
        New-Item -ItemType Directory -Path $Directory -Force | Out-Null
    }

    $Encoding = New-Object System.Text.UTF8Encoding($false)

    [System.IO.File]::WriteAllText(
        $Path,
        $Content,
        $Encoding
    )
}

function Write-JsonFile {
    param(
        [string]$Path,
        [object]$Data
    )

    $Json = ConvertTo-Json -InputObject $Data -Depth 10
    Write-TextFile -Path $Path -Content $Json
}

function Ensure-ProjectFolders {
    $Folders = @(
        "Configuration",
        "Display",
        "GUI\Language",
        "GUI\Theme",
        "GUI\Credentials"
    )

    foreach ($Folder in $Folders) {
        $FullPath = Join-Path $RootPath $Folder

        if (-not (Test-Path $FullPath)) {
            New-Item -ItemType Directory -Path $FullPath -Force | Out-Null
        }
    }
}

# --------------------------------------------------
# INPUT HELPERS
# --------------------------------------------------

function Read-Choice {
    param(
        [string]$Prompt,
        [string[]]$Allowed
    )

    while ($true) {
        $Value = Read-Host $Prompt

        if ($Allowed -contains $Value) {
            return $Value
        }

        Write-Host "Invalid choice. Try again." -ForegroundColor Yellow
    }
}

function Read-Required {
    param([string]$Prompt)

    while ($true) {
        $Value = Read-Host $Prompt

        if (-not [string]::IsNullOrWhiteSpace($Value)) {
            return $Value.Trim()
        }

        Write-Host "This field cannot be empty." -ForegroundColor Yellow
    }
}

function Read-Optional {
    param(
        [string]$Prompt,
        [string]$Default
    )

    $Value = Read-Host $Prompt

    if ([string]::IsNullOrWhiteSpace($Value)) {
        return $Default
    }

    return $Value.Trim()
}

function Read-Secret {
    param([string]$Prompt)

    $SecureValue = Read-Host $Prompt -AsSecureString

    $Pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR(
        $SecureValue
    )

    try {
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR(
            $Pointer
        )
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Pointer)
    }
}

# --------------------------------------------------
# DISPLAY
# --------------------------------------------------

function Banner {
    Clear-Host

    $BannerPath = Join-Path $RootPath "Banners\Banner6.txt"

    if (Test-Path $BannerPath) {
        Get-Content -LiteralPath $BannerPath
    }
    else {
        Write-Host "Mr.Holmes Installation Manager" -ForegroundColor Green
    }
}

# --------------------------------------------------
# SOFTWARE INSTALLATION
# --------------------------------------------------

function Install-WingetPackage {
    param(
        [string]$PackageId,
        [string]$DisplayName
    )

    $Winget = Get-Command winget.exe -ErrorAction SilentlyContinue

    if (-not $Winget) {
        throw "Windows Package Manager (winget) was not found. Install or update App Installer from Microsoft Store."
    }

    Write-Host "`nInstalling $DisplayName..." -ForegroundColor Cyan

    $Process = Start-Process `
        -FilePath $Winget.Source `
        -ArgumentList @(
            "install",
            "--id",
            $PackageId,
            "--exact",
            "--accept-package-agreements",
            "--accept-source-agreements"
        ) `
        -Wait `
        -PassThru

    if ($Process.ExitCode -ne 0) {
        throw "Installation failed for $DisplayName. Exit code: $($Process.ExitCode)"
    }

    Write-Host "$DisplayName installation completed." -ForegroundColor Green
}

function Packet_Installer {
    Write-Host "`nINSTALLING REQUIRED SOFTWARE..." -ForegroundColor Cyan

    Install-WingetPackage `
        -PackageId "Python.Python.3" `
        -DisplayName "Python 3"

    Install-WingetPackage `
        -PackageId "ApacheFriends.Xampp.8.2" `
        -DisplayName "XAMPP"
}

function Refresh-EnvironmentPath {
    $MachinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")

    $env:Path = @($MachinePath, $UserPath) -join ";"
}

function Install-PythonRequirements {
    Write-Host "`nINSTALLING PYTHON REQUIREMENTS..." -ForegroundColor Cyan

    if (-not (Test-Path $RequirementsPath)) {
        throw "requirements.txt was not found in the project root."
    }

    Refresh-EnvironmentPath

    $Python = Get-Command py.exe -ErrorAction SilentlyContinue
    $UseLauncher = $true

    if (-not $Python) {
        $Python = Get-Command python.exe -ErrorAction SilentlyContinue
        $UseLauncher = $false
    }

    if (-not $Python) {
        throw "Python was not found. Restart PowerShell after installing Python and run the installer again."
    }

    if ($UseLauncher) {
        & $Python.Source -3 -m pip install -r $RequirementsPath
    }
    else {
        & $Python.Source -m pip install -r $RequirementsPath
    }

    if ($LASTEXITCODE -ne 0) {
        throw "Python requirements installation failed."
    }

    Write-Host "Python requirements installed successfully." -ForegroundColor Green
}

# --------------------------------------------------
# GUI PREFERENCES
# --------------------------------------------------

function Preferences {
    Write-Host "`nSELECT YOUR GUI DEFAULT LANGUAGE"
    Write-Host "(1) ENGLISH"
    Write-Host "(2) ITALIANO"
    Write-Host "(3) FRANCAIS"

    $LanguageChoice = Read-Choice "Select language" @("1", "2", "3")

    $Language = switch ($LanguageChoice) {
        "1" { "English" }
        "2" { "Italian" }
        "3" { "French" }
    }

    Write-JsonFile `
        -Path (Join-Path $RootPath "GUI\Language\Language.json") `
        -Data @{
            Language = @{
                Preference = $Language
            }
        }

    Write-Host "`nGUI LANGUAGE: $Language" -ForegroundColor Green

    Write-Host "`nSELECT YOUR GUI DEFAULT THEME"
    Write-Host "(1) LIGHT"
    Write-Host "(2) DARK"
    Write-Host "(3) HIGH-CONTRAST"

    $ThemeChoice = Read-Choice "Select theme" @("1", "2", "3")

    $Theme = switch ($ThemeChoice) {
        "1" { "Light" }
        "2" { "Dark" }
        "3" { "High-Contrast" }
    }

    Write-JsonFile `
        -Path (Join-Path $RootPath "GUI\Theme\Mode.json") `
        -Data @{
            Color = @{
                Background = $Theme
            }
        }

    Write-Host "GUI THEME: $Theme" -ForegroundColor Green
}

# --------------------------------------------------
# EMAIL SETTINGS
# --------------------------------------------------

function Mail_Options {
    Write-Host "`nEMAIL CONFIGURATION"
    Write-Host "(1) ENABLE EMAIL"
    Write-Host "(2) DISABLE EMAIL"

    $Choice = Read-Choice "Select option" @("1", "2")

    if ($Choice -eq "2") {
        return @{
            status      = "Disabled"
            email       = "None"
            password    = "None"
            destination = "None"
            server      = "None"
            port        = "None"
        }
    }

    $Email = Read-Required "Enter your email address"
    $Password = Read-Secret "Enter your email password"
    $Destination = Read-Required "Enter destination email"
    $Server = Read-Required "Enter SMTP server"

    while ($true) {
        $Port = Read-Required "Enter SMTP port"

        $PortNumber = 0

        if (
            [int]::TryParse($Port, [ref]$PortNumber) -and
            $PortNumber -ge 1 -and
            $PortNumber -le 65535
        ) {
            break
        }

        Write-Host "Enter a valid port from 1 to 65535." -ForegroundColor Yellow
    }

    return @{
        status      = "Enabled"
        email       = $Email
        password    = $Password
        destination = $Destination
        server      = $Server
        port        = $PortNumber
    }
}

# --------------------------------------------------
# APPLICATION SETTINGS
# --------------------------------------------------

function Options {
    $Mail = Mail_Options

    Write-Host "`nWHOIS API KEY"
    $Api = Read-Optional "Enter API key (leave empty if unavailable)" "None"

    Write-Host "`nPROXY LIST"
    $ProxyList = Read-Optional `
        "Enter proxy list path (leave empty for default)" `
        "Proxies/Proxy_list.txt"

    Write-Host "`nUSER AGENT LIST"
    $UserAgentList = Read-Optional `
        "Enter user agent list path (leave empty for default)" `
        "Useragents/Useragent.txt"

    Write-Host "`nSAVE LOG SESSIONS?"
    Write-Host "(1) YES"
    Write-Host "(2) NO"

    $LogsChoice = Read-Choice "Select option" @("1", "2")
    $Logs = if ($LogsChoice -eq "1") { "True" } else { "False" }

    Write-Host "`nALLOW DATABASE ACCESS FROM OTHER DEVICES ON THE SAME NETWORK?"
    Write-Host "(1) YES"
    Write-Host "(2) NO"

    $DatabaseChoice = Read-Choice "Select option" @("1", "2")
    $Database = if ($DatabaseChoice -eq "1") { "True" } else { "False" }

    Write-Host "`nENABLE DATABASE LOGIN CREDENTIALS?"
    Write-Host "(1) YES"
    Write-Host "(2) NO"

    $AccessChoice = Read-Choice "Select option" @("1", "2")

    if ($AccessChoice -eq "1") {
        $Username = Read-Required "Create administrator username"
        $Password = Read-Secret "Create administrator password"

        if ([string]::IsNullOrWhiteSpace($Password)) {
            throw "Administrator password cannot be empty."
        }

        Write-JsonFile `
            -Path (Join-Path $RootPath "GUI\Credentials\Login.json") `
            -Data @{
                Database = @{
                    Status = "Active"
                }
            }

        Write-JsonFile `
            -Path (Join-Path $RootPath "GUI\Credentials\Users.json") `
            -Data @{
                Users = @(
                    @{
                        Username = $Username
                        Password = $Password
                    }
                )
            }

        Write-Host "Database login credentials created." -ForegroundColor Green
    }
    else {
        Write-JsonFile `
            -Path (Join-Path $RootPath "GUI\Credentials\Login.json") `
            -Data @{
                Database = @{
                    Status = "Deactive"
                }
            }

        Write-JsonFile `
            -Path (Join-Path $RootPath "GUI\Credentials\Users.json") `
            -Data @{
                Users = @(
                    @{
                        Username = "None"
                        Password = "None"
                    }
                )
            }
    }

    Write-Host "`nSELECT YOUR CLI LANGUAGE"
    Write-Host "(1) ENGLISH"
    Write-Host "(2) ITALIANO"
    Write-Host "(3) FRANCAIS"

    $LanguageChoice = Read-Choice "Select language" @("1", "2", "3")

    $CliLanguage = switch ($LanguageChoice) {
        "1" { "english" }
        "2" { "italian" }
        "3" { "french" }
    }

    Write-Host "`nSELECT YOUR DATE FORMAT"
    Write-Host "(1) EUROPE (DD/MM/YYYY)"
    Write-Host "(2) AMERICA (MM/DD/YYYY)"
    Write-Host "(3) ASIA (YYYY/MM/DD)"

    $DateChoice = Read-Choice "Select date format" @("1", "2", "3")

    $DateFormat = switch ($DateChoice) {
        "1" { "eu" }
        "2" { "us" }
        "3" { "as" }
    }

    Preferences

    return @{
        Mail = $Mail
        Api = $Api
        ProxyList = $ProxyList
        UserAgentList = $UserAgentList
        Logs = $Logs
        Database = $Database
        Language = $CliLanguage
        DateFormat = $DateFormat
    }
}

# --------------------------------------------------
# CONFIGURATION FILE
# --------------------------------------------------

function Write-Configuration {
    param([hashtable]$Settings)

    $Mail = $Settings.Mail

    $Content = @"
; Generated by the Mr.Holmes Windows Installer.
; Do not change parameter names.

[Smtp]
status = $($Mail.status)
email = $($Mail.email)
password = $($Mail.password)
destination = $($Mail.destination)
server = $($Mail.server)
port = $($Mail.port)

[Settings]
password = None
api_key = $($Settings.Api)
proxy_list = $($Settings.ProxyList)
useragent_list = $($Settings.UserAgentList)
show_logs = $($Settings.Logs)
database = $($Settings.Database)
language = $($Settings.Language)
date_format = $($Settings.DateFormat)
"@

    Write-TextFile -Path $ConfigPath -Content $Content
}

# --------------------------------------------------
# AUTOMATIC INSTALLATION
# --------------------------------------------------

function AutoInstaller {
    Write-Host "`nAUTO-INSTALLER MODE..." -ForegroundColor Cyan

    Write-JsonFile `
        -Path (Join-Path $RootPath "GUI\Credentials\Login.json") `
        -Data @{
            Database = @{
                Status = "Deactive"
            }
        }

    Write-JsonFile `
        -Path (Join-Path $RootPath "GUI\Credentials\Users.json") `
        -Data @{
            Users = @(
                @{
                    Username = "None"
                    Password = "None"
                }
            )
        }

    Write-JsonFile `
        -Path (Join-Path $RootPath "GUI\Language\Language.json") `
        -Data @{
            Language = @{
                Preference = "English"
            }
        }

    Write-JsonFile `
        -Path (Join-Path $RootPath "GUI\Theme\Mode.json") `
        -Data @{
            Color = @{
                Background = "Light"
            }
        }

    $Settings = @{
        Mail = @{
            status = "Disabled"
            email = "None"
            password = "None"
            destination = "None"
            server = "None"
            port = "None"
        }
        Api = "None"
        ProxyList = "Proxies/Proxy_list.txt"
        UserAgentList = "Useragents/Useragent.txt"
        Logs = "False"
        Database = "False"
        Language = "english"
        DateFormat = "eu"
    }

    Write-Configuration -Settings $Settings

    Write-Host "Default configuration created." -ForegroundColor Green
}

# --------------------------------------------------
# MAIN INSTALLER
# --------------------------------------------------

function Installer {
    Banner

    Write-Host "`nWELCOME TO THE MR.HOLMES INSTALLATION MANAGER" -ForegroundColor Green
    Write-Host "(1) START INSTALLATION"
    Write-Host "(2) EXIT"

    $StartChoice = Read-Choice "Select option" @("1", "2")

    if ($StartChoice -eq "2") {
        Write-Host "`nInstallation cancelled." -ForegroundColor Yellow
        return
    }

    Write-Host "`nSELECT INSTALLATION MODE"
    Write-Host "(1) MANUAL INSTALLATION"
    Write-Host "(2) AUTOMATIC INSTALLATION"

    $Mode = Read-Choice "Select mode" @("1", "2")

    Ensure-ProjectFolders

    Packet_Installer
    Install-PythonRequirements

    if ($Mode -eq "1") {
        $Settings = Options
        Write-Configuration -Settings $Settings
    }
    else {
        AutoInstaller
    }

    $DisplayPath = Join-Path $RootPath "Display\Display.txt"
    Write-TextFile -Path $DisplayPath -Content "Desktop"

    Write-Host "`n----------------------------------------" -ForegroundColor Green
    Write-Host "Mr.Holmes installation completed." -ForegroundColor Green
    Write-Host "----------------------------------------" -ForegroundColor Green

    Write-Host "`nProject folder: $RootPath"
    Write-Host "Display mode: Desktop"
}

# --------------------------------------------------
# ENTRY POINT
# --------------------------------------------------

try {
    Installer
}
catch {
    Write-Host "`nINSTALLATION FAILED" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Yellow

    Write-Host "`nCheck the error above before trying again."
    exit 1
}
