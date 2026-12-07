Param(
    [string] $srcDirectory, # the folder that contains the FastSoldierList folder
    [string] $sdkPath,      # the XCOM 2 WOTC SDK
    [string] $gamePath,     # the XCOM 2 WOTC game directory
    [string] $config        # "default" or "debug" (defines the debug symbol, enabling the *Dbg log macros)
)

. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) "X2ModBuildCommon\build_common.ps1")

# A staged LWOTC breaks this build: its XComEngine.ini starts with !ModEditPackages=() (wiping our entry) and the
# build cleans the SDK's compiled LWOTC scripts. Move it aside for the build and always put it back.
$lwotcStaging = Join-Path $sdkPath "XComGame\Mods\LongWarOfTheChosen"
$lwotcAside = Join-Path $sdkPath "XComGame\LongWarOfTheChosen.fsl-aside" # outside Mods, which the compiler scans
$moved = Test-Path $lwotcStaging
try {
    if ($moved) { Move-Item $lwotcStaging $lwotcAside }
    $builder = [BuildProject]::new("FastSoldierList", $srcDirectory, $sdkPath, $gamePath)
    if ($config -eq "debug") { $builder.EnableDebug() }
    $builder.InvokeBuild()
} finally {
    if ($moved) {
        Move-Item $lwotcAside $lwotcStaging
        Write-Host "Note: LWOTC's compiled scripts in the SDK were cleaned; run build-lwotc.bat -config compiletest from the lwotc-local checkout to rebuild them."
    }
}
