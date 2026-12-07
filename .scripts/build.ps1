Param(
    [string] $srcDirectory, # this repo's root, which holds the 3RingFixes* package folders
    [string] $sdkPath,      # the XCOM 2 WOTC SDK
    [string] $gamePath,     # the XCOM 2 WOTC game directory (the build copies each finished mod to <gamePath>\XComGame\Mods, or to $env:X2MBC_MODS_ROOT when set)
    [string] $config,       # "default" or "debug" (defines the debug symbol, enabling the *Dbg log macros)
    [string] $mods = "core" # comma-separated: core, lwotc, ssaat, dsl, or all
)

. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) "X2ModBuildCommon\build_common.ps1")

# Each add-on extends another mod's classes and reads 3RingFixes' settings, so the compiler needs those sources too (the Build-only
# +ModEditPackages lines in its Config/XComEngine.ini, which the build strips again afterwards).
$workshop = Join-Path (Split-Path (Split-Path (Split-Path $gamePath))) "workshop\content\268500"
$lwotcRepo = $env:LWOTC_REPO
$coreSrc = Join-Path $srcDirectory "3RingFixes\Src"
$addOnSrc = @{
    "3RingFixes_LWOTC" = @("$lwotcRepo\LongWarOfTheChosen\Src", "$lwotcRepo\BetterSecondWaveSupport\Src", $coreSrc)
    "3RingFixes_SSAAT" = @((Join-Path $workshop "1529472981\Src"), $coreSrc)
    "3RingFixes_DSL"   = @((Join-Path $workshop "2832773856\Src"), $coreSrc)
}
$names = @{ core = "3RingFixes"; lwotc = "3RingFixes_LWOTC"; ssaat = "3RingFixes_SSAAT"; dsl = "3RingFixes_DSL" }
$wanted = if ($mods -eq "all") { @("core", "lwotc", "ssaat", "dsl") } else { $mods -split "," }

# A staged LWOTC breaks these builds: its XComEngine.ini starts with !ModEditPackages=() (wiping our entries) and the
# build cleans the SDK's compiled LWOTC scripts. Move it aside for the builds and always put it back.
$lwotcStaging = Join-Path $sdkPath "XComGame\Mods\LongWarOfTheChosen"
$lwotcAside = Join-Path $sdkPath "XComGame\LongWarOfTheChosen.trf-aside" # outside Mods, which the compiler scans
if (Test-Path $lwotcAside) { throw "$lwotcAside already exists (an earlier build was killed). Check it, move it back to $lwotcStaging if it is the real LWOTC, then rebuild." }
$moved = Test-Path $lwotcStaging
try {
    if ($moved) { Move-Item $lwotcStaging $lwotcAside }
    foreach ($key in $wanted) {
        $mod = $names[$key.Trim()]
        if (!$mod) { throw "Unknown mod '$key': use core, lwotc, ssaat, dsl or all" }
        if ($mod -eq "3RingFixes_LWOTC" -and !$lwotcRepo) { throw "Set LWOTC_REPO to an LWOTC checkout to build the LWOTC add-on" }
        $builder = [BuildProject]::new($mod, $srcDirectory, $sdkPath, $gamePath)
        if ($config -eq "debug") { $builder.EnableDebug() }
        foreach ($src in $addOnSrc[$mod]) { $builder.IncludeSrc($src) }
        $builder.InvokeBuild()
        if ($addOnSrc.ContainsKey($mod)) {
            # The Build-only lines exist only so the compiler builds the other packages first; the game would try to load them.
            # The SDK staging copy is stripped too because ModBuddy's Workshop upload sends that folder.
            $modsRoot = if ($env:X2MBC_MODS_ROOT) { $env:X2MBC_MODS_ROOT } else { Join-Path $gamePath "XComGame\Mods" }
            foreach ($root in @($modsRoot, (Join-Path $sdkPath "XComGame\Mods"))) {
                $ini = Join-Path $root "$mod\Config\XComEngine.ini"
                (Get-Content $ini) | Where-Object { $_ -notmatch "^\+ModEditPackages=(?!$mod`$)|^; Build-only" } | Set-Content $ini
            }
        }
    }
} finally {
    if ($moved) {
        Move-Item $lwotcAside $lwotcStaging
        Write-Warning "LWOTC's compiled scripts in the SDK were cleaned; run build-lwotc.bat -config compiletest from the LWOTC checkout to rebuild them."
    }
}
