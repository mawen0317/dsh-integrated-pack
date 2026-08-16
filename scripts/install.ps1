# ============================================
# DSH Integrated Pack - Main Installer
# ============================================

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PackRoot = Split-Path -Parent $ScriptDir
$LogDir = "$env:USERPROFILE\.dsh"
$LogFile = "$LogDir\install.log"
$DSHHome = "$env:USERPROFILE\.dsh"
$InstallSuccess = $true

# --- Helpers ---
function Write-Step($msg) { Write-Host "`n>> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "   [OK] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "   [WARN] $msg" -ForegroundColor Yellow }
function Write-Fail($msg) { Write-Host "   [FAIL] $msg" -ForegroundColor Red; $script:InstallSuccess = $false }
function Write-Log($msg)  { Add-Content -Path $LogFile -Value "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $msg" -ErrorAction SilentlyContinue }

# --- Init log ---
New-Item -ItemType Directory -Path $LogDir -Force -ErrorAction SilentlyContinue | Out-Null
[System.IO.File]::WriteAllText($LogFile, "", (New-Object System.Text.UTF8Encoding($false)))
Write-Log "=== DSH Integrated Pack Installer started ==="
Write-Log "PackRoot: $PackRoot"
Write-Log "DSH_HOME: $DSHHome"

# ============================================
# STEP 1: Check / Install Node.js
# ============================================
Write-Step "Step 1/8: Checking Node.js..."

$nodeCmd = $null
$nodeVersion = $null

$possiblePaths = @(
    "$env:USERPROFILE\.workbuddy\binaries\node\versions\22.22.2\node.exe",
    "$env:ProgramFiles\nodejs\node.exe",
    "$env:LOCALAPPDATA\Programs\node\node.exe",
    "$env:ProgramFiles(x86)\nodejs\node.exe"
)

$onPath = Get-Command node -ErrorAction SilentlyContinue
if ($onPath) { $possiblePaths += $onPath.Source }

foreach ($p in $possiblePaths) {
    if ($p -and (Test-Path $p)) {
        try {
            $ver = & $p --version 2>$null
            if ($ver -match 'v(\d+)\.(\d+)\.(\d+)') {
                $major = [int]$Matches[1]
                $minor = [int]$Matches[2]
                if ($major -ge 23 -or ($major -eq 22 -and $minor -ge 0)) {
                    $nodeCmd = $p
                    $nodeVersion = $ver
                    break
                }
            }
        } catch {}
    }
}

if ($nodeCmd) {
    Write-Ok "Node.js found: $nodeVersion"
    Write-Log "Node.js found: $nodeVersion at $nodeCmd"
} else {
    Write-Host "   Node.js not found. Downloading Node.js v22.18.0..." -ForegroundColor Yellow
    Write-Log "Node.js not found, downloading..."

    $nodeInstallDir = "$env:USERPROFILE\.dsh-pack\node"
    New-Item -ItemType Directory -Path $nodeInstallDir -Force | Out-Null

    $nodeUrl = "https://nodejs.org/dist/v22.18.0/node-v22.18.0-win-x64.zip"
    $nodeZip = "$nodeInstallDir\node.zip"

    Write-Host "   Downloading (~30MB, please wait)..."
    Write-Log "Downloading Node.js from $nodeUrl"

    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $wc = New-Object System.Net.WebClient
        $wc.DownloadFile($nodeUrl, $nodeZip)
        Write-Ok "Download complete"
    } catch {
        Write-Fail "Failed to download Node.js: $_"
        Write-Log "Node.js download failed: $_"
        throw
    }

    Write-Host "   Extracting..."
    Expand-Archive -Path $nodeZip -DestinationPath $nodeInstallDir -Force
    $nodeCmd = "$nodeInstallDir\node-v22.18.0-win-x64\node.exe"

    if (-not (Test-Path $nodeCmd)) {
        Write-Fail "Node.js extraction failed"
        throw "Node.js extraction failed"
    }

    $nodeBinDir = Split-Path $nodeCmd
    $env:PATH = "$nodeBinDir;$env:PATH"

    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$nodeBinDir*") {
        [Environment]::SetEnvironmentVariable("Path", "$nodeBinDir;$currentPath", "User")
        Write-Log "Added $nodeBinDir to user PATH"
    }

    Remove-Item $nodeZip -Force -ErrorAction SilentlyContinue
    $nodeVersion = & $nodeCmd --version 2>$null
    Write-Ok "Node.js installed: $nodeVersion"
    Write-Log "Node.js installed: $nodeVersion at $nodeCmd"
}

# ============================================
# STEP 2: Check / Install Git
# ============================================
Write-Step "Step 2/8: Checking Git..."

$gitAvailable = $false
$gitCmd = Get-Command git -ErrorAction SilentlyContinue
if ($gitCmd) {
    $gitAvailable = $true
    Write-Ok "Git found"
    Write-Log "Git found at $($gitCmd.Source)"
} else {
    Write-Host "   Git not found. GitHub plugins need Git." -ForegroundColor Yellow
    Write-Host "   Attempting to install Git..." -ForegroundColor Yellow

    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        try {
            & winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements 2>&1 | ForEach-Object { Write-Log "$_" }
            $env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
            $gitCmd = Get-Command git -ErrorAction SilentlyContinue
            if ($gitCmd) { $gitAvailable = $true }
        } catch { Write-Log "winget install failed: $_" }
    }

    if (-not $gitAvailable) {
        Write-Warn "Git not available. GitHub plugins will be skipped."
        Write-Warn "You can install them later via the dshmarket plugin marketplace."
        Write-Log "Git not available - GitHub plugins will be skipped"
    }
}

# ============================================
# STEP 3: Install DSH CLI
# ============================================
Write-Step "Step 3/8: Installing DeepSeek Harness CLI..."

$dshBin = $null
$onPath = Get-Command dsh -ErrorAction SilentlyContinue
if ($onPath) {
    $dshBin = $onPath.Source
    Write-Ok "DSH already installed"
    Write-Log "DSH found on PATH at $dshBin"
} else {
    $workbuddyDsh = "$env:USERPROFILE\.workbuddy\binaries\node\versions\22.22.2\node_modules\@deepseek-ai\dsh\lib\bin.js"
    if (Test-Path $workbuddyDsh) {
        $dshBin = $workbuddyDsh
        Write-Ok "DSH found in WorkBuddy"
        Write-Log "DSH found at $dshBin"
    } else {
        Write-Host "   Installing @deepseek-ai/dsh@0.1.0-rc.6 globally..."
        Write-Log "Installing @deepseek-ai/dsh@0.1.0-rc.6"

        $npmCmd = Join-Path (Split-Path $nodeCmd) "npm.cmd"
        if (-not (Test-Path $npmCmd)) { $npmCmd = "npm" }

        try {
            & $npmCmd install -g "@deepseek-ai/dsh@0.1.0-rc.6" 2>&1 | ForEach-Object { Write-Log "$_" }
            if ($LASTEXITCODE -ne 0) {
                Write-Fail "npm install -g @deepseek-ai/dsh failed (exit code $LASTEXITCODE)"
                throw "DSH CLI installation failed"
            }
            Write-Ok "DSH CLI installed globally"
            Write-Log "DSH CLI installed globally"
        } catch {
            Write-Fail "Failed to install DSH: $_"
            throw
        }
    }
}

# ============================================
# STEP 4: Create DSH directory structure
# ============================================
Write-Step "Step 4/8: Creating DSH directory structure..."

$dirs = @(
    $DSHHome,
    "$DSHHome\assets",
    "$DSHHome\memory",
    "$DSHHome\storages",
    "$DSHHome\sessions",
    "$DSHHome\attachments",
    "$DSHHome\profiles",
    "$DSHHome\profiles\web",
    "$DSHHome\profiles\headless"
)

foreach ($d in $dirs) {
    New-Item -ItemType Directory -Path $d -Force -ErrorAction SilentlyContinue | Out-Null
}

Write-Ok "Directory structure created"
Write-Log "Created DSH directory structure"

# ============================================
# STEP 5: Deploy config files
# ============================================
Write-Step "Step 5/8: Deploying configuration files..."

# settings.yaml (only if not exists)
$settingsDst = "$DSHHome\settings.yaml"
if (-not (Test-Path $settingsDst)) {
    Copy-Item "$PackRoot\config\settings.yaml" $settingsDst -Force
    Write-Ok "settings.yaml deployed"
} else {
    Write-Warn "settings.yaml exists, skipped"
}

# cordis.patch.yml (always overwrite)
Copy-Item "$PackRoot\config\cordis.patch.yml" "$DSHHome\cordis.patch.yml" -Force
Write-Ok "cordis.patch.yml deployed"

# Assets (only if not exists)
$assetsSrc = "$PackRoot\assets"
$assetsDst = "$DSHHome\assets"
if (Test-Path $assetsSrc) {
    Get-ChildItem $assetsSrc -File | ForEach-Object {
        $dstFile = Join-Path $assetsDst $_.Name
        if (-not (Test-Path $dstFile)) { Copy-Item $_.FullName $dstFile -Force }
    }
    Write-Ok "Assets deployed"
}

Write-Log "Config files deployed"

# ============================================
# STEP 6: Initialize web profile
# ============================================
Write-Step "Step 6/8: Initializing web profile..."

$webDir = "$DSHHome\profiles\web"

Copy-Item "$PackRoot\config\web\package.json" "$webDir\package.json" -Force
Copy-Item "$PackRoot\config\.npmrc" "$webDir\.npmrc" -Force
Copy-Item "$PackRoot\config\web\pnpm-workspace.yaml" "$webDir\pnpm-workspace.yaml" -Force
Copy-Item "$PackRoot\config\web\cordis.patch.yml" "$webDir\cordis.patch.yml" -Force
Write-Ok "Web profile config deployed"
Write-Log "Web profile initialized"

# Deploy anchored-standard preset
$presetSrc = "$PackRoot\presets\anchored-standard"
$presetDst = "$DSHHome\.agent-presets\anchored-standard"
if (Test-Path $presetSrc) {
    New-Item -ItemType Directory -Path $presetDst -Force | Out-Null
    Copy-Item "$presetSrc\*" $presetDst -Force
    Write-Ok "anchored-standard preset deployed"
    Write-Log "Deployed anchored-standard preset"
}

# ============================================
# STEP 7: Install plugins via pnpm
# ============================================
Write-Step "Step 7/8: Installing plugins (this may take a few minutes)..."

Write-Host ""
Write-Host "   Plugins to install:" -ForegroundColor White
Write-Host "     - dshmarket (plugin marketplace)" -ForegroundColor Gray
Write-Host "     - hindsight-coding-agents (AI coding)" -ForegroundColor Gray
if ($gitAvailable) {
    Write-Host "     - gal-view (Galgame UI)" -ForegroundColor Gray
    Write-Host "     - dsh-reasoning-effort (model slider)" -ForegroundColor Gray
    Write-Host "     - dsh-ui-status-label (status label)" -ForegroundColor Gray
}
Write-Host ""

# Find pnpm - prefer .cmd over .ps1
$pnpmPath = $null

$pnpmCmdCheck = Get-Command pnpm.cmd -ErrorAction SilentlyContinue
if ($pnpmCmdCheck) { $pnpmPath = $pnpmCmdCheck.Source }

if (-not $pnpmPath) {
    $siblingPnpm = Join-Path (Split-Path $nodeCmd) "pnpm.cmd"
    if (Test-Path $siblingPnpm) { $pnpmPath = $siblingPnpm }
}

if (-not $pnpmPath) {
    $wbPnpm = "$env:USERPROFILE\.workbuddy\binaries\node\versions\22.22.2\pnpm.cmd"
    if (Test-Path $wbPnpm) { $pnpmPath = $wbPnpm }
}

if (-not $pnpmPath) {
    $pnpmExeCheck = Get-Command pnpm.exe -ErrorAction SilentlyContinue
    if ($pnpmExeCheck) { $pnpmPath = $pnpmExeCheck.Source }
}

if (-not $pnpmPath) {
    Write-Host "   Installing pnpm via corepack..." -ForegroundColor Yellow
    & $nodeCmd -e "require('child_process').execSync('corepack enable pnpm', {stdio:'inherit'})" 2>$null
    $pnpmPath = Join-Path (Split-Path $nodeCmd) "pnpm.cmd"
    if (-not (Test-Path $pnpmPath)) { $pnpmPath = "pnpm" }
}

Write-Log "Using pnpm: $pnpmPath"
$env:npm_config_registry = "https://registry.npmjs.org/"

# Install npm packages
Write-Host "   Installing npm packages..."
Write-Log "Running pnpm install in $webDir"

try {
    $p = Start-Process -FilePath $pnpmPath -ArgumentList "install","--no-frozen-lockfile" -WorkingDirectory $webDir -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$LogDir\install-pnpm-stdout.log" -RedirectStandardError "$LogDir\install-pnpm-stderr.log"

    if ($p.ExitCode -ne 0) {
        $stderr = Get-Content "$LogDir\install-pnpm-stderr.log" -ErrorAction SilentlyContinue
        Write-Fail "pnpm install failed (exit code $($p.ExitCode))"
        Write-Log "pnpm install failed: $stderr"
    } else {
        Write-Ok "npm packages installed"
    }
} catch {
    Write-Fail "pnpm install error: $_"
}

# Install GitHub plugins
$githubPlugins = @(
    @{ name = "gal-view";                spec = "Ayase34/gal-view" },
    @{ name = "dsh-reasoning-effort";    spec = "HanaAyane/dsh-reasoning-effort" },
    @{ name = "dsh-ui-status-label";     spec = "alingalingling/ui-status-label" }
)

if ($gitAvailable) {
    foreach ($plugin in $githubPlugins) {
        Write-Host "   Installing $($plugin.name) from GitHub..."
        Write-Log "Installing GitHub plugin: $($plugin.spec)"

        try {
            $p = Start-Process -FilePath $pnpmPath -ArgumentList "add","github:$($plugin.spec)" -WorkingDirectory $webDir -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$LogDir\install-$($plugin.name)-stdout.log" -RedirectStandardError "$LogDir\install-$($plugin.name)-stderr.log"

            if ($p.ExitCode -eq 0) {
                Write-Ok "$($plugin.name) installed"
            } else {
                Write-Warn "$($plugin.name) install failed - install via dshmarket later"
                Write-Log "$($plugin.name) failed with code $($p.ExitCode)"
            }
        } catch {
            Write-Warn "$($plugin.name) install failed: $_"
        }
    }
} else {
    Write-Warn "Git not available - GitHub plugins skipped"
    Write-Warn "Install them later via dshmarket plugin marketplace"
}

Write-Log "Plugin installation complete"

# ============================================
# STEP 8: Verify installation
# ============================================
Write-Step "Step 8/8: Verifying installation..."

$checks = @(
    @{ name = "Node.js";              ok = (Test-Path $nodeCmd) },
    @{ name = "settings.yaml";        ok = (Test-Path "$DSHHome\settings.yaml") },
    @{ name = "cordis.patch.yml";     ok = (Test-Path "$DSHHome\cordis.patch.yml") },
    @{ name = "web/package.json";     ok = (Test-Path "$DSHHome\profiles\web\package.json") },
    @{ name = "web/.npmrc";           ok = (Test-Path "$DSHHome\profiles\web\.npmrc") },
    @{ name = "web/node_modules";     ok = (Test-Path "$DSHHome\profiles\web\node_modules") },
    @{ name = "web/cordis.patch.yml"; ok = (Test-Path "$DSHHome\profiles\web\cordis.patch.yml") },
    @{ name = "web/pnpm-workspace";   ok = (Test-Path "$DSHHome\profiles\web\pnpm-workspace.yaml") },
    @{ name = "anchored-standard";    ok = (Test-Path "$DSHHome\.agent-presets\anchored-standard\preset.yml") }
)

$pluginChecks = @("dshmarket", "@vectorize-io/hindsight-coding-agents")
if ($gitAvailable) {
    $pluginChecks += @("gal-view", "dsh-reasoning-effort", "dsh-ui-status-label")
}
foreach ($pkg in $pluginChecks) {
    $checks += @{ name = "plugin: $pkg"; ok = (Test-Path "$DSHHome\profiles\web\node_modules\$pkg") }
}

foreach ($c in $checks) {
    if ($c.ok) { Write-Ok "$($c.name)" } else { Write-Fail "$($c.name) - MISSING" }
}

Write-Log "Verification: InstallSuccess=$InstallSuccess"

# API key check
$settingsContent = Get-Content "$DSHHome\settings.yaml" -Raw -ErrorAction SilentlyContinue
$hasDirectKey = $settingsContent -match 'apiKey:\s*\S+'
$hasEnvKey = $false
if ($settingsContent -match 'apiKeyEnv:\s*(\S+)') {
    $envName = $Matches[1].Trim()
    $envVal = [Environment]::GetEnvironmentVariable($envName, "User")
    if (-not $envVal) { $envVal = [Environment]::GetEnvironmentVariable($envName, "Machine") }
    $hasEnvKey = [bool]$envVal
}

if (-not $hasDirectKey -and -not $hasEnvKey) {
    Write-Host ""
    Write-Host "   =============================================" -ForegroundColor Yellow
    Write-Host "   ACTION REQUIRED: API Key not configured!" -ForegroundColor Yellow
    Write-Host "" -ForegroundColor Yellow
    Write-Host "   You need an API key from one of:" -ForegroundColor Yellow
    Write-Host "" -ForegroundColor Yellow
    Write-Host "   DeepSeek (recommended, free tier):" -ForegroundColor White
    Write-Host "     https://platform.deepseek.com/api_keys" -ForegroundColor Cyan
    Write-Host "" -ForegroundColor Yellow
    Write-Host "   Xiaomi MiMo:" -ForegroundColor White
    Write-Host "     https://api.xiaomi.com" -ForegroundColor Cyan
    Write-Host "" -ForegroundColor Yellow
    Write-Host "   Set env var or edit settings.yaml" -ForegroundColor White
    Write-Host "   =============================================" -ForegroundColor Yellow
    Write-Log "WARNING: API key not configured"
} else {
    Write-Ok "API key configured"
}

# Final
if ($InstallSuccess) {
    Write-Host ""
    Write-Host "   =============================================" -ForegroundColor Green
    Write-Host "   Installation complete!" -ForegroundColor Green
    Write-Host "   To start: dsh web" -ForegroundColor Cyan
    Write-Host "   =============================================" -ForegroundColor Green
    Write-Log "=== Installation complete (SUCCESS) ==="
} else {
    Write-Host ""
    Write-Host "   =============================================" -ForegroundColor Red
    Write-Host "   Installation completed with errors!" -ForegroundColor Red
    Write-Host "   Check log: $LogFile" -ForegroundColor Yellow
    Write-Host "   =============================================" -ForegroundColor Red
    Write-Log "=== Installation complete (WITH ERRORS) ==="
    exit 1
}
