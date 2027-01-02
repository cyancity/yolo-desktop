#requires -Version 7.3
[CmdletBinding()]
param([switch]$Latest,[switch]$CheckOnly,[string]$WinSource='https://github.com/HuhDept/WinRust.git',[string]$StageSource='https://github.com/e1roy/stage-manager-for-windows.git',[string]$Maker='makensis.exe')
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
$repo=$PSScriptRoot
$work=Join-Path $env:TEMP ("YD-"+[guid]::NewGuid().ToString('N'))
New-Item $work -ItemType Directory|Out-Null
$bin=Join-Path $work 'bin'
New-Item $bin -ItemType Directory|Out-Null
$rust='4ff03850167daf2408a3c9e5fb5c513812ba3102'
$stage='7005311df5cbde4b1f385b868d7f37fbc04c1932'
if($Latest){
 $rust=(Invoke-RestMethod https://api.github.com/repos/HuhDept/WinRust/releases/latest).tag_name
 $stage=(Invoke-RestMethod https://api.github.com/repos/e1roy/stage-manager-for-windows/releases/latest).tag_name
 if($rust -notmatch '^v?\d+\.\d+\.\d+$' -or $stage -notmatch '^v?\d+\.\d+\.\d+$'){throw 'Review release names'}
}
function New-PatchedSource($source,$ref,$folder,$patches,$expected){
 Write-Host "Checking $ref in $folder"
 git init -q $folder
 Push-Location $folder
 try{
  git -c core.autocrlf=false fetch --quiet --depth=1 $source $ref
  git -c core.autocrlf=false checkout -q --detach FETCH_HEAD
  foreach($patch in $patches){
   $file=$patch.FullName
   Write-Host $patch.Name
   try { git apply --index --binary --whitespace=nowarn $file }
   catch {
    if(!$Latest){throw}
    git apply --reverse --check --binary $file
    Write-Host 'Already applied in upstream'
   }
  }
  $tree=git write-tree
  if(!$Latest -and $tree -ne $expected){throw "Tree mismatch $tree"}
 }finally{Pop-Location}
}
$series=Get-ChildItem "$repo/patches/winrust-main/*.patch" | Sort-Object Name
New-PatchedSource $WinSource $rust "$work/rust" $series 'e2a4d07ca5d1947b25a1421e6b78e3fb27c34982'
New-PatchedSource $StageSource $stage "$work/stage" @(Get-Item "$repo/patches/stage.patch","$repo/patches/stage-dialog-repaint.patch","$repo/patches/stage-qqmusic-edge.patch","$repo/patches/stage-browser-background.patch","$repo/patches/stage-browser-fallback.patch","$repo/patches/stage-depth.patch","$repo/patches/stage-restore-display.patch","$repo/patches/stage-primary-display.patch","$repo/patches/stage-fast-monitor-check.patch","$repo/patches/stage-explorer-filter.patch","$repo/patches/stage-dock-harmony.patch","$repo/patches/stage-cached-identity.patch","$repo/patches/stage-arc-lens.patch","$repo/patches/stage-manual-drop.patch") 'a616dd25faca0b149c4f0c0421423fd3fd57a4ec'
& "$repo/tests/Check-NativeShell.ps1" -SourceRoot "$work/rust"
if($CheckOnly){return}
Push-Location "$work/rust"
try{
 $env:RUSTFLAGS="-C target-feature=+crt-static --remap-path-prefix=$env:USERPROFILE=USER --remap-path-prefix=$pwd=SOURCE"
 cargo build --locked --release -p topbar -p rtaskmgr-win32 -p oxid-settings
 cargo test --locked --release -p topbar -- paint::paint_tests:: main_tests::bar_tests::single_layout_indicator main_tests::fullscreen_hold_tests::start_temporarily native_shell msix:: entry_tests jump:: buttons::drag::group_tests pin_restore file_manager music_target favorites custom_island dock_wake dock_scene capsule_hide fullscreen:: liquid:: fade:: chrome_profile pinmatch native_panel dock_glass tray:: clock personal::motion system_group speaker_highlight language_highlight tray_highlight lang:: island:: menubar:: icon_contrast:: shared:: explorer_window_filter hidden_window_filter
 cargo test --locked --release -p winrust-common
 Copy-Item target/release/topbar.exe,target/release/oxid-settings.exe,target/release/rtaskmgr-win32.exe $bin
}finally{Pop-Location}
Push-Location "$work/stage/stage_mgr_go"
try{
 $env:STAGEMANAGER_DATA_DIR="$work/stage-test"
 go test -p 1 ./...
 go vet ./...
 go tool mygo build
 Copy-Item build/windows-amd64/StageManagerForWindows.exe $bin
}finally{Pop-Location}
& "$repo/Package.ps1" -Bin $bin -Maker $Maker

