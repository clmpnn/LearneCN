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
  Tests for serve.ps1. They start the server on a small made-up site in the
  temporary folder, and talk to it the way a browser does.

      powershell -ExecutionPolicy Bypass -File tools\test-serve.ps1
#>

param([int]$Port = 8123)

$ErrorActionPreference = 'Stop'
$server = Join-Path (Split-Path $PSScriptRoot) 'serve.ps1'
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ('learnecn-' + [Guid]::NewGuid())
$site = Join-Path $temp 'site'
$script:failed = 0

function Request([string]$target, [string]$method = 'GET', [switch]$Cancel) {
    $client = New-Object System.Net.Sockets.TcpClient('localhost', $Port)
    try {
        $stream = $client.GetStream()
        $stream.ReadTimeout = 5000
        $text = "$method $target HTTP/1.1`r`nHost: localhost:$Port`r`nConnection: close`r`n`r`n"
        $bytes = [System.Text.Encoding]::ASCII.GetBytes($text)
        $stream.Write($bytes, 0, $bytes.Length)
        if ($Cancel) {
            $null = $stream.Read((New-Object byte[] 100), 0, 100)
            $client.LingerState = New-Object System.Net.Sockets.LingerOption($true, 0)
            return
        }
        return (New-Object System.IO.StreamReader($stream)).ReadToEnd()
    } finally {
        $client.Close()
    }
}

function Check([string]$name, [bool]$passed) {
    if ($passed) {
        Write-Host "  pass  $name"
    } else {
        Write-Host "  FAIL  $name" -ForegroundColor Red
        $script:failed++
    }
}

$null = New-Item -ItemType Directory -Path (Join-Path $site 'html')
Set-Content (Join-Path $temp 'secret.txt') 'not for visitors'
Set-Content (Join-Path $site 'index.html') 'the first page'
Set-Content (Join-Path $site 'html/index.html') 'the home page'
Set-Content (Join-Path $site 'data.json') '[]'
[System.IO.File]::WriteAllBytes((Join-Path $site 'big.bin'), (New-Object byte[] 30000000))

$shell = (Get-Process -Id $PID).Path
$arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$server`" -Port $Port"
$process = Start-Process $shell $arguments -WorkingDirectory $site -PassThru `
    -RedirectStandardOutput (Join-Path $temp 'log.txt')
try {
    for ($i = 0; $i -lt 50; $i++) {
        try { $null = Request '/'; break } catch { Start-Sleep -Milliseconds 200 }
    }

    Check 'the address without a file opens the first page' ((Request '/') -match 'the first page')
    Check 'a folder opens its own page' ((Request '/html/') -match 'the home page')
    Check 'a data file is sent as JSON' ((Request '/data.json') -match 'Content-Type: application/json')
    Check 'a missing file gives a 404' ((Request '/nothing.html') -match '^HTTP/1.1 404')
    Check 'HEAD sends no content' ((Request '/data.json' 'HEAD') -notmatch '\[\]')
    foreach ($way in '/../secret.txt', '/..%2Fsecret.txt', '/..%5Csecret.txt', '/html/..%2F..%2Fsecret.txt') {
        Check "$way stays private" ((Request $way) -notmatch 'not for visitors')
    }
    1..3 | ForEach-Object { Request '/big.bin' -Cancel }
    Start-Sleep -Milliseconds 500
    $alive = try { (Request '/') -match 'the first page' } catch { $false }
    Check 'three cancelled downloads do not stop the server' $alive
} finally {
    if (-not $process.HasExited) { $process.Kill(); $process.WaitForExit() }
    Remove-Item $temp -Recurse -Force
}

if ($script:failed) {
    Write-Host "`n$($script:failed) check(s) failed" -ForegroundColor Red
    exit 1
}
Write-Host "`nEvery check passed."
