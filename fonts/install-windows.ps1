param(
    [Parameter(Mandatory = $true)]
    [string]$FontDir
)

$ErrorActionPreference = 'Stop'
$destination = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$registry = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
$fonts = @(
    @{ File = 'JetBrainsMono-Regular.ttf'; Name = 'JetBrains Mono (TrueType)' },
    @{ File = 'JetBrainsMono-Bold.ttf'; Name = 'JetBrains Mono Bold (TrueType)' },
    @{ File = 'JetBrainsMono-Italic.ttf'; Name = 'JetBrains Mono Italic (TrueType)' },
    @{ File = 'JetBrainsMono-BoldItalic.ttf'; Name = 'JetBrains Mono Bold Italic (TrueType)' }
)

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class DotfilesFontInstaller {
    [DllImport("gdi32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern int AddFontResourceEx(string path, uint flags, IntPtr reserved);
    [DllImport("user32.dll", SetLastError = true)]
    public static extern IntPtr SendMessageTimeout(IntPtr hwnd, uint msg, IntPtr wParam,
        IntPtr lParam, uint flags, uint timeout, out IntPtr result);
}
'@

New-Item -ItemType Directory -Force -Path $destination | Out-Null
New-Item -Force -Path $registry | Out-Null
$changed = $false
foreach ($font in $fonts) {
    $source = Join-Path $FontDir $font.File
    $target = Join-Path $destination $font.File
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Font not found: $source"
    }

    $entry = (Get-ItemProperty -LiteralPath $registry).PSObject.Properties[$font.Name]
    if ($entry -and $entry.Value -ne $target) {
        Write-Warning "Skipping $($font.Name): a different font is already registered."
        continue
    }
    $exists = Test-Path -LiteralPath $target -PathType Leaf
    if ($exists -and (Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash) {
        Write-Warning "Skipping $($font.Name): $target already exists with different content."
        continue
    }
    if ($exists -and $entry) {
        Write-Host "Already installed: $($font.Name)"
        continue
    }
    if (-not $exists) {
        Copy-Item -LiteralPath $source -Destination $target
    }
    if ([DotfilesFontInstaller]::AddFontResourceEx($target, 0, [IntPtr]::Zero) -eq 0) {
        throw "Windows could not load font: $target"
    }
    New-ItemProperty -LiteralPath $registry -Name $font.Name -Value $target -PropertyType String -Force | Out-Null
    $changed = $true
    Write-Host "Installed: $($font.Name)"
}

if ($changed) {
    $result = [IntPtr]::Zero
    [DotfilesFontInstaller]::SendMessageTimeout([IntPtr]0xffff, 0x001d, [IntPtr]::Zero,
        [IntPtr]::Zero, 2, 1000, [ref]$result) | Out-Null
}
