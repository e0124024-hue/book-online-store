<#
PowerShell helper: install-git-and-push.ps1

What it does:
 - Checks if `git` is available.
 - If not available, downloads the Git for Windows installer and runs it (requests elevation).
 - After ensuring `git` exists, it initializes a git repo (if needed), commits, adds the provided remote, and attempts to push.

Usage (run as Administrator for installer step):
 PowerShell -ExecutionPolicy Bypass -File .\install-git-and-push.ps1 -RepoUrl "https://github.com/username/repo.git"

Notes:
 - The script will prompt for credentials when pushing to an HTTPS remote (use a PAT if 2FA is enabled).
 - Silent install requires elevation. The script will request elevation when running the installer.
 - If you prefer manual steps, skip running the installer section and just run the git commands after installing Git.
#>

param(
    [Parameter(Mandatory=$true)]
    [string]
    $RepoUrl
)

function Write-Info($msg){ Write-Host "[INFO] $msg" -ForegroundColor Cyan }
function Write-Warn($msg){ Write-Host "[WARN] $msg" -ForegroundColor Yellow }
function Write-Err($msg){ Write-Host "[ERROR] $msg" -ForegroundColor Red }

# 1) Check for git
$gitCmd = Get-Command git -ErrorAction SilentlyContinue
if (-not $gitCmd) {
    Write-Info "Git not found on PATH. Attempting to download and install Git for Windows."

    $installerUrl = 'https://github.com/git-for-windows/git/releases/latest/download/Git-64-bit.exe'
    $tempInstaller = Join-Path $env:TEMP 'Git-Installer.exe'

    try {
        Write-Info "Downloading Git installer to $tempInstaller ..."
        Invoke-WebRequest -Uri $installerUrl -OutFile $tempInstaller -UseBasicParsing -ErrorAction Stop
    } catch {
        Write-Err "Failed to download Git installer. Check your internet connection or download manually from https://git-scm.com/download/win"
        exit 1
    }

    # Run the installer elevated and silently if possible
    Write-Info "Running Git installer (elevation may be required)."
    $args = '/VERYSILENT', '/NORESTART'
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $tempInstaller
    $psi.Arguments = $args -join ' '
    $psi.Verb = 'runas'     # request elevation
    $psi.UseShellExecute = $true

    try {
        $p = [System.Diagnostics.Process]::Start($psi)
        $p.WaitForExit()
    } catch {
        Write-Err "Installer failed or was cancelled. You can install Git manually from https://git-scm.com/download/win and then re-run this script (skip the install part)."
        exit 1
    }

    # After installation, try to find git executable (it may require a new shell session)
    Start-Sleep -Seconds 2
}

# Try to find git again (we'll look in common install paths if not on PATH yet)
$gitPath = (Get-Command git -ErrorAction SilentlyContinue)?.Source
if (-not $gitPath) {
    $possible = @(
        "$env:ProgramFiles\\Git\\cmd\\git.exe",
        "$env:ProgramFiles(x86)\\Git\\cmd\\git.exe",
        "$env:ProgramFiles\\Git\\bin\\git.exe",
        "$env:ProgramFiles(x86)\\Git\\bin\\git.exe"
    )
    foreach ($p in $possible) {
        if (Test-Path $p) { $gitPath = $p; break }
    }
}

if (-not $gitPath) {
    Write-Warn "Git was not found after installation. You may need to open a new terminal session or add Git to PATH."
    Write-Info "If Git is installed, please close and reopen PowerShell and then run the git commands below manually."
    Write-Host "
Manual commands to run after you install Git:
  git --version
  git init
  git add .
  git commit -m \"Initial commit\"
  git remote add origin $RepoUrl
  git push -u origin main  # or 'master' depending on your remote
" -ForegroundColor Green
    exit 0
}

Write-Info "Using git at: $gitPath"

# 2) Run git initializer & push
Push-Location -Path (Split-Path -Path $MyInvocation.MyCommand.Definition -Parent) | Out-Null
$projectRoot = Resolve-Path -Path '.'
Push-Location $projectRoot

# If this directory already has .git, keep it; otherwise init
if (-not (Test-Path '.git')) {
    Write-Info "Initializing local git repository..."
    & git init
} else {
    Write-Info "Repository already initialized.";
}

# stage changes
Write-Info "Staging files..."
& git add .

# commit (if there are changes)
Write-Info "Committing..."
$commitOutput = & git commit -m "Initial commit from script" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Warn "Commit returned non-zero exit code. It may mean there are no changes to commit or an error occurred. Output: $commitOutput"
} else {
    Write-Info "Commit successful."
}

# Add remote if not present
$existingRemotes = & git remote -v
if ($existingRemotes -notmatch [regex]::Escape($RepoUrl)) {
    Write-Info "Adding remote origin -> $RepoUrl"
    & git remote add origin $RepoUrl
} else {
    Write-Info "Remote already configured."
}

# Attempt to push to main first, fall back to master
Write-Info "Attempting to push to 'main' (you will be prompted for credentials if required)..."
& git branch -M main 2>$null
& git push -u origin main
if ($LASTEXITCODE -ne 0) {
    Write-Warn "Push to 'main' failed; attempting push to 'master'..."
    & git branch -M master 2>$null
    & git push -u origin master
    if ($LASTEXITCODE -ne 0) {
        Write-Err "Both push attempts failed. Check your network, repository URL and credentials."
        exit 1
    }
}

Write-Info "Push succeeded. Repository is now on remote: $RepoUrl"

Pop-Location
