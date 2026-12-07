# Publishes a built mod to the Steam Workshop: the SDK staging folder as content, its ModPreview.jpg, the x2proj Name as
# title, ReadMe.txt as the description, and the given tags. Without <Mod>\PublishedFileId.ID it creates a private item first.
# ModBuddy's Publish Mod needs extra setup and blanks the title and description on update; this replaces it.
# Needs Steam running as the item's owner and 32-bit PowerShell (ModBuddy's Steam libraries are 32-bit):
#   C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -File .scripts\workshop_publish.ps1 -Mod 3RingFixes -Tags "War of the Chosen,UI"
Param(
    [Parameter(Mandatory)] [string] $Mod,
    [Parameter(Mandatory)] [string] $Tags,
    [string] $ChangeNote = "",
    [switch] $Private,
    [string] $SdkPath = $env:XCOM2SDKPATH
)
$ErrorActionPreference = "Stop"
$repo = Split-Path $PSScriptRoot
$idFile = Join-Path $repo "$Mod\PublishedFileId.ID"
$x2proj = Join-Path $repo "$Mod\$Mod.x2proj"
$staged = Join-Path $SdkPath "XComGame\Mods\$Mod"
if (-not (Test-Path (Join-Path $staged "$Mod.XComMod"))) { throw "$staged is not a built mod: run build.bat first" }
$title = ([xml](Get-Content $x2proj)).Project.PropertyGroup[0].Name
$description = (& python (Join-Path $PSScriptRoot "workshop_bbcode.py") (Join-Path $repo "$Mod\ReadMe.txt")) -join "`n"

# SteamAPI.Init reads the app ID from steam_appid.txt in the working directory and loads the native DLLs beside it.
$work = Join-Path $env:TEMP "workshop_publish"
New-Item -ItemType Directory -Force $work | Out-Null
Copy-Item (Join-Path $SdkPath "Binaries\Win32\ModBuddy\Extensions\Application\*") $work -Include Steamworks.NET.dll, CSteamworks.dll, steam_api.dll
Set-Content (Join-Path $work "steam_appid.txt") "268500"
Set-Location $work
[Environment]::CurrentDirectory = $work
Add-Type -Path (Join-Path $work "Steamworks.NET.dll")
if (-not [Steamworks.SteamAPI]::Init()) { throw "SteamAPI.Init failed: is Steam running and logged in?" }
$app = [Steamworks.AppId_t]::new(268500)

function Wait-Result($call, [type] $resultType) {
    $failed = $false
    for ($i = 0; -not [Steamworks.SteamUtils]::IsAPICallCompleted($call, [ref]$failed); $i++) {
        if ($i -ge 6000) { throw "Steam call timed out" }
        [Steamworks.SteamAPI]::RunCallbacks()
        Start-Sleep -Milliseconds 100
    }
    $size = [Runtime.InteropServices.Marshal]::SizeOf([Activator]::CreateInstance($resultType))
    $buffer = [Runtime.InteropServices.Marshal]::AllocHGlobal($size)
    try {
        $callbackId = $resultType.GetField("k_iCallback").GetValue($null)
        if (-not [Steamworks.SteamUtils]::GetAPICallResult($call, $buffer, $size, $callbackId, [ref]$failed) -or $failed) { throw "Steam call failed" }
        # PowerShell would pick the PtrToStructure(IntPtr, Object) overload, so call the Type one directly
        $result = [Runtime.InteropServices.Marshal].GetMethod("PtrToStructure", [type[]]@([IntPtr], [type])).Invoke($null, @($buffer, $resultType))
    } finally { [Runtime.InteropServices.Marshal]::FreeHGlobal($buffer) }
    if ($result.m_eResult -ne [Steamworks.EResult]::k_EResultOK) { throw "Steam returned $($result.m_eResult)" }
    $result
}

try {
    $created = -not (Test-Path $idFile)
    if ($created) {
        $result = Wait-Result ([Steamworks.SteamUGC]::CreateItem($app, [Steamworks.EWorkshopFileType]::k_EWorkshopFileTypeCommunity)) ([Steamworks.CreateItemResult_t])
        $id = $result.m_nPublishedFileId.m_PublishedFileId
        Set-Content $idFile $id -NoNewline
        (Get-Content $x2proj -Raw) -replace "<SteamPublishID>0</SteamPublishID>", "<SteamPublishID>$id</SteamPublishID>" | Set-Content $x2proj -NoNewline
        Write-Host "Created item $id (rebuild so its .XComMod carries the ID)"
    }
    $id = [uint64](Get-Content $idFile).Trim()
    $update = [Steamworks.SteamUGC]::StartItemUpdate($app, [Steamworks.PublishedFileId_t]::new($id))
    [void][Steamworks.SteamUGC]::SetItemTitle($update, $title)
    [void][Steamworks.SteamUGC]::SetItemDescription($update, $description)
    [void][Steamworks.SteamUGC]::SetItemTags($update, [System.Collections.Generic.List[string]]($Tags -split "\s*,\s*"))
    [void][Steamworks.SteamUGC]::SetItemContent($update, $staged)
    [void][Steamworks.SteamUGC]::SetItemPreview($update, (Join-Path $staged "ModPreview.jpg"))
    if ($created -or $Private) { [void][Steamworks.SteamUGC]::SetItemVisibility($update, [Steamworks.ERemoteStoragePublishedFileVisibility]::k_ERemoteStoragePublishedFileVisibilityPrivate) }
    [void](Wait-Result ([Steamworks.SteamUGC]::SubmitItemUpdate($update, $ChangeNote)) ([Steamworks.SubmitItemUpdateResult_t]))
    Write-Host "Published $id`: $title`nhttps://steamcommunity.com/sharedfiles/filedetails/?id=$id"
} finally { [Steamworks.SteamAPI]::Shutdown() }
