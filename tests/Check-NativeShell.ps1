#Requires -Version 7.3
param([Parameter(Mandatory)][string]$SourceRoot)
$ErrorActionPreference='Stop'
$src=Join-Path $SourceRoot 'plugins/topbar/src'
function Require-Source([string]$file,[string[]]$items){
    $text=[IO.File]::ReadAllText((Join-Path $src $file)) -replace '\s',''
    foreach($item in $items){
        if(!$text.Contains(($item -replace '\s',''))){throw "Check Windows routing in $file ($item)"}
    }
}
Require-Source 'native_shell.rs' @('matches!(vk,VK_LWIN|VK_RWIN)||win_held||(ctrl&&vk==VK_ESCAPE)','Start=>Some(&[VK_CONTROL,VK_ESCAPE])','Quick|Volume|Wifi|Bt=>Some(&[VK_LWIN,0x41])')
Require-Source 'run/hook.rs' @('if direct_desktop_arrow(k,w)','if crate::native_shell::passthrough','return CallNextHookEx(null_mut(),n,w,l);')
Require-Source 'fly/open.rs' @('crate::native_shell::panel_keys(k)','crate::keys(chord)')
Require-Source 'bar_click.rs' @('if let Some(panel)=native_panel(h,left,mid)','Start=>keys(&[VK_CONTROL,VK_ESCAPE])','Quick=>keys(&[VK_LWIN,0x41])','ms-settings:sound','ms-settings:bluetooth','ms-settings:network-wifi','ms-settings:powersleep')
Require-Source 'second/wnd.rs' @('crate::click(i,msg==WM_LBUTTONDOWN,msg==WM_MBUTTONDOWN)','crate::click(h,false,false)')
$dir=Join-Path $PSScriptRoot '../config/WinRust'
$style=(Get-Content "$dir/style.txt" -Raw).Trim()
$pair=Get-Content "$dir/windows-looks.txt" -Raw|ConvertFrom-StringData
$glass=Get-Content "$dir/glass.txt" -Raw|ConvertFrom-StringData
if($style -ne 'dock' -or $glass.liquid -ne '1' -or $glass.float -ne '1' -or $glass.appearance -ne '2'){throw 'Floating glass and system appearance required'}
$themes=Get-Content "$dir/themes.txt"
foreach($name in @($pair.light,$pair.dark)){
    if(!$name -or !($themes|Where-Object {$_.StartsWith($name+[char]9+'dock'+[char]9)})){throw 'Missing light/dark dock look'}
}
'Windows shell routes and floating glass defaults checked.'
