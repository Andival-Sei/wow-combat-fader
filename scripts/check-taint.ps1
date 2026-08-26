[CmdletBinding()]
param(
    [string]$AddonPath = (Join-Path $PSScriptRoot '..\CoolinatorCombatFader'),
    [string]$Target = '12.1.0'
)

$resolvedAddonPath = (Resolve-Path -LiteralPath $AddonPath -ErrorAction Stop).Path

& pnpm dlx taintlint@0.3.0 $resolvedAddonPath --target $Target
exit $LASTEXITCODE
