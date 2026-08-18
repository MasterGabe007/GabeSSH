
# GabeSSH PowerShell Module Dependencies Check and Auto-Install
# GabeSSH_Dependencies_Check_and_Install.ps1
# This script checks for required dependencies (ssh and sshpass) and installs them via winget if missing.

$missingDependencies = @()

# Check for OpenSSH Client
if (-not (Get-Command "ssh" -ErrorAction SilentlyContinue)) {
    $missingDependencies += @{ Name = "ssh"; Id = "Microsoft.OpenSSH.Client" }
}

# Check for sshpass (Windows port)
if (-not (Get-Command "sshpass" -ErrorAction SilentlyContinue)) {
    $missingDependencies += @{ Name = "sshpass"; Id = "xhcoding.sshpass-win32" }
}

# If both are installed, exit gracefully
if ($missingDependencies.Count -eq 0) {
    Write-Host "Success: All dependencies (ssh and sshpass) are already installed and available in your PATH." -ForegroundColor Green
    exit
}

# Warn user about missing dependencies
Write-Host "The following required dependencies for GabeSSH are missing:" -ForegroundColor Yellow
foreach ($dep in $missingDependencies) {
    Write-Host " - $($dep.Name)" -ForegroundColor Yellow
}
Write-Host ""

# Prompt for installation
$response = Read-Host "Would you like to automatically install the missing dependencies using winget? (Y/N)"

if ($response -match "^[yY]") {
    Write-Host "`nStarting installation..." -ForegroundColor Cyan
    
    foreach ($dep in $missingDependencies) {
        Write-Host "Installing $($dep.Name) ($($dep.Id))..." -ForegroundColor Cyan
        
        # We use --accept-source-agreements and --accept-package-agreements to minimize interactive prompts during installation
        $installCommand = "winget install -e --id $($dep.Id) --accept-source-agreements --accept-package-agreements"
        Invoke-Expression $installCommand
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "$($dep.Name) installed successfully.`n" -ForegroundColor Green
        } else {
            Write-Host "Failed to install $($dep.Name). Please check the winget output above.`n" -ForegroundColor Red
        }
    }
    
    Write-Host "Dependency check and installation process complete!" -ForegroundColor Cyan
    Write-Host "IMPORTANT: Please close and reopen your PowerShell window (or restart your PC) to ensure the newly installed tools are registered in your system's PATH variable." -ForegroundColor Yellow
} else {
    Write-Host "Installation cancelled. Please note that GabeSSH requires these tools to function correctly." -ForegroundColor Red
}