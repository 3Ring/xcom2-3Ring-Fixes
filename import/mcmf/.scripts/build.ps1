Param(
    [string] $srcDirectory, # the folder that contains the MCMFixes folder
    [string] $sdkPath,      # the XCOM 2 WOTC SDK
    [string] $gamePath,     # the XCOM 2 WOTC game directory (the build copies the finished mod to <gamePath>\XComGame\Mods)
    [string] $config        # "default" or "debug"
)

. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) "X2ModBuildCommon\build_common.ps1")

# Set X2_SKIP_GAME_COPY=1 to leave the build in the SDK staging folder instead of copying it into <gamePath>\XComGame\Mods.
# A staged LWOTC breaks these builds: its XComEngine.ini starts with !ModEditPackages=() (wiping our entries) and the
# build cleans the SDK's compiled LWOTC scripts. Move it aside for the build and always put it back.
$lwotcStaging = Join-Path $sdkPath "XComGame\Mods\LongWarOfTheChosen"
$lwotcAside = Join-Path $sdkPath "XComGame\LongWarOfTheChosen.mcmf-aside" # outside Mods, which the compiler scans
$moved = Test-Path $lwotcStaging
if (Test-Path $lwotcAside) { throw "$lwotcAside already exists (an earlier build was killed). Check it, move it back to $lwotcStaging if it is the real LWOTC, then rebuild." }
try {
    if ($moved) { Move-Item $lwotcStaging $lwotcAside }
    $builder = [BuildProject]::new("MCMFixes", $srcDirectory, $sdkPath, $gamePath)
    if ($config -eq "debug") { $builder.EnableDebug() }
    $builder.InvokeBuild()
} finally {
    if ($moved) {
        Move-Item $lwotcAside $lwotcStaging
        Write-Host "Note: LWOTC's compiled scripts in the SDK were cleaned; run build-lwotc.bat -config compiletest from the lwotc-local checkout to rebuild them."
    }
}
