Param(
    [string] $srcDirectory, # the folder that contains the FastSoldierList_LWOTC folder
    [string] $sdkPath,      # the XCOM 2 WOTC SDK
    [string] $gamePath,     # the XCOM 2 WOTC game directory
    [string] $config        # "default" or "debug" (defines the debug symbol, enabling the *Dbg log macros)
)

. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) "X2ModBuildCommon\build_common.ps1")

# The add-on extends LWOTC and FastSoldierList classes, so the compiler needs their sources and packages
# (the +ModEditPackages lines in Config/XComEngine.ini, in LWOTC's order). LWOTC's sources: $env:LWOTC_REPO, default an LWOTC checkout.
$lwotcRepo = if ($env:LWOTC_REPO) { $env:LWOTC_REPO } else { Join-Path $HOME "lwotc" }

# A staged LWOTC breaks this build: its XComEngine.ini starts with !ModEditPackages=() (wiping our entries) and the
# build cleans the SDK's compiled LWOTC scripts. Move it aside for the build and always put it back.
$lwotcStaging = Join-Path $sdkPath "XComGame\Mods\LongWarOfTheChosen"
$lwotcAside = Join-Path $sdkPath "XComGame\LongWarOfTheChosen.fsl-aside" # outside Mods, which the compiler scans
$moved = Test-Path $lwotcStaging
try {
    if ($moved) { Move-Item $lwotcStaging $lwotcAside }
    $builder = [BuildProject]::new("FastSoldierList_LWOTC", $srcDirectory, $sdkPath, $gamePath)
    if ($config -eq "debug") { $builder.EnableDebug() }
    $builder.IncludeSrc((Join-Path $lwotcRepo "LongWarOfTheChosen\Src"))
    $builder.IncludeSrc((Join-Path $lwotcRepo "BetterSecondWaveSupport\Src"))
    $builder.IncludeSrc((Join-Path $srcDirectory "FastSoldierList\Src"))
    $builder.InvokeBuild()
    # Those ModEditPackages lines exist only so the compiler builds the other packages first; the game would try to load them.
    # In the game's Mods, or in the SDK staging folder when X2_SKIP_GAME_COPY=1 left it there
    $modsRoot = if ($env:X2_SKIP_GAME_COPY -eq "1") { $sdkPath } else { $gamePath }
    $ini = Join-Path $modsRoot "XComGame\Mods\FastSoldierList_LWOTC\Config\XComEngine.ini"
    (Get-Content $ini) | Where-Object { $_ -notmatch '^\+ModEditPackages=(?!FastSoldierList_LWOTC$)|^; Build-only' } | Set-Content $ini
} finally {
    if ($moved) {
        Move-Item $lwotcAside $lwotcStaging
        Write-Host "Note: LWOTC's compiled scripts in the SDK were cleaned; run build-lwotc.bat -config compiletest from the lwotc-local checkout to rebuild them."
    }
}
