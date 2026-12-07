Param(
    [string] $srcDirectory, # the folder that contains the UltrawideFixes_LWOTC folder
    [string] $sdkPath,      # the XCOM 2 WOTC SDK
    [string] $gamePath,     # the XCOM 2 WOTC game directory
    [string] $config        # "default" or "debug"
)

. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) "X2ModBuildCommon\build_common.ps1")

# The overrides extend LWOTC classes and call UltrawideFixes_Hooks, so the compiler needs both source trees and packages (the
# +ModEditPackages lines in Config/XComEngine.ini, in LWOTC's order, UltrawideFixes first). Sources: the Workshop LWOTC's Src
# ($env:LWOTC_SRC), BetterSecondWaveSupport ($env:LWOTC_BSWS_SRC, which the Workshop Src omits) and the UltrawideFixes Src that has
# the hooks ($env:UWF_SRC, default: the planner-hooks checkout beside this repo).
$lwotcSrc = if ($env:LWOTC_SRC) { $env:LWOTC_SRC } else { "D:\Program Files (x86)\Steam\steamapps\workshop\content\268500\2683996590\Src" }
$uwfSrc = if ($env:UWF_SRC) { $env:UWF_SRC } else { Join-Path $srcDirectory "..\xcom-ui-click-fix-planner\UltrawideFixes\Src" }

# A staged LWOTC breaks this build: its XComEngine.ini starts with !ModEditPackages=() (wiping our entries) and the
# build cleans the SDK's compiled LWOTC scripts. Move it aside for the build and always put it back.
$lwotcStaging = Join-Path $sdkPath "XComGame\Mods\LongWarOfTheChosen"
$lwotcAside = Join-Path $sdkPath "XComGame\LongWarOfTheChosen.uwfl-aside" # outside Mods, which the compiler scans
$moved = Test-Path $lwotcStaging
try {
    if ($moved) { Move-Item $lwotcStaging $lwotcAside }
    $builder = [BuildProject]::new("UltrawideFixes_LWOTC", $srcDirectory, $sdkPath, $gamePath)
    if ($config -eq "debug") { $builder.EnableDebug() }
    $builder.IncludeSrc($lwotcSrc)
    if ($env:LWOTC_BSWS_SRC) { $builder.IncludeSrc($env:LWOTC_BSWS_SRC) }
    $builder.IncludeSrc($uwfSrc)
    $builder.InvokeBuild()
    # Those ModEditPackages lines exist only so the compiler builds the other packages first; the game would try to load them.
    $ini = Join-Path $gamePath "XComGame\Mods\UltrawideFixes_LWOTC\Config\XComEngine.ini"
    if (Test-Path $ini) {
        (Get-Content $ini) | Where-Object { $_ -notmatch '^\+ModEditPackages=(?!UltrawideFixes_LWOTC$)|^; Build-only' } | Set-Content $ini
    }
} finally {
    if ($moved) {
        Move-Item $lwotcAside $lwotcStaging
        Write-Host "Note: LWOTC's compiled scripts in the SDK were cleaned; run build-lwotc.bat -config compiletest from an LWOTC checkout to rebuild them."
    }
}
