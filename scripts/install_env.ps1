param(
    [string]$BaseDir = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Offline Fantasy Mapmaking Environment Installer" -ForegroundColor Green
Write-Host "  Target Directory: $BaseDir" -ForegroundColor Yellow
Write-Host "============================================================" -ForegroundColor Cyan

# 1. Check disk space
Write-Host "`n[1/4] Checking disk free space..." -ForegroundColor Cyan
$sysDrive = $env:SystemDrive.TrimEnd(':')
$sysVol = Get-Volume -DriveLetter $sysDrive -ErrorAction SilentlyContinue
$freeGB = if ($sysVol) { [math]::Round($sysVol.SizeRemaining / 1GB, 2) } else { 0 }
Write-Host "System drive ($sysDrive`:) free space: $freeGB GB"

# 2. Install Inkscape, GIMP, and QGIS LTR via winget (prefer D:\Apps)
Write-Host "`n[2/5] Installing Inkscape, GIMP, and QGIS LTR via winget (target: D:\Apps)..." -ForegroundColor Cyan
$appsRoot = "D:\Apps"
New-Item -ItemType Directory -Force -Path $appsRoot | Out-Null
$wingetCmd = Get-Command winget -ErrorAction SilentlyContinue
if ($null -eq $wingetCmd) {
    Write-Host "[WARN] winget not found in PATH. Please install App Installer from Microsoft Store." -ForegroundColor Yellow
} else {
    $packages = @(
        @{ Id = "Inkscape.Inkscape"; Dir = "D:\Apps\Inkscape" },
        @{ Id = "GIMP.GIMP";         Dir = "D:\Apps\GIMP" },
        @{ Id = "OSGeo.QGIS_LTR";    Dir = "D:\Apps\QGIS_LTR" }
    )
    foreach ($pkg in $packages) {
        $id = $pkg.Id
        $dir = $pkg.Dir
        Write-Host "Installing $id -> $dir ..." -ForegroundColor White
        winget install --id $id -e --location $dir --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[WARN] winget --location returned $LASTEXITCODE for $id, retrying default install..." -ForegroundColor Yellow
            winget install --id $id -e --accept-package-agreements --accept-source-agreements
        }
    }
}

# 3. Git clone Azgaar/Fantasy-Map-Generator and ProbableTrain/MapGenerator
Write-Host "`n[3/5] Cloning map generator repositories into $BaseDir..." -ForegroundColor Cyan
$gitCmd = Get-Command git -ErrorAction SilentlyContinue
if ($null -eq $gitCmd) {
    Write-Host "[ERROR] git not found. Please install Git for Windows first." -ForegroundColor Red
} else {
    $azgaarDir = Join-Path $BaseDir "Fantasy-Map-Generator"
    if (Test-Path -LiteralPath $azgaarDir) {
        Write-Host "Updating existing Fantasy-Map-Generator..." -ForegroundColor Yellow
        git -C $azgaarDir pull
    } else {
        Write-Host "Cloning Azgaar/Fantasy-Map-Generator..." -ForegroundColor White
        git clone --depth 1 https://github.com/Azgaar/Fantasy-Map-Generator.git $azgaarDir
    }

    $cityDir = Join-Path $BaseDir "MapGenerator"
    if (Test-Path -LiteralPath $cityDir) {
        Write-Host "Updating existing MapGenerator..." -ForegroundColor Yellow
        git -C $cityDir pull
    } else {
        Write-Host "Cloning ProbableTrain/MapGenerator..." -ForegroundColor White
        git clone https://github.com/ProbableTrain/MapGenerator.git $cityDir
    }

    # Ensure ProbableTrain/MapGenerator has a runnable dist/index.html
    $cityDistIndex = Join-Path $cityDir "dist\index.html"
    $cityRootIndex = Join-Path $cityDir "index.html"
    if (-not (Test-Path -LiteralPath $cityDistIndex) -and -not (Test-Path -LiteralPath $cityRootIndex)) {
        Write-Host "Checking for prebuilt gh-pages branch in ProbableTrain/MapGenerator..." -ForegroundColor Yellow
        $distDir = Join-Path $cityDir "dist"
        git clone --depth 1 --branch gh-pages https://github.com/ProbableTrain/MapGenerator.git $distDir 2>$null
        if (-not (Test-Path -LiteralPath $cityDistIndex)) {
            Write-Host "No gh-pages build found. Checking Node/npm to build dist/ locally..." -ForegroundColor Yellow
            $npmCmd = Get-Command npm -ErrorAction SilentlyContinue
            if ($null -ne $npmCmd) {
                Push-Location $cityDir
                npm install
                npx gulp
                Pop-Location
            } else {
                Write-Host "[WARN] Node.js/npm is not installed, so ProbableTrain/MapGenerator dist/ could not be compiled automatically." -ForegroundColor Yellow
                Write-Host "       Install Node.js (winget install OpenJS.NodeJS.LTS) then run: cd MapGenerator && npm install && npx gulp" -ForegroundColor Yellow
            }
        }
    }
}

# 4. Download milsymbol.js and embed it into the single-file HTML generator
Write-Host "`n[4/5] Downloading milsymbol.js and embedding into offline HTML generator..." -ForegroundColor Cyan
$htmlFile = Join-Path $BaseDir "离线兵牌生成器.html"
$vendorDir = Join-Path $BaseDir "scripts\vendor"
New-Item -ItemType Directory -Force -Path $vendorDir | Out-Null
$milsymbolPath = Join-Path $vendorDir "milsymbol.js"

$urls = @(
    "https://cdn.jsdelivr.net/npm/milsymbol@2.2.0/dist/milsymbol.js",
    "https://unpkg.com/milsymbol@2.2.0/dist/milsymbol.js",
    "https://cdn.jsdelivr.net/npm/milsymbol@3/dist/milsymbol.js"
)

$downloaded = $false
foreach ($u in $urls) {
    try {
        Write-Host "Trying $u ..." -ForegroundColor White
        Invoke-WebRequest -Uri $u -OutFile $milsymbolPath -UseBasicParsing -TimeoutSec 30
        if ((Test-Path -LiteralPath $milsymbolPath) -and ((Get-Item -LiteralPath $milsymbolPath).Length -gt 50000)) {
            $downloaded = $true
            Write-Host "Downloaded milsymbol.js successfully." -ForegroundColor Green
            break
        }
    } catch {
        Write-Host "Failed from $u : $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

if ($downloaded -and (Test-Path -LiteralPath $htmlFile)) {
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $htmlContent = [System.IO.File]::ReadAllText($htmlFile, $utf8NoBom)
    $jsContent = [System.IO.File]::ReadAllText($milsymbolPath, $utf8NoBom)
    # Escape closing script tags if any exist inside JS string literals
    $safeJs = $jsContent -replace '</script>', '<\/script>'
    $startMarker = "/* __MILSYMBOL_INLINE_START__ */"
    $endMarker = "/* __MILSYMBOL_INLINE_END__ */"
    $startIdx = $htmlContent.IndexOf($startMarker)
    $endIdx = $htmlContent.IndexOf($endMarker)
    if ($startIdx -ge 0 -and $endIdx -gt $startIdx) {
        $before = $htmlContent.Substring(0, $startIdx + $startMarker.Length)
        $after = $htmlContent.Substring($endIdx)
        $newHtml = $before + "`n" + $safeJs + "`n" + $after
        [System.IO.File]::WriteAllText($htmlFile, $newHtml, $utf8NoBom)
        Write-Host "Embedded milsymbol.js into 离线兵牌生成器.html (100% offline single-file ready!)." -ForegroundColor Green
    } else {
        Write-Host "[WARN] Inline marker not found in 离线兵牌生成器.html; milsymbol.js saved to scripts\vendor\milsymbol.js." -ForegroundColor Yellow
    }
} elseif (-not $downloaded) {
    Write-Host "[WARN] Could not download milsymbol.js (check network). The HTML generator still works with its built-in fallback SVG engine." -ForegroundColor Yellow
}

# 5. Prepare heightmap folders and Python dependencies
Write-Host "`n[5/5] Preparing heightmap folders and Python dependencies..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path (Join-Path $BaseDir "heightmaps_input") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $BaseDir "heightmaps_output") | Out-Null

$reqFile = Join-Path $BaseDir "scripts\requirements.txt"
$pipCacheDir = Join-Path $BaseDir ".cache\pip"
New-Item -ItemType Directory -Force -Path $pipCacheDir | Out-Null
$env:PIP_CACHE_DIR = $pipCacheDir

$pyCmd = $null
$projectPython = Join-Path $BaseDir ".venv\Scripts\python.exe"
if (Test-Path -LiteralPath $projectPython) {
    $pyCmd = $projectPython
} elseif (Get-Command py -ErrorAction SilentlyContinue) {
    $pyCmd = "py"
} elseif (Get-Command python -ErrorAction SilentlyContinue) {
    $pyCmd = "python"
} elseif ($null -ne $wingetCmd) {
    Write-Host "Python not found. Installing Python 3.12 -> D:\Apps\Python312 via winget..." -ForegroundColor Yellow
    winget install --id Python.Python.3.12 -e --location "D:\Apps\Python312" --accept-package-agreements --accept-source-agreements
}

if ($null -ne $pyCmd -and (Test-Path -LiteralPath $reqFile)) {
    Write-Host "Installing Pillow, NumPy, OpenCV and pyproj (project cache)..." -ForegroundColor White
    if ($pyCmd -eq "py") {
        py -3 -m pip install --cache-dir $pipCacheDir -r $reqFile
    } else {
        & $pyCmd -m pip install --cache-dir $pipCacheDir -r $reqFile
    }
} else {
    Write-Host "[INFO] After Python is available in PATH, run: pip install --cache-dir `"$pipCacheDir`" -r scripts\requirements.txt" -ForegroundColor Yellow
}

Write-Host "`n============================================================" -ForegroundColor Cyan
Write-Host "  Deployment complete!" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Cyan
