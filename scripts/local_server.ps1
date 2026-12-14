param(
    [Parameter(Mandatory = $true)]
    [string]$RootDir,
    [int]$StartPort = 8765,
    [string]$DefaultFile = "index.html",
    [string]$Title = "Offline Map Tool"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $RootDir)) {
    Write-Host "[ERROR] Directory not found: $RootDir" -ForegroundColor Red
    Write-Host "Please run 1_一键安装与部署.bat first to clone the repositories." -ForegroundColor Yellow
    pause
    exit 1
}

$RootFull = (Resolve-Path -LiteralPath $RootDir).Path.TrimEnd('\')

$mimeTypes = @{
    ".html" = "text/html; charset=utf-8"
    ".htm"  = "text/html; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".mjs"  = "application/javascript; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".json" = "application/json; charset=utf-8"
    ".svg"  = "image/svg+xml"
    ".png"  = "image/png"
    ".jpg"  = "image/jpeg"
    ".jpeg" = "image/jpeg"
    ".gif"  = "image/gif"
    ".webp" = "image/webp"
    ".ico"  = "image/x-icon"
    ".woff" = "font/woff"
    ".woff2"= "font/woff2"
    ".ttf"  = "font/ttf"
    ".otf"  = "font/otf"
    ".wasm" = "application/wasm"
    ".csv"  = "text/csv; charset=utf-8"
    ".txt"  = "text/plain; charset=utf-8"
    ".xml"  = "application/xml; charset=utf-8"
    ".map"  = "application/json; charset=utf-8"
}

$listener = $null
$port = $StartPort
for ($i = 0; $i -lt 50; $i++) {
    $tryPort = $StartPort + $i
    $testListener = New-Object System.Net.HttpListener
    $testListener.Prefixes.Add("http://127.0.0.1:$tryPort/")
    try {
        $testListener.Start()
        $listener = $testListener
        $port = $tryPort
        break
    } catch {
        $testListener.Close()
    }
}

if ($null -eq $listener) {
    Write-Host "[ERROR] Failed to bind any local port starting from $StartPort." -ForegroundColor Red
    pause
    exit 1
}

$url = "http://127.0.0.1:$port/$DefaultFile"
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  $Title" -ForegroundColor Green
Write-Host "  Local URL : $url" -ForegroundColor Yellow
Write-Host "  Root Path : $RootFull"
Write-Host "  Keep this window open while using the tool."
Write-Host "  Press Ctrl+C or close this window to stop the server."
Write-Host "============================================================" -ForegroundColor Cyan

Start-Process $url

try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response

        $rawPath = $request.Url.AbsolutePath
        $relPath = [System.Uri]::UnescapeDataString($rawPath).TrimStart('/')
        if ([string]::IsNullOrWhiteSpace($relPath)) {
            $relPath = $DefaultFile
        }

        $candidate = Join-Path $RootFull ($relPath -replace '/', '\')
        $fullPath = [System.IO.Path]::GetFullPath($candidate)

        if (-not $fullPath.StartsWith($RootFull, [System.StringComparison]::OrdinalIgnoreCase)) {
            $response.StatusCode = 403
            $response.Close()
            continue
        }

        if (Test-Path -LiteralPath $fullPath -PathType Container) {
            $fullPath = Join-Path $fullPath "index.html"
        }

        if (Test-Path -LiteralPath $fullPath -PathType Leaf) {
            try {
                $ext = [System.IO.Path]::GetExtension($fullPath).ToLowerInvariant()
                if ($mimeTypes.ContainsKey($ext)) {
                    $response.ContentType = $mimeTypes[$ext]
                } else {
                    $response.ContentType = "application/octet-stream"
                }
                $response.Headers.Add("Cache-Control", "no-cache")
                $bytes = [System.IO.File]::ReadAllBytes($fullPath)
                $response.ContentLength64 = $bytes.Length
                $response.StatusCode = 200
                $response.OutputStream.Write($bytes, 0, $bytes.Length)
            } catch {
                $response.StatusCode = 500
            }
        } else {
            $response.StatusCode = 404
            $msg = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found: $relPath")
            $response.ContentType = "text/plain; charset=utf-8"
            $response.ContentLength64 = $msg.Length
            $response.OutputStream.Write($msg, 0, $msg.Length)
        }
        $response.Close()
    }
} finally {
    if ($listener.IsListening) {
        $listener.Stop()
    }
    $listener.Close()
}
