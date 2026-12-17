# Keep the PowerShell entry point for existing callers.
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'tarscpp/runner.exe')
exit $LASTEXITCODE
