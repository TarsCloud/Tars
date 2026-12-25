# Run in a new Windows PowerShell process, as done by verify.cmd.
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Native Windows required' }
$arch = $env:PROCESSOR_ARCHITEW6432
if (!$arch) { $arch = $env:PROCESSOR_ARCHITECTURE }
$target = "windows-$($arch.ToLowerInvariant())"
$spec = Get-Content -LiteralPath "$PSScriptRoot/cpp/tarsc.lock" -Raw | ConvertFrom-Json
$expected = $spec.platforms.$target
if (!$expected) { throw "Unsupported Windows architecture: $target" }
Write-Output "OS=$([Environment]::OSVersion.VersionString) platform=$target PowerShell=$($PSVersionTable.PSVersion)"
Write-Output "tarsc=$($spec.version) commit=$($spec.commit)"
$work = Join-Path ([IO.Path]::GetTempPath()) ("Tars offline " + [Guid]::NewGuid())
New-Item -ItemType Directory -Path $work | Out-Null
function Invoke-Checked([string]$tool, [string[]]$arguments) {
    & $tool @arguments
    if ($LASTEXITCODE -ne 0) { throw "$tool $arguments failed ($LASTEXITCODE)" }
}
function Assert-Hash([string]$file, [string]$digest) {
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $digest) {
        throw "SHA256 mismatch: $file"
    }
}
try {
    $env:TARSC_EXECUTABLE = $null
    $env:TARSC_BIN = $null
    $env:TARSC_MIRROR = $null
    $env:TARSC_OFFLINE = '1'
    $env:TARSC_CACHE_DIR = Join-Path $work 'cache'
    $env:PATH = "$PSHOME;$env:SystemRoot\System32;$env:SystemRoot"
    $assets = Join-Path $PSScriptRoot 'assets'
    $installer = Join-Path $PSScriptRoot 'cpp/scripts/install-tarsc.ps1'
    foreach ($platform in 'windows-amd64','windows-arm64') {
        $entry = $spec.platforms.$platform
        Assert-Hash (Join-Path $assets $entry.file) $entry.sha256
    }
    $compiler = & $installer -Assets $assets
    if (!$compiler -or $compiler -ne (& $installer -Resolve)) { throw 'Offline resolve failed' }
    Assert-Hash $compiler $expected.binary_sha256
    $version = (Invoke-Checked $compiler @('--version')) -join ' '
    if (!$version.Contains($spec.commit) -or !$version.Contains($spec.version)) { throw 'Wrong compiler version' }
    Write-Output 'PASS offline install, resolve and version'
    $prefix = Join-Path $work 'SDK with spaces'
    $opts = @('--prefix', $prefix, '--lock', "$PSScriptRoot/cpp/tarsc.lock")
    Invoke-Checked $compiler (@('install', '--alias', 'tars2case', '--alias', 'tars2cpp') + $opts)
    $alias = Join-Path $prefix 'bin/tars2case.exe'
    Assert-Hash $alias $expected.binary_sha256
    $inputFile = Join-Path $PSScriptRoot 'protoc/test/compat/p6/Cases.tars'
    $checks = Get-Content -LiteralPath "$PSScriptRoot/expected.json" -Raw | ConvertFrom-Json
    foreach ($form in 'alias','case','compat') {
        $exe = $compiler
        $flags = @()
        if ($form -eq 'alias') { $exe = $alias }
        elseif ($form -eq 'case') { $flags = @('case') }
        else { $flags = @('--compat=tars2case') }
        $out = Join-Path $work $form
        foreach ($mode in 'bench','json','web') {
            $options = @("--dir=$out/$mode", $inputFile)
            if ($mode -ne 'bench') { $options = @("--$mode") + $options }
            Invoke-Checked $exe ($flags + $options)
        }
        if (@(Get-ChildItem -LiteralPath $out -File -Recurse).Count -ne 7) { throw "Wrong file count: $form" }
        foreach ($item in $checks.PSObject.Properties) {
            Assert-Hash (Join-Path $out $item.Name) $item.Value
        }
        Write-Output "PASS $form benchmark, JSON and Web (7 files)"
    }
    Invoke-Checked "$prefix/bin/tars2cpp.exe" @("--dir=$work/cpp","$PSScriptRoot/protoc/test/compat/p6/Sample.tars")
    if (!(Test-Path -LiteralPath "$work/cpp/Sample.h")) { throw 'Missing Sample.h' }
    Invoke-Checked $compiler (@('uninstall') + $opts)
    if (Test-Path -LiteralPath $alias) { throw 'Alias left after uninstall' }
    Write-Output 'PASS tars2cpp and uninstall'
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force
}
Write-Output "PASS Windows native smoke $target"
