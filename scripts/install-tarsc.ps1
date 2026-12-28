[CmdletBinding()]
param([switch]$Resolve, [switch]$Ensure, [string]$Assets)
if (($Ensure -and $Resolve) -or ($Assets -and ($Resolve -or $Ensure))) {
    throw 'Use only one of -Ensure, -Resolve or -Assets DIRECTORY'
}
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot '..\cpp\scripts\install-tarsc.ps1') @PSBoundParameters
