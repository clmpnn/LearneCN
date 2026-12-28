# LearneCN: https://github.com/clmpnn/LearneCN
# Copyright (C) 2026 clmpnn
#
# This program is free software: you can redistribute it and/or modify it under
# the terms of the GNU General Public License as published by the Free Software
# Foundation, either version 3 of the License, or (at your option) any later
# version.
#
# This program is distributed in the hope that it will be useful, but WITHOUT ANY
# WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
# PARTICULAR PURPOSE. See the GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License along with
# this program. If not, see <https://www.gnu.org/licenses/>.
#
# SPDX-License-Identifier: GPL-3.0-or-later
<#
  LearneCN: a small web server that needs nothing but Windows.

  Run it from the repo root (the folder containing html\, css\, js\ and data\):

      cd C:\path\to\LearneCN
      powershell -ExecutionPolicy Bypass -File .\serve.ps1

  Then open http://localhost:8000. Ctrl+C stops it.

  Keep this file plain ASCII. Windows PowerShell 5.1 reads any other character as
  something else, and one long dash inside a text was enough to break the script.
#>

param([int]$Port = 8000)

$root = [System.IO.Path]::GetFullPath((Get-Location).Path)
$inside = $root.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar

# The pages load ../css, ../js and ../data, so the server root has to be the
# repo root. Serving from html\ makes every asset 404.
if (-not (Test-Path (Join-Path $root 'html/index.html'))) {
    Write-Host ""
    Write-Host "  Wrong folder." -ForegroundColor Red
    Write-Host "  Run this from the repo root, the one containing html\, css\, js\ and data\."
    Write-Host "  You are in: $root"
    Write-Host ""
    exit 1
}

$mime = @{
    '.html' = 'text/html; charset=utf-8'
    '.css'  = 'text/css; charset=utf-8'
    '.js'   = 'text/javascript; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'
    '.md'   = 'text/plain; charset=utf-8'
    '.svg'  = 'image/svg+xml'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.jpeg' = 'image/jpeg'
    '.gif'  = 'image/gif'
    '.ico'  = 'image/x-icon'
    '.mp3'  = 'audio/mpeg'
    '.woff2' = 'font/woff2'
}

function Send-File($context) {
    $response = $context.Response
    $asked = [Uri]::UnescapeDataString($context.Request.Url.AbsolutePath).TrimStart('/')
    if ($asked -eq '') { $asked = 'index.html' }

    # GetFullPath resolves every "..", so a request for a file outside this folder
    # does not start with the folder's own path, and gets a 404.
    $path = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($root, $asked))
    if (Test-Path -LiteralPath $path -PathType Container) { $path = Join-Path $path 'index.html' }
    $found = $path.StartsWith($inside, [StringComparison]::Ordinal) -and
        (Test-Path -LiteralPath $path -PathType Leaf)

    if ($found) {
        $bytes = [System.IO.File]::ReadAllBytes($path)
        $type = $mime[[System.IO.Path]::GetExtension($path).ToLower()]
        $response.ContentType = if ($type) { $type } else { 'application/octet-stream' }
        $response.ContentLength64 = $bytes.Length
        if ($context.Request.HttpMethod -ne 'HEAD') {
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
        }
        Write-Host ("  200  /" + $asked)
    } else {
        $response.StatusCode = 404
        Write-Host ("  404  /" + $asked) -ForegroundColor DarkGray
    }
    $response.Close()
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")

try {
    $listener.Start()
} catch {
    Write-Host ""
    Write-Host "  Could not open port $Port. Something else is probably using it." -ForegroundColor Red
    Write-Host "  Try another one:  .\serve.ps1 -Port 8080"
    Write-Host ""
    exit 1
}

Write-Host ""
Write-Host "  LearneCN is serving $root" -ForegroundColor Green
Write-Host "  http://localhost:$Port"
Write-Host "  Ctrl+C to stop."
Write-Host ""

try {
    while ($listener.IsListening) {
        # Wait in short steps. Ctrl+C has no effect during one long wait.
        $next = $listener.GetContextAsync()
        while (-not $next.Wait(200)) { }

        # A browser cancels a download when you reload the page or close the tab.
        # That is one failed answer, and no reason to stop the server.
        try {
            Send-File $next.Result
        } catch {
            Write-Host ("  ---  " + $next.Result.Request.Url.AbsolutePath + "  not sent") -ForegroundColor DarkGray
            $next.Result.Response.Abort()
        }
    }
} finally {
    $listener.Stop()
    $listener.Close()
    Write-Host ""
    Write-Host "  Stopped."
}
