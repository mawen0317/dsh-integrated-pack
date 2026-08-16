# ============================================
# 🐟 大肥鱼整合包 - 主安装脚本
# DeepSeek Harness Community Pack Installer
# ============================================

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PackRoot = Split-Path -Parent $ScriptDir
$LogDir = "$env:USERPROFILE\.dsh"
$LogFile = "$LogDir\install.log"
$DSHHome = "$env:USERPROFILE\.dsh"

# --- Helpers ---
function Write-Step($msg) { Write-Host "`n>> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "   [OK] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "   [WARN] $msg" -ForegroundColor Yellow }
function Write-Fail($msg) { Write-Host "   [FAIL] $msg" -ForegroundColor Red }
function Write-Log($msg)  { Add-Content -Path $LogFile -Value "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $msg" -ErrorAction SilentlyContinue }

# --- Init log ---
New-Item -ItemType Directory -Path $LogDir -Force -ErrorAction SilentlyContinue | Out-Null
"" | Set-Content $LogFile -Encoding UTF8
Write-Log "=== DSH Integrated Pack Installer started ==="
Write-Log "PackRoot: $PackRoot"
Write-Log "DSH_HOME: $DSHHome"

# ============================================
# STEP 1: Check / Install Node.js
# ============================================
Write-Step "Step 1/7: Checking Node.js..."

$nodeCmd = $null
$nodeVersion = $null

# Check common locations
$possiblePaths = @(
    "$env:USERPROFILE\.workbuddy\binaries\node\versions\22.22.2\node.exe",
    "$env:ProgramFiles\nodejs\node.exe",
    "$env:LOCALAPPDATA\Programs\node\node.exe",
    "$env:ProgramFiles(x86)\nodejs\node.exe"
)

# Also check PATH
$onPath = Get-Command node -ErrorAction SilentlyContinue
if ($onPath) { $possiblePaths += $onPath.Source }

foreach ($p in $possiblePaths) {
    if ($p -and (Test-Path $p)) {
        try {
            $ver = & $p --version 2>$null
            if ($ver -match 'v(\d+)') {
                $major = [int]$Matches[1]
                if ($major -ge 22) {
                    $nodeCmd = $p
                    $nodeVersion = $ver
                    break
                }
            }
        } catch {}
    }
}

if ($nodeCmd) {
    Write-Ok "Node.js found: $nodeVersion ($nodeCmd)"
    Write-Log "Node.js found: $nodeVersion at $nodeCmd"
} else {
    Write-Host "   Node.js 22+ not found. Installing..." -ForegroundColor Yellow
    Write-Log "Node.js not found, downloading..."

    $nodeInstallDir = "$env:USERPROFILE\.dsh-integrated-pack\node"
    New-Item -ItemType Directory -Path $nodeInstallDir -Force | Out-Null

    $nodeUrl = "https://nodejs.org/dist/v22.22.2/node-v22.22.2-win-x64.zip"
    $nodeZip = "$nodeInstallDir\node.zip"

    Write-Host "   Downloading Node.js v22.22.2 (~30MB)..."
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
    $nodeCmd = "$nodeInstallDir\node-v22.22.2-win-x64\node.exe"

    if (-not (Test-Path $nodeCmd)) {
        Write-Fail "Node.js extraction failed"
        throw "Node.js extraction failed"
    }

    # Add to PATH for this session
    $nodeBinDir = Split-Path $nodeCmd
    $env:PATH = "$nodeBinDir;$env:PATH"

    # Add to user PATH permanently
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$nodeBinDir*") {
        [Environment]::SetEnvironmentVariable("Path", "$nodeBinDir;$currentPath", "User")
        Write-Log "Added $nodeBinDir to user PATH"
    }

    # Cleanup zip
    Remove-Item $nodeZip -Force -ErrorAction SilentlyContinue

    $nodeVersion = & $nodeCmd --version 2>$null
    Write-Ok "Node.js installed: $nodeVersion"
    Write-Log "Node.js installed: $nodeVersion at $nodeCmd"
}

# ============================================
# STEP 2: Install DSH CLI
# ============================================
Write-Step "Step 2/7: Installing DeepSeek Harness CLI..."

$dshBin = $null

# Check if DSH is already installed
$onPath = Get-Command dsh -ErrorAction SilentlyContinue
if ($onPath) {
    $dshBin = $onPath.Source
    Write-Ok "DSH already installed: $dshBin"
    Write-Log "DSH already installed at $dshBin"
} else {
    # Check if it exists in WorkBuddy binaries
    $workbuddyDsh = "$env:USERPROFILE\.workbuddy\binaries\node\versions\22.22.2\node_modules\@deepseek-ai\dsh\lib\bin.js"
    if (Test-Path $workbuddyDsh) {
        $dshBin = $workbuddyDsh
        Write-Ok "DSH found in WorkBuddy: $dshBin"
        Write-Log "DSH found at $dshBin"
    } else {
        Write-Host "   Installing @deepseek-ai/dsh globally..."
        Write-Log "Installing @deepseek-ai/dsh via npm"

        $npmCmd = $nodeCmd -replace 'node\.exe$', 'npm.cmd'
        if (-not (Test-Path $npmCmd)) {
            # Find npm alongside node
            $npmCmd = Join-Path (Split-Path $nodeCmd) "npm.cmd"
        }

        try {
            if (Test-Path $npmCmd) {
                & $npmCmd install -g @deepseek-ai/dsh 2>&1 | ForEach-Object { Write-Log $_ }
            } else {
                & $nodeCmd (Get-Command npm -ErrorAction SilentlyContinue).Source install -g @deepseek-ai/dsh 2>&1 | ForEach-Object { Write-Log $_ }
            }
            Write-Ok "DSH CLI installed globally"
            Write-Log "DSH CLI installed globally"
        } catch {
            Write-Fail "Failed to install DSH: $_"
            Write-Log "DSH install failed: $_"
            throw
        }
    }
}

# ============================================
# STEP 3: Create DSH directory structure
# ============================================
Write-Step "Step 3/7: Creating DSH directory structure..."

$dirs = @(
    $DSHHome,
    "$DSHHome\assets",
    "$DSHHome\memory",
    "$DSHHome\storages",
    "$DSHHome\sessions",
    "$DSHHome\attachments",
    "$DSHHome\profiles",
    "$DSHHome\profiles\web",
    "$DSHHome\profiles\headless",
    "$DSHHome\写作",
    "$DSHHome\办公",
    "$DSHHome\扮演"
)

foreach ($d in $dirs) {
    New-Item -ItemType Directory -Path $d -Force -ErrorAction SilentlyContinue | Out-Null
}
Write-Ok "Directory structure created"
Write-Log "Created DSH directory structure"

# ============================================
# STEP 4: Copy config files
# ============================================
Write-Step "Step 4/7: Deploying configuration files..."

# Copy settings.yaml (only if not exists - don't overwrite user config)
$settingsSrc = "$PackRoot\config\settings.yaml"
$settingsDst = "$DSHHome\settings.yaml"
if (-not (Test-Path $settingsDst)) {
    Copy-Item $settingsSrc $settingsDst -Force
    Write-Ok "settings.yaml deployed"
    Write-Log "Copied settings.yaml"
} else {
    Write-Warn "settings.yaml already exists, skipped (not overwriting)"
    Write-Log "settings.yaml exists, skipped"
}

# Copy cordis.patch.yml (always overwrite - this is the pack's core config)
$cordisSrc = "$PackRoot\config\cordis.patch.yml"
$cordisDst = "$DSHHome\cordis.patch.yml"
Copy-Item $cordisSrc $cordisDst -Force
Write-Ok "cordis.patch.yml deployed"
Write-Log "Copied cordis.patch.yml"

# Copy assets (only if not exists)
$assetsSrc = "$PackRoot\assets"
$assetsDst = "$DSHHome\assets"
if (Test-Path $assetsSrc) {
    $assetFiles = Get-ChildItem $assetsSrc -File
    foreach ($f in $assetFiles) {
        $dstFile = Join-Path $assetsDst $f.Name
        if (-not (Test-Path $dstFile)) {
            Copy-Item $f.FullName $dstFile -Force
        }
    }
    Write-Ok "Assets deployed"
    Write-Log "Copied assets"
}

# Copy scenes (only if not exists)
foreach ($scene in @("写作", "办公", "扮演")) {
    $sceneSrc = "$PackRoot\scenes\$scene"
    $sceneDst = "$DSHHome\$scene"
    if (Test-Path $sceneSrc) {
        $sceneFiles = Get-ChildItem $sceneSrc -File -ErrorAction SilentlyContinue
        foreach ($f in $sceneFiles) {
            $dstFile = Join-Path $sceneDst $f.Name
            if (-not (Test-Path $dstFile)) {
                Copy-Item $f.FullName $dstFile -Force
            }
        }
    }
}
Write-Ok "Scenes deployed"
Write-Log "Copied scenes"

# ============================================
# STEP 5: Initialize web profile
# ============================================
Write-Step "Step 5/7: Initializing web profile..."

$webDir = "$DSHHome\profiles\web"

# Copy package.json (always overwrite)
Copy-Item "$PackRoot\config\web\package.json" "$webDir\package.json" -Force
Write-Ok "web/package.json deployed"

# Copy .npmrc (always overwrite)
Copy-Item "$PackRoot\config\.npmrc" "$webDir\.npmrc" -Force
Write-Ok "web/.npmrc deployed (npm official registry)"
Write-Log "Web profile initialized"

# Initialize headless profile if needed
$headlessPkg = "$DSHHome\profiles\headless\package.json"
if (-not (Test-Path $headlessPkg)) {
    @{
        name = "dsh-profile-headless"
        private = $true
        dependencies = @{}
    } | ConvertTo-Json -Depth 3 | Set-Content $headlessPkg -Encoding UTF8
}

# ============================================
# STEP 6: Install plugins via pnpm
# ============================================
Write-Step "Step 6/7: Installing plugins (this may take a few minutes)..."

Write-Host ""
Write-Host "   The following plugins will be installed:" -ForegroundColor White
Write-Host "     - dshmarket (visual plugin marketplace)" -ForegroundColor Gray
Write-Host "     - @vectorize-io/hindsight-coding-agents (AI coding agent)" -ForegroundColor Gray
Write-Host "     - gal-view (Galgame dialog UI)" -ForegroundColor Gray
Write-Host "     - dsh-reasoning-effort (model/reasoning slider)" -ForegroundColor Gray
Write-Host "     - dsh-ui-status-label (status label)" -ForegroundColor Gray
Write-Host ""

# Find pnpm
$pnpmCmd = Get-Command pnpm -ErrorAction SilentlyContinue
$pnpmPath = $null
if ($pnpmCmd) {
    $pnpmPath = $pnpmCmd.Source
} else {
    # Check WorkBuddy bundled pnpm
    $wbPnpm = "$env:USERPROFILE\.workbuddy\binaries\node\versions\22.22.2\pnpm.cmd"
    if (Test-Path $wbPnpm) { $pnpmPath = $wbPnpm }
    # Check alongside node
    $siblingPnpm = Join-Path (Split-Path $nodeCmd) "pnpm.cmd"
    if (Test-Path $siblingPnpm) { $pnpmPath = $siblingPnpm }
}

if (-not $pnpmPath) {
    Write-Host "   Installing pnpm via corepack..." -ForegroundColor Yellow
    Write-Log "Installing pnpm via corepack"
    & $nodeCmd -e "require('child_process').execSync('corepack enable pnpm', {stdio:'inherit'})" 2>$null
    $pnpmPath = "pnpm"
}

Write-Log "Using pnpm at: $pnpmPath"

# Install plugins with pnpm in the web profile directory
$env:npm_config_registry = "https://registry.npmjs.org/"

Write-Host "   Installing npm packages..."
Write-Log "Running pnpm install in $webDir"

try {
    $process = Start-Process -FilePath $pnpmPath -ArgumentList "install","--no-frozen-lockfile" -WorkingDirectory $webDir -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$LogDir\install-pnpm-stdout.log" -RedirectStandardError "$LogDir\install-pnpm-stderr.log"

    if ($process.ExitCode -ne 0) {
        $stderr = Get-Content "$LogDir\install-pnpm-stderr.log" -ErrorAction SilentlyContinue
        Write-Warn "pnpm install had issues (exit code $($process.ExitCode))"
        Write-Log "pnpm stderr: $stderr"
    } else {
        Write-Ok "npm packages installed"
    }
} catch {
    Write-Warn "pnpm install error: $_"
    Write-Log "pnpm install error: $_"
}

# Now install GitHub-only plugins individually
$githubPlugins = @(
    @{ name = "gal-view";                     spec = "Ayase34/gal-view" },
    @{ name = "dsh-reasoning-effort";         spec = "HanaAyane/dsh-reasoning-effort" },
    @{ name = "dsh-ui-status-label";          spec = "alingalingling/ui-status-label" }
)

foreach ($plugin in $githubPlugins) {
    Write-Host "   Installing $($plugin.name) from GitHub..."
    Write-Log "Installing GitHub plugin: $($plugin.spec)"

    try {
        $p = Start-Process -FilePath $pnpmPath -ArgumentList "add","github:$($plugin.spec)" -WorkingDirectory $webDir -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$LogDir\install-$($plugin.name)-stdout.log" -RedirectStandardError "$LogDir\install-$($plugin.name)-stderr.log"

        if ($p.ExitCode -eq 0) {
            Write-Ok "$($plugin.name) installed"
        } else {
            $err = Get-Content "$LogDir\install-$($plugin.name)-stderr.log" -ErrorAction SilentlyContinue
            Write-Warn "$($plugin.name) install may have issues: $err"
            Write-Log "$($plugin.name) install stderr: $err"
        }
    } catch {
        Write-Warn "$($plugin.name) install failed: $_"
        Write-Log "$($plugin.name) install failed: $_"
    }
}

Write-Log "Plugin installation complete"

# ============================================
# STEP 7: Verify installation
# ============================================
Write-Step "Step 7/7: Verifying installation..."

$checks = @(
    @{ name = "Node.js";         ok = (Test-Path $nodeCmd) },
    @{ name = "settings.yaml";   ok = (Test-Path "$DSHHome\settings.yaml") },
    @{ name = "cordis.patch.yml"; ok = (Test-Path "$DSHHome\cordis.patch.yml") },
    @{ name = "web/package.json"; ok = (Test-Path "$DSHHome\profiles\web\package.json") },
    @{ name = "web/.npmrc";      ok = (Test-Path "$DSHHome\profiles\web\.npmrc") },
    @{ name = "web/node_modules"; ok = (Test-Path "$DSHHome\profiles\web\node_modules") }
)

$allOk = $true
foreach ($c in $checks) {
    if ($c.ok) {
        Write-Ok "$($c.name)"
    } else {
        Write-Fail "$($c.name) - MISSING"
        $allOk = $false
    }
}

Write-Log "Verification: allOk=$allOk"

# Check if API key is configured
$settingsContent = Get-Content "$DSHHome\settings.yaml" -Raw -ErrorAction SilentlyContinue
if ($settingsContent -match 'apiKeyEnv:\s*(\w+)') {
    $envName = $Matches[1]
    $apiKey = [Environment]::GetEnvironmentVariable($envName, "User")
    if (-not $apiKey) {
        $apiKey = [Environment]::GetEnvironmentVariable($envName, "Machine")
    }
    if (-not $apiKey) {
        Write-Host ""
        Write-Host "   =============================================" -ForegroundColor Yellow
        Write-Host "   [ACTION REQUIRED] API Key not configured!" -ForegroundColor Yellow
        Write-Host "" -ForegroundColor Yellow
        Write-Host "   Please set your API key:" -ForegroundColor Yellow
        Write-Host "   1. Open: $DSHHome\settings.yaml" -ForegroundColor White
        Write-Host "   2. Find the 'apiKeyEnv' or 'apiKey' field" -ForegroundColor White
        Write-Host "   3. Either:" -ForegroundColor White
        Write-Host "      a) Set the environment variable $envName" -ForegroundColor White
        Write-Host "      b) Or uncomment 'apiKey' and paste your key" -ForegroundColor White
        Write-Host "" -ForegroundColor Yellow
        Write-Host "   Get API keys:" -ForegroundColor Yellow
        Write-Host "     DeepSeek: https://platform.deepseek.com/api_keys" -ForegroundColor White
        Write-Host "     Xiaomi:   https://api.xiaomi.com" -ForegroundColor White
        Write-Host "   =============================================" -ForegroundColor Yellow
        Write-Log "WARNING: API key not configured for $envName"
    } else {
        Write-Ok "API key configured ($envName)"
        Write-Log "API key found for $envName"
    }
}

Write-Log "=== Installation complete ==="
