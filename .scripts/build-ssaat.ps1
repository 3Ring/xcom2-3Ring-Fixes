Param(
    [string] $srcDirectory, # the folder that contains the FastSoldierList_SSAAT folder
    [string] $sdkPath,      # the XCOM 2 WOTC SDK
    [string] $gamePath,     # the XCOM 2 WOTC game directory
    [string] $config        # "default" or "debug" (defines the debug symbol, enabling the *Dbg log macros)
)

. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) "X2ModBuildCommon\build_common.ps1")

# The add-on extends Squad Select At Any Time and FastSoldierList classes, so the compiler needs their sources and packages
# (the +ModEditPackages lines in Config/XComEngine.ini). Squad Select At Any Time's sources: its Workshop copy (1529472981),
# found from gamePath so an SDK slot outside steamapps builds too.
$ssaatSrc = Join-Path (Split-Path (Split-Path $gamePath)) "..\workshop\content\268500\1529472981\Src"

# A staged LWOTC breaks this build: its XComEngine.ini starts with !ModEditPackages=() (wiping our entries) and the
# build cleans the SDK's compiled LWOTC scripts. Move it aside for the build and always put it back.
$lwotcStaging = Join-Path $sdkPath "XComGame\Mods\LongWarOfTheChosen"
$lwotcAside = Join-Path $sdkPath "XComGame\LongWarOfTheChosen.fsl-aside" # outside Mods, which the compiler scans
$moved = Test-Path $lwotcStaging
try {
    if ($moved) { Move-Item $lwotcStaging $lwotcAside }
    $builder = [BuildProject]::new("FastSoldierList_SSAAT", $srcDirectory, $sdkPath, $gamePath)
    if ($config -eq "debug") { $builder.EnableDebug() }
    $builder.IncludeSrc($ssaatSrc)
    $builder.IncludeSrc((Join-Path $srcDirectory "FastSoldierList\Src"))
    $builder.InvokeBuild()
    # Those ModEditPackages lines exist only so the compiler builds the other packages first; the game would try to load them.
    # In the game's Mods, or in the SDK staging folder when X2_SKIP_GAME_COPY=1 left it there
    $modsRoot = if ($env:X2_SKIP_GAME_COPY -eq "1") { $sdkPath } else { $gamePath }
    $ini = Join-Path $modsRoot "XComGame\Mods\FastSoldierList_SSAAT\Config\XComEngine.ini"
    (Get-Content $ini) | Where-Object { $_ -notmatch '^\+ModEditPackages=(?!FastSoldierList_SSAAT$)|^; Build-only' } | Set-Content $ini
} finally {
    if ($moved) {
        Move-Item $lwotcAside $lwotcStaging
        Write-Host "Note: LWOTC's compiled scripts in the SDK were cleaned; run build-lwotc.bat -config compiletest from the lwotc-local checkout to rebuild them."
    }
}
