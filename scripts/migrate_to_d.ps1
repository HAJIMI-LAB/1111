param(
    [string]$AppsRoot = "D:\Apps",
    [string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot),
    [switch]$InstallQgis,
    [switch]$CleanQgisCache
)

$ErrorActionPreference = "Stop"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  mapnovel 环境迁移至 D 盘工具" -ForegroundColor Green
Write-Host "  目标软件目录: $AppsRoot" -ForegroundColor Yellow
Write-Host "  项目工作目录: $ProjectRoot" -ForegroundColor Yellow
Write-Host "============================================================" -ForegroundColor Cyan

New-Item -ItemType Directory -Force -Path $AppsRoot | Out-Null

function Move-WithJunction {
    param(
        [string]$Name,
        [string]$SourcePath,
        [string]$TargetPath
    )
    if (-not (Test-Path -LiteralPath $SourcePath)) {
        Write-Host "[跳过] $Name 未在 C 盘找到: $SourcePath" -ForegroundColor DarkGray
        return
    }
    $item = Get-Item -LiteralPath $SourcePath -Force
    if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        Write-Host "[已迁移] $Name 已是指向 D 盘的目录联接: $SourcePath" -ForegroundColor Green
        return
    }
    if (Test-Path -LiteralPath $TargetPath) {
        Write-Host "[提示] 目标目录已存在，跳过覆盖: $TargetPath" -ForegroundColor Yellow
        return
    }

    Write-Host "[迁移] 正在将 $Name 从 C 盘移动到 $TargetPath ..." -ForegroundColor Cyan
    & robocopy "$SourcePath" "$TargetPath" /E /MOVE /R:2 /W:2 /NFL /NDL /NJH /NJS | Out-Null
    if ($LASTEXITCODE -ge 8) {
        throw "robocopy 迁移 $Name 失败 (ExitCode=$LASTEXITCODE)。请关闭正在运行的 $Name 后重试，或以管理员身份运行。"
    }

    if (Test-Path -LiteralPath $SourcePath) {
        Remove-Item -LiteralPath $SourcePath -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (-not (Test-Path -LiteralPath $SourcePath)) {
        cmd /c "mklink /J `"$SourcePath`" `"$TargetPath`"" | Out-Null
        Write-Host "[完成] $Name 实体文件已移至 D 盘，并保留兼容联接。" -ForegroundColor Green
    } else {
        Write-Host "[警告] $Name 已复制到 $TargetPath，但原目录仍有残留占用，请手动清理 $SourcePath。" -ForegroundColor Yellow
    }
}

# 1. 迁移 Inkscape 与 GIMP 3 到 D:\Apps
Move-WithJunction -Name "Inkscape" -SourcePath "C:\Program Files\Inkscape" -TargetPath (Join-Path $AppsRoot "Inkscape")
Move-WithJunction -Name "GIMP 3"   -SourcePath "$env:LOCALAPPDATA\Programs\GIMP 3" -TargetPath (Join-Path $AppsRoot "GIMP 3")

# 2. 迁移 Python 到 D:\Apps\Python 并重建 D:\mapnovel\.venv（如需要）
$dPythonDir = Join-Path $AppsRoot "Python"
$cPythonDir = "$env:LOCALAPPDATA\Programs\Python"
Move-WithJunction -Name "Python" -SourcePath $cPythonDir -TargetPath $dPythonDir

$dPyExe = Get-ChildItem -Path $dPythonDir -Filter "python.exe" -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
$venvDir = Join-Path $ProjectRoot ".venv"
$venvCfg = Join-Path $venvDir "pyvenv.cfg"
if ($dPyExe -and (Test-Path -LiteralPath $venvCfg)) {
    $cfgText = Get-Content -LiteralPath $venvCfg -Raw
    if ($cfgText -match 'C:\\Users\\') {
        Write-Host "[更新] 正在将 .venv 底层解释器指向 D 盘 Python: $dPyExe" -ForegroundColor Cyan
        $reqFile = Join-Path $ProjectRoot "scripts\requirements.txt"
        $pipCache = Join-Path $ProjectRoot ".cache\pip"
        Remove-Item -LiteralPath $venvDir -Recurse -Force
        & $dPyExe -m venv $venvDir
        & (Join-Path $venvDir "Scripts\python.exe") -m pip install --cache-dir $pipCache -r $reqFile
        & (Join-Path $venvDir "Scripts\python.exe") -m pip check
        Write-Host "[完成] .venv 已彻底绑定到 D 盘 Python。" -ForegroundColor Green
    } else {
        Write-Host "[OK] .venv 已指向非 C 盘路径。" -ForegroundColor Green
    }
}

# 3. 安装本地缓存的 QGIS 到 D:\Apps\QGIS_LTR
$qgisMsi = Join-Path $ProjectRoot ".cache\qgis.msi"
$qgisTarget = Join-Path $AppsRoot "QGIS_LTR"
$qgisExe = Get-ChildItem -Path $qgisTarget -Filter "*qgis*.exe" -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
if ($qgisExe) {
    Write-Host "[OK] QGIS 已在 D 盘就绪: $($qgisExe.FullName)" -ForegroundColor Green
} elseif ($InstallQgis -and (Test-Path -LiteralPath $qgisMsi)) {
    Write-Host "[安装] 正在使用本地缓存安装 QGIS 到 $qgisTarget ..." -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path $qgisTarget | Out-Null
    $logFile = Join-Path $ProjectRoot ".cache\qgis-d-install.log"
    $proc = Start-Process -FilePath "msiexec.exe" -ArgumentList "/i `"$qgisMsi`" TARGETDIR=`"$qgisTarget`" INSTALLDIR=`"$qgisTarget`" /passive /norestart /L*v `"$logFile`"" -Wait -PassThru
    Write-Host "msiexec 退出码: $($proc.ExitCode)"
    if ($proc.ExitCode -eq 0 -and $CleanQgisCache) {
        Write-Host "[清理] 正在删除 .cache\qgis.* 临时安装包缓存..." -ForegroundColor Cyan
        Remove-Item -Path (Join-Path $ProjectRoot ".cache\qgis.*") -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Host "[提示] QGIS 尚未安装。可带 -InstallQgis 参数运行本脚本，或双击 $qgisMsi 手动选装到 $qgisTarget。" -ForegroundColor Yellow
}

Write-Host "`n迁移检查完成！" -ForegroundColor Green
