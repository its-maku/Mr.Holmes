
# ORIGINAL CREATOR: Luca Garofalo (Lucksi)
# AUTHOR: Luca Garofalo (Lucksi)
# Copyright (C) 2021-2023 Lucksi
# License: GNU General Public License v3.0

$ErrorActionPreference = "Stop"

# ------------------------------------------------------------
# PATHS
# ------------------------------------------------------------

$RootPath = Split-Path -Parent $PSScriptRoot
$ConfigPath = Join-Path $RootPath "Configuration\Configuration.ini"

# ------------------------------------------------------------
# FILE FUNCTIONS
# ------------------------------------------------------------

function Write-Utf8File {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [string]$Content
    )

    $Directory = Split-Path -Parent $Path

    if (-not (Test-Path -LiteralPath $Directory)) {
        New-Item -ItemType Directory -Path $Directory -Force | Out-Null
    }

    $Encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $Encoding)
}

function Write-JsonFile {
    param(
        [string]$Path,
        [object]$Data
    )

    $Json = $Data | ConvertTo-Json -Depth 10
    Write-Utf8File -Path $Path -Content $Json
}

# ------------------------------------------------------------
# INPUT FUNCTIONS
# ------------------------------------------------------------

function Read-Required {
    param([string]$Prompt)

    do {
        $Value = Read-Host $Prompt
    } while ([string]::IsNullOrWhiteSpace($Value))

    return $Value.Trim()
}

function Read-Choice {
    param(
        [string]$Prompt,
        [string[]]$Allowed
    )

    do {
        $Value = (Read-Host $Prompt).Trim()

        if ($Allowed -contains $Value) {
            return $Value
        }

        Write-Host "Invalid choice. Try again." -ForegroundColor Yellow
    } while ($true)
}

function Read-PlainPassword {
    param([string]$Prompt)

    $Secure = Read-Host -Prompt $Prompt -AsSecureString
    $Pointer = [IntPtr]::Zero

    try {
        $Pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($Pointer)
    }
    finally {
        if ($Pointer -ne [IntPtr]::Zero) {
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Pointer)
        }
    }
}

# ------------------------------------------------------------
# PROJECT FOLDERS
# ------------------------------------------------------------

function Ensure-ProjectFolders {
    $Folders = @(
        "Configuration",
        "GUI\Credentials",
        "GUI\Language",
        "GUI\Theme",
        "Display"
    )

    foreach ($Folder in $Folders) {
        $Path = Join-Path $RootPath $Folder

        if (-not (Test-Path -LiteralPath $Path)) {
            New-Item -ItemType Directory -Path $Path -Force | Out-Null
        }
    }
}

# ------------------------------------------------------------
# BANNER
# ------------------------------------------------------------

function Banner {
    Clear-Host

    $BannerPath = Join-Path $RootPath "Banners\Banner6.txt"

    if (Test-Path -LiteralPath $BannerPath) {
        Get-Content -LiteralPath $BannerPath
    }
    else {
        Write-Host "MR.HOLMES INSTALLER" -ForegroundColor Cyan
    }
}

# ------------------------------------------------------------
# WINGET
# ------------------------------------------------------------

function Test-Winget {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "winget was not found. Install Microsoft App Installer first."
    }
}

function Install-Package {
    param(
        [string]$PackageId,
        [string]$DisplayName
    )

    Write-Host "`nInstalling $DisplayName..." -ForegroundColor Cyan

    & winget install `
        --id $PackageId `
        --exact `
        --accept-source-agreements `
        --accept-package-agreements `
        --disable-interactivity

    $ExitCode = $LASTEXITCODE

    if ($ExitCode -ne 0) {
        throw "Failed to install $DisplayName. Exit code: $ExitCode"
    }

    Write-Host "$DisplayName installed successfully." -ForegroundColor Green
}

function Packet_Installer {
    Test-Winget

    Install-Package `
        -PackageId "Python.Python.3" `
        -DisplayName "Python 3"

    # Check XAMPP before attempting installation.
    $XamppPath = "C:\xampp"

    if (Test-Path -LiteralPath $XamppPath) {
        Write-Host "XAMPP directory already exists. Skipping installation." -ForegroundColor Yellow
    }
    else {
        Install-Package `
            -PackageId "ApacheFriends.Xampp.8.2" `
            -DisplayName "XAMPP"
    }
}

# ------------------------------------------------------------
# PYTHON REQUIREMENTS
# ------------------------------------------------------------

function Install-PythonRequirements {
    Write-Host "`nInstalling Python requirements..." -ForegroundColor Cyan

    $Requirements = Join-Path $RootPath "requirements.txt"

    if (-not (Test-Path -LiteralPath $Requirements)) {
        throw "requirements.txt was not found: $Requirements"
    }

    $Py = Get-Command py -ErrorAction SilentlyContinue
    $Python = Get-Command python -ErrorAction SilentlyContinue

    if ($Py) {
        $PythonCommand = $Py.Source
        $PythonArguments = @("-3", "-m")
    }
    elseif ($Python) {
        $PythonCommand = $Python.Source
        $PythonArguments = @("-m")
    }
    else {
        throw "Python was not found. Restart PowerShell after installation."
    }

    & $PythonCommand @PythonArguments pip install --upgrade pip

    if ($LASTEXITCODE -ne 0) {
        throw "Could not update pip."
    }

    & $PythonCommand @PythonArguments pip install -r $Requirements

    if ($LASTEXITCODE -ne 0) {
        throw "Python requirements installation failed."
    }

    Write-Host "Python requirements installed successfully." -ForegroundColor Green
}

# ------------------------------------------------------------
# GUI PREFERENCES
# ------------------------------------------------------------

function Preferences {
    $LanguageChoice = Read-Choice `
        -Prompt "`nSELECT YOUR GUI DEFAULT LANGUAGE`n(1) ENGLISH`n(2) ITALIANO`n(3) FRANCAIS" `
        -Allowed @("1", "2", "3")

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

    Write-Host "GUI-LANGUAGE: $Language"

    $ThemeChoice = Read-Choice `
        -Prompt "`nSELECT YOUR GUI DEFAULT THEME`n(1) LIGHT`n(2) DARK`n(3) HIGH-CONTRAST" `
        -Allowed @("1", "2", "3")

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

    Write-Host "GUI-THEME: $Theme"
}

# ------------------------------------------------------------
# EMAIL SETTINGS
# ------------------------------------------------------------

function Mail_Options {
    $Choice = Read-Choice `
        -Prompt "`nWOULD YOU LIKE TO ENABLE EMAIL OPTION? (1) YES (2) NO" `
        -Allowed @("1", "2")

    if ($Choice -eq "1") {
        $script:Status = "Enabled"
        $script:Email = Read-Required "INSERT YOUR EMAIL ADDRESS"

        do {
            $script:Password = Read-PlainPassword "INSERT YOUR EMAIL PASSWORD"
        } while ([string]::IsNullOrWhiteSpace($script:Password))

        $script:Destination = Read-Required "INSERT YOUR DESTINATION EMAIL"
        $script:Server = Read-Required "INSERT YOUR SMTP SERVER"

        do {
            $PortInput = Read-Required "INSERT YOUR SMTP SERVER PORT"
            $PortNumber = 0
            $ValidPort = [int]::TryParse($PortInput, [ref]$PortNumber)
        } while (-not $ValidPort -or $PortNumber -lt 1 -or $PortNumber -gt 65535)

        $script:Port = [string]$PortNumber
    }
    else {
        $script:Status = "Disabled"
        $script:Email = "None"
        $script:Password = "None"
        $script:Destination = "None"
        $script:Server = "None"
        $script:Port = "None"
    }
}

# ------------------------------------------------------------
# MANUAL SETTINGS
# ------------------------------------------------------------

function Options {
    do {
        $script:Update_Password = Read-PlainPassword "INSERT YOUR UPDATE PASSWORD"
    } while ([string]::IsNullOrWhiteSpace($script:Update_Password))

    $script:Api = Read-Host "INSERT YOUR WHOIS API KEY (LEAVE EMPTY IF YOU DO NOT HAVE ONE)"

    if ([string]::IsNullOrWhiteSpace($script:Api)) {
        $script:Api = "None"
    }

    $script:Proxy_List = Read-Host "INSERT YOUR PROXY LIST (LEAVE EMPTY FOR DEFAULT)"

    if ([string]::IsNullOrWhiteSpace($script:Proxy_List)) {
        $script:Proxy_List = "Proxies/Proxy_list.txt"
    }

    $script:Useragent_List = Read-Host "INSERT YOUR USERAGENT LIST (LEAVE EMPTY FOR DEFAULT)"

    if ([string]::IsNullOrWhiteSpace($script:Useragent_List)) {
        $script:Useragent_List = "Useragents/Useragent.txt"
    }

    $LogChoice = Read-Choice `
        -Prompt "`nSAVE YOUR LOG SESSION? (1) YES (2) NO" `
        -Allowed @("1", "2")

    $script:Log_Session = if ($LogChoice -eq "1") { "True" } else { "False" }

    $DatabaseChoice = Read-Choice `
        -Prompt "`nALLOW DATABASE ACCESS FROM OTHER DEVICES ON THE SAME NETWORK? (1) YES (2) NO" `
        -Allowed @("1", "2")

    $script:Token = if ($DatabaseChoice -eq "1") { "True" } else { "False" }

    $AccessChoice = Read-Choice `
        -Prompt "`nENABLE DATABASE LOGIN CREDENTIALS? (1) YES (2) NO" `
        -Allowed @("1", "2")

    if ($AccessChoice -eq "1") {
        $script:Access = "True"

        $LoginJson = @{
            Database = @{
                Status = "Active"
            }
        }

        $UsersJson = @{
            Users = @(
                @{
                    Username = "Admin"
                    Password = ""
                }
            )
        }

        Write-Host "`nNo default password is installed. Create the administrator through the application's setup process." -ForegroundColor Yellow
    }
    else {
        $script:Access = "False"

        $LoginJson = @{
            Database = @{
                Status = "Deactive"
            }
        }

        $UsersJson = @{
            Users = @(
                @{
                    Username = "None"
                    Password = "None"
                }
            )
        }
    }

    Write-JsonFile `
        -Path (Join-Path $RootPath "GUI\Credentials\Login.json") `
        -Data $LoginJson

    Write-JsonFile `
        -Path (Join-Path $RootPath "GUI\Credentials\Users.json") `
        -Data $UsersJson

    $LangChoice = Read-Choice `
        -Prompt "`nSELECT YOUR CLI LANGUAGE`n(1) ENGLISH`n(2) ITALIANO`n(3) FRANCAIS" `
        -Allowed @("1", "2", "3")

    $script:Cli = switch ($LangChoice) {
        "1" { "english" }
        "2" { "italian" }
        "3" { "french" }
    }

    $DateChoice = Read-Choice `
        -Prompt "`nSELECT YOUR DATE FORMAT`n(1) EUROPE (DD/MM/YYYY)`n(2) USA (MM/DD/YYYY)`n(3) ASIA (YYYY/MM/DD)" `
        -Allowed @("1", "2", "3")

    $script:Date = switch ($DateChoice) {
        "1" { "eu" }
        "2" { "us" }
        "3" { "as" }
    }

    Preferences
    Write-Configuration
}

# ------------------------------------------------------------
# CONFIGURATION
# ------------------------------------------------------------

function Write-Configuration {
    $Lines = @(
        "; THIS FILE WAS GENERATED BY THE MR.HOLMES INSTALLER"
        "; DO NOT CHANGE THE PARAMETER NAMES"
        ""
        "[Smtp]"
        "status= $script:Status"
        "email= $script:Email"
        "password= $script:Password"
        "destination= $script:Destination"
        "server= $script:Server"
        "port= $script:Port"
        ""
        "[Settings]"
        "password= $script:Update_Password"
        "api_key= $script:Api"
        "proxy_list= $script:Proxy_List"
        "useragent_list= $script:Useragent_List"
        "show_logs= $script:Log_Session"
        "database= $script:Token"
        "language= $script:Cli"
        "date_format= $script:Date"
        "path= $RootPath"
    )

    Write-Utf8File `
        -Path $ConfigPath `
        -Content ($Lines -join [Environment]::NewLine)
}

# ------------------------------------------------------------
# AUTOMATIC INSTALLATION
# ------------------------------------------------------------

function AutoInstaller {
    Write-Host "`nAUTO-INSTALLER MODE..." -ForegroundColor Cyan

    Packet_Installer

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

    $script:Status = "Disabled"
    $script:Email = "None"
    $script:Password = "None"
    $script:Destination = "None"
    $script:Server = "None"
    $script:Port = "None"

    # Update functionality remains disabled until configured manually.
    $script:Update_Password = "DISABLED_USE_MANUAL_REVIEWED_UPDATE"

    $script:Api = "None"
    $script:Proxy_List = "Proxies/Proxy_list.txt"
    $script:Useragent_List = "Useragents/Useragent.txt"
    $script:Log_Session = "False"
    $script:Token = "False"
    $script:Cli = "english"
    $script:Date = "eu"

    Write-Configuration

    Write-Host "`nEMAIL-SERVER: DISABLED"
    Write-Host "SHOW-LOGS: FALSE"
    Write-Host "UPDATE-PASSWORD: DISABLED"
    Write-Host "API-KEY: None"
    Write-Host "PROXIES: DEFAULT"
    Write-Host "CLI-LANGUAGE: ENGLISH"
    Write-Host "GUI-LANGUAGE: ENGLISH"
    Write-Host "GUI-THEME: LIGHT"
    Write-Host "DATE-FORMAT: EUROPE"
}

# ------------------------------------------------------------
# MAIN INSTALLER
# ------------------------------------------------------------

function Installer {
    Write-Host "`nWELCOME TO THE MR.HOLMES INSTALLATION MANAGER" -ForegroundColor Green

    $Decision = Read-Choice `
        -Prompt "`nWOULD YOU LIKE TO BEGIN? (1) YES (2) NO" `
        -Allowed @("1", "2")

    if ($Decision -eq "2") {
        Write-Host "Installation cancelled." -ForegroundColor Yellow
        return $false
    }

    $Mode = Read-Choice `
        -Prompt "`nSELECT INSTALLATION MODE`n(1) MANUAL INSTALLATION`n(2) AUTOMATIC INSTALLATION" `
        -Allowed @("1", "2")

    if ($Mode -eq "1") {
        Packet_Installer
        Mail_Options
        Options
    }
    else {
        AutoInstaller
    }

    Install-PythonRequirements

    $DisplayFile = Join-Path $RootPath "Display\Display.txt"
    Write-Utf8File -Path $DisplayFile -Content "Desktop"

    Write-Host "`nINSTALLATION COMPLETED." -ForegroundColor Green
    Write-Host "Project directory: $RootPath"
    Write-Host "Configuration: $ConfigPath"

    return $true
}

# ------------------------------------------------------------
# START
# ------------------------------------------------------------

try {
    Ensure-ProjectFolders
    Set-Location -LiteralPath $RootPath

    Banner

    $Completed = Installer

    if (-not $Completed) {
        exit 0
    }
}
catch {
    Write-Host "`nINSTALLATION ERROR:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host "`nCheck the error above before trying again." -ForegroundColor Yellow
    exit 1
}
