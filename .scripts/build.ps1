Param(
    [string] $srcDirectory, # the folder that contains the FastSoldierList folder
    [string] $sdkPath,      # the XCOM 2 WOTC SDK
    [string] $gamePath,     # the XCOM 2 WOTC game directory
    [string] $config        # "default"
)

. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) "X2ModBuildCommon\build_common.ps1")

$builder = [BuildProject]::new("FastSoldierList", $srcDirectory, $sdkPath, $gamePath)
$builder.InvokeBuild()
