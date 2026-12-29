#Requires -Version 5.1
# Portable Windows x64 toolchain. All generated files stay under build/.
[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [ValidateSet('Editor', 'Test', 'Build', 'Verify')]
    [string]$Task = 'Editor'
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Version = '4.5.1'
$Release = "https://github.com/godotengine/godot-builds/releases/download/$Version-stable"
$Tools = Join-Path $Root "build\tools\godot-$Version"
$EditorName = "Godot_v$Version-stable_win64.exe"
$Editor = Join-Path $Tools $EditorName
$Templates = Join-Path $Tools "editor_data\export_templates\$Version.stable"
$Logs = Join-Path $Root 'build\logs\windows'

function Install-GodotFiles {
    param([string]$Archive, [string]$Sha256, [string]$Directory, [string[]]$Files)
    $missing = $Files | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Directory $_) -PathType Leaf) }
    if (-not $missing) { return }

    # Check the upstream release digest before unpacking any executable.
    Write-Host "Downloading $Archive from godotengine/godot-builds"
    $tmp = Join-Path $Tools "$Archive.part"
    & curl.exe --fail --location --show-error --silent --retry 3 --output $tmp "$Release/$Archive"
    if ($LASTEXITCODE -ne 0) { throw "Failed to download $Archive (curl $LASTEXITCODE)" }
    if ((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne $Sha256) {
        throw "SHA256 mismatch for $Archive. No files were extracted."
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($tmp)
    try {
        New-Item -ItemType Directory -Path $Directory -Force | Out-Null
        foreach ($file in $Files) {
            $entries = @($zip.Entries | Where-Object { $_.Name -eq $file })
            if ($entries.Count -ne 1) { throw "Expected one $file in $Archive" }
            $target = Join-Path $Directory $file
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entries[0], "$target.part", $true)
            Move-Item -LiteralPath "$target.part" -Destination $target -Force
        }
    } finally {
        $zip.Dispose()
        Remove-Item -LiteralPath $tmp
    }
}

function Invoke-FourfoldTactics {
    param([string]$Tag, [string[]]$Options, [string]$Expected = '', [string]$Executable = $Editor)
    Write-Host "Running $Tag"
    $log = Join-Path $Logs "$Tag.log"
    $stdout = Join-Path $Logs "$Tag.out"
    $stderr = Join-Path $Logs "$Tag.err"
    if (Test-Path -LiteralPath $log) { Remove-Item -LiteralPath $log }

    # Use relative arguments so paths with spaces and non-ASCII text work
    # in Windows PowerShell 5.1 as well as PowerShell 7. Wait for GUI EXEs.
    $arguments = @('--headless', '--log-file', "build/logs/windows/$Tag.log") + $Options
    $process = Start-Process -FilePath $Executable -WorkingDirectory $Root -ArgumentList $arguments -Wait -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $lines = @(foreach ($file in @($stdout,$stderr,$log)) {
        if (Test-Path -LiteralPath $file) { Get-Content -LiteralPath $file -Encoding UTF8 }
    })
    $errorsFound = $lines -match 'SCRIPT ERROR|^ERROR:|^FAIL|ERRORS [1-9]'
    if ($process.ExitCode -ne 0 -or $errorsFound -or ($Expected -and -not ($lines -match $Expected))) {
        $lines | Select-Object -Last 20 | Write-Host
        $errorsFound | Select-Object -First 10 | Write-Host
        throw "Godot $Tag failed (exit $($process.ExitCode)). See $Logs"
    }
    if ($Expected) { $lines -match $Expected | Select-Object -First 1 | Write-Host }
}

New-Item -ItemType Directory -Path $Tools,$Logs -Force | Out-Null
foreach ($marker in @((Join-Path $Root 'build\.gdignore'), (Join-Path $Tools '_sc_'))) {
    if (-not (Test-Path -LiteralPath $marker)) { New-Item -ItemType File -Path $marker | Out-Null }
}
Install-GodotFiles "$EditorName.zip" 'defccc78669e644861b4247626b01ae362cd9f23975edf19c8bfd2eb1f6a1783' $Tools @($EditorName, "Godot_v$Version-stable_win64_console.exe")
if ($Task -eq 'Editor') {
    Start-Process -FilePath $Editor -WorkingDirectory $Root -ArgumentList '--editor', '--path', '.'
    return
}

$previousTest = $env:FOURFOLD_TACTICS_TEST
try {
    $env:FOURFOLD_TACTICS_TEST = '1'
    Invoke-FourfoldTactics 'import' @('--path', '.', '--import')
    if ($Task -in @('Test','Verify')) {
        $suites = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'headless-suites.txt') | Where-Object { $_ })
        if ($suites.Count -eq 0) { throw 'Empty test suite list' }
        foreach ($suite in $suites) {
            Invoke-FourfoldTactics $suite @('--path', '.', '-s', "tests/$suite.gd", '--quit-after', '5000') '^(PASS |[A-Z_]+_OK |HORNED_HEROES headless |(TOUCH|CHECKS|UPGRADE|STAGING) [0-9]+ ERRORS 0)'
        }
    }
    if ($Task -in @('Build','Verify')) {
        $files = @('version.txt', 'windows_release_x86_64.exe', 'windows_release_x86_64_console.exe',
                   'windows_debug_x86_64.exe', 'windows_debug_x86_64_console.exe')
        Install-GodotFiles "Godot_v$Version-stable_export_templates.tpz" '1998af37f1387684e2c211cdb483daf492fc64dc6b12096bddcdca25b6910c86' $Templates $files
        # Godot reads assets lazily using offsets from the PCK opened at startup.
        # Replacing it under a running game breaks later model and audio loads.
        $relative = 'build/Windows'
        $target = Join-Path $Root 'build\Windows\FourfoldTactics.exe'
        $otherBuild = Get-ChildItem -Path 'build/Windows/*.exe' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -ne $target }
        if ($otherBuild -or (Get-Process -Name FourfoldTactics -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $target })) {
            $relative = 'build/Windows-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
            Write-Host "Existing game in output directory. Exporting separately to $relative"
        }
        $Dist = Join-Path $Root $relative
        New-Item -ItemType Directory -Path $Dist -Force | Out-Null
        Invoke-FourfoldTactics 'export' @('--path', '.', '--export-release', 'Windows', "$relative/FourfoldTactics.exe")
        foreach ($name in @('FourfoldTactics.exe','FourfoldTactics.pck')) {
            if ((Get-Item -LiteralPath (Join-Path $Dist $name)).Length -le 0) { throw "Empty $name" }
        }
        foreach ($license in @('assets\GODOT.txt','assets\OFL.txt','assets\FourfoldSerif.txt','assets\FourfoldRoman.txt','docs\Godot-COPYRIGHT.txt')) {
            Copy-Item -LiteralPath (Join-Path $Root $license) -Destination $Dist -Force
        }
        if ($Task -eq 'Verify') {
            Invoke-FourfoldTactics 'run-export' @('--fixed-fps','40','--quit-after','7200','--','--autoplay') '^SMOKE_OK' (Join-Path $Dist 'FourfoldTactics.exe')
        }
        Write-Host "Windows x64 output: $Dist"
    }
} finally {
    $env:FOURFOLD_TACTICS_TEST = $previousTest
}
