Param(
    [string] $srcDirectory, # the folder that contains the DSLFastRows folder
    [string] $sdkPath,      # the XCOM 2 WOTC SDK
    [string] $gamePath,     # the XCOM 2 WOTC game directory
    [string] $config        # "default" or "debug"
)

. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) "X2ModBuildCommon\build_common.ps1")

# The row class extends Detailed Soldier Lists' (Workshop WOTC_DSL_Rusty), so the compiler needs its sources (incl. LW_Tuple).
$dslSrc = Join-Path (Split-Path (Split-Path (Split-Path $gamePath))) "workshop\content\268500\2832773856\Src"

# A staged LWOTC breaks this build (its XComEngine.ini wipes ModEditPackages and the build cleans its compiled scripts): move it aside.
$lwotcStaging = Join-Path $sdkPath "XComGame\Mods\LongWarOfTheChosen"
$lwotcAside = Join-Path $sdkPath "XComGame\LongWarOfTheChosen.dsl-aside" # outside Mods, which the compiler scans
$moved = Test-Path $lwotcStaging
try {
    if ($moved) { Move-Item $lwotcStaging $lwotcAside }
    $builder = [BuildProject]::new("DSLFastRows", $srcDirectory, $sdkPath, $gamePath)
    if ($config -eq "debug") { $builder.EnableDebug() }
    $builder.IncludeSrc($dslSrc)
    $builder.InvokeBuild()
    # Those ModEditPackages lines exist only so the compiler builds DSL first; the game would try to load them.
    $ini = Join-Path $gamePath "XComGame\Mods\DSLFastRows\Config\XComEngine.ini"
    (Get-Content $ini) | Where-Object { $_ -notmatch '^\+ModEditPackages=(?!DSLFastRows$)|^; Build-only' } | Set-Content $ini
} finally {
    if ($moved) { Move-Item $lwotcAside $lwotcStaging }
}
