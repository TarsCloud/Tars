[CmdletBinding()]
param([switch]$Resolve, [string]$Assets)
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot '..\cpp\scripts\install-tarsc.ps1') @PSBoundParameters
