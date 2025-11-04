# Requires: Windows 11 with winget (App Installer). Run PowerShell as Administrator.
# Purpose: Install Flutter, Java/JDK, Maven, Gradle, Docker Desktop, Node/npm + Angular CLI, Python + PySpark, VS Code, Cursor, Eclipse, Git.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Write-Section {
	param([string]$Message)
	Write-Host "`n=== $Message ===" -ForegroundColor Cyan
}

function Assert-Administrator {
	$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
	if (-not $principal.IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)) {
		Write-Error "Please run this script in an elevated PowerShell (Run as administrator)."
	}
}

function Ensure-Tls12 {
	[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
}

function Test-WingetAvailable {
	try { winget --version | Out-Null; return $true } catch { return $false }
}

function Install-WingetPackage {
	param(
		[Parameter(Mandatory=$true)][string]$Id,
		[string]$Name = $null,
		[string]$Source = $null
	)
	$display = if ($Name) { $Name } else { $Id }
	Write-Host "Installing: $display" -ForegroundColor Yellow
	$common = @('--silent','--accept-package-agreements','--accept-source-agreements')
	$sourceArgs = if ($Source) { @('--source', $Source) } else { @() }
	try {
		winget install -e --id $Id @common @sourceArgs | Out-Null
		Write-Host "Installed: $display" -ForegroundColor Green
	}
	catch {
		Write-Warning "Failed to install $display via winget. Continuing. Error: $($_.Exception.Message)"
	}
}

function Ensure-Path {
	param([string]$PathToAdd)
	if (-not $PathToAdd) { return }
	$envPaths = [System.Environment]::GetEnvironmentVariable('Path','Machine') -split ';'
	if ($envPaths -notcontains $PathToAdd) {
		$joined = ([string]::Join(';', ($envPaths + $PathToAdd)) ).Trim(';')
		[System.Environment]::SetEnvironmentVariable('Path', $joined, 'Machine')
		Write-Host "Added to PATH: $PathToAdd" -ForegroundColor Green
	}
}

function Exec-OrWarn {
	param([string]$Command)
	try { Invoke-Expression $Command } catch { Write-Warning "Command failed: $Command`n$($_.Exception.Message)" }
}

Assert-Administrator
Ensure-Tls12

if (-not (Test-WingetAvailable)) {
	Write-Error "winget is not available. Install 'App Installer' from Microsoft Store, then rerun."
}

Write-Section "Installing base tools via winget"
# VCS & terminals
Install-WingetPackage -Id Git.Git -Name "Git"

# IDEs
Install-WingetPackage -Id Microsoft.VisualStudioCode -Name "Visual Studio Code"
Install-WingetPackage -Id Cursor.Cursor -Name "Cursor Editor"
Install-WingetPackage -Id EclipseFoundation.Eclipse -Name "Eclipse IDE"

# Runtimes & build tools
Install-WingetPackage -Id EclipseAdoptium.Temurin.21.JDK -Name "Temurin JDK 21"
Install-WingetPackage -Id Apache.Maven -Name "Apache Maven"
Install-WingetPackage -Id Gradle.Gradle -Name "Gradle"

# Node & tooling
Install-WingetPackage -Id OpenJS.NodeJS.LTS -Name "Node.js LTS"

# Python
Install-WingetPackage -Id Python.Python.3 -Name "Python 3"

# Docker Desktop for Windows (for Spring Boot + Docker workflows)
Install-WingetPackage -Id Docker.DockerDesktop -Name "Docker Desktop"

# Flutter SDK & Android Studio for Flutter development
Install-WingetPackage -Id Google.Flutter -Name "Flutter SDK"
Install-WingetPackage -Id Google.AndroidStudio -Name "Android Studio"

# Optional: Spring Tools for Eclipse (best effort; may change over time)
Install-WingetPackage -Id VMware.SpringTools4forEclipse -Name "Spring Tools 4 for Eclipse"

Write-Section "Configuring global npm and Python packages"
# Ensure npm is on PATH in current session
$env:Path = [System.Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [System.Environment]::GetEnvironmentVariable('Path','User')

# Angular CLI
Exec-OrWarn "npm install -g @angular/cli"

# Upgrade pip and install PySpark
Exec-OrWarn "python -m pip install --upgrade pip"
Exec-OrWarn "python -m pip install pyspark"

Write-Section "Setting environment variables (JAVA_HOME if not set)"
if (-not (Get-ChildItem Env:JAVA_HOME -ErrorAction SilentlyContinue)) {
	# Try common Temurin install path
	$temurin = Get-ChildItem "C:\\Program Files\\Eclipse Adoptium" -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
	if ($temurin) {
		$jdk = Get-ChildItem -Path $temurin.FullName -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'jdk-' } | Sort-Object Name -Descending | Select-Object -First 1
		if ($jdk) {
			[Environment]::SetEnvironmentVariable('JAVA_HOME', $jdk.FullName, 'Machine')
			Write-Host "JAVA_HOME set to $($jdk.FullName)" -ForegroundColor Green
		}
	}
}

# Ensure common bin dirs are on PATH
Ensure-Path -PathToAdd "$Env:USERPROFILE\\AppData\\Roaming\\npm"
Ensure-Path -PathToAdd "$Env:USERPROFILE\\AppData\\Local\\Programs\\Python\\Python311\\Scripts"
Ensure-Path -PathToAdd "$Env:USERPROFILE\\AppData\\Local\\Programs\\Python\\Python312\\Scripts"
Ensure-Path -PathToAdd "$Env:USERPROFILE\\AppData\\Local\\Programs\\Python\\Python313\\Scripts"

Write-Section "Version summary"
function Show-Version {
	param([string]$Label,[string]$Command)
	Write-Host ("- {0}:" -f $Label) -ForegroundColor White
	try { Invoke-Expression $Command } catch { Write-Warning "  (not found)" }
}

Show-Version -Label "Flutter" -Command "flutter --version"
Show-Version -Label "Java" -Command "& java -version"
Show-Version -Label "Maven" -Command "mvn -v"
Show-Version -Label "Gradle" -Command "gradle -v"
Show-Version -Label "Docker" -Command "docker --version"
Show-Version -Label "Node" -Command "node -v"
Show-Version -Label "npm" -Command "npm -v"
Show-Version -Label "Angular CLI" -Command "ng version"
Show-Version -Label "Python" -Command "python --version"
Show-Version -Label "PySpark" -Command "python -c 'import pyspark, sys; print(pyspark.__version__)'"
Show-Version -Label "VS Code" -Command "code --version"
Show-Version -Label "Cursor" -Command "cursor --version"
Show-Version -Label "Eclipse" -Command "& 'C:\\Program Files\\eclipse\\eclipse.exe' -version"
Show-Version -Label "Git" -Command "git --version"

Write-Section "All done"
Write-Host "If versions don't appear, open a new PowerShell window to reload PATH. Some tools (Docker Desktop, Android Studio) may require a logout or reboot after first install." -ForegroundColor Yellow


