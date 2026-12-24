# Clicks through the Windows setup in all five languages, as a person would, and checks what it leaves behind.
# Start: pwsh build/check-setup.ps1 <setup.exe> <folder for the pictures>. Only for a test machine: it installs, uninstalls and closes RERUN STUDIO.
param([string]$Setup, [string]$Pictures)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Text; using System.Runtime.InteropServices;
public struct Box { public int L, T, R, B; }
public static class W {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string text);
  [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h, int id);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, string l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, StringBuilder l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, int msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out Box b);
}
'@
New-Item -ItemType Directory -Force $Pictures | Out-Null
$zero = [IntPtr]::Zero
$desktop = Join-Path ([Environment]::GetFolderPath('Desktop')) 'RERUN STUDIO.lnk'
$chosen = Join-Path $env:APPDATA 'RERUN STUDIO/setup-lang'
$locked = 'C:\locked'; New-Item -ItemType Directory -Force $locked | Out-Null; icacls $locked /deny 'Everyone:(OI)(CI)(W)' | Out-Null
$drive = if (Test-Path 'D:\') { 'D:\' } else { 'C:\elsewhere' }

function Need($what, $ok) { if (-not $ok) { Shot 'failed'; throw "$lang`: $what" }; "  ok $what" }
function Wait-For($what, [scriptblock]$ready, $seconds = 30) { for ($i = 0; $i -lt $seconds * 5; $i++) { $r = & $ready; if ($r) { return $r }; Start-Sleep -Milliseconds 200 }; Shot 'failed'; throw "$lang`: waited for $what" }
function Text($h) { $s = [Text.StringBuilder]::new(500); [void][W]::SendMessage($h, 0x0D, [IntPtr]500, $s); $s.ToString() }
function Inner { [W]::FindWindowEx($script:h, $zero, '#32770', $null) }
function Item($id) { $x = [W]::GetDlgItem((Inner), $id); if ($x -ne $zero) { $x } }
function Click($h) { [void][W]::PostMessage($h, 0xF5, $zero, $zero); Start-Sleep -Milliseconds 900 }
function Button($id) { Click ([W]::GetDlgItem($script:h, $id)) } # 1 = next, 2 = cancel, 3 = back
function Ticked($id) { [W]::SendMessage((Item $id), 0xF0, $zero, [string]$null) -eq 1 }
function Shot($name) {
  if ($script:h) { [void][W]::SetForegroundWindow($script:h); Start-Sleep -Milliseconds 400 }
  $b = [Box]::new(); if (-not $script:h -or -not [W]::GetWindowRect($script:h, [ref]$b)) { $b.R = 1024; $b.B = 768 }
  $p = [Drawing.Bitmap]::new($b.R - $b.L, $b.B - $b.T); $g = [Drawing.Graphics]::FromImage($p)
  $g.CopyFromScreen($b.L, $b.T, 0, 0, $p.Size); $p.Save((Join-Path (Resolve-Path $Pictures) "$lang-$name.png")); $g.Dispose(); $p.Dispose()
}

foreach ($lang in 'da', 'en', 'de', 'fr', 'es') {
  $script:h = $null; $first = $lang -eq 'da'
  "== $lang"
  $p = Start-Process $Setup -PassThru
  $script:h = Wait-For 'the language window' { $p.Refresh(); if ($p.MainWindowHandle -ne $zero) { $p.MainWindowHandle } }
  if ($first) { Shot '1-language' }
  $name = @{ da = 'Dansk'; en = 'English'; de = 'Deutsch'; fr = 'Français'; es = 'Español' }[$lang]
  Need "$name can be chosen" ([W]::SendMessage([W]::FindWindowEx($h, $zero, 'ComboBox', $null), 0x14D, [IntPtr](-1), $name).ToInt64() -ge 0)
  $old = $h; Button 1
  $script:h = Wait-For 'the welcome page' { $p.Refresh(); if ($p.MainWindowHandle -ne $zero -and $p.MainWindowHandle -ne $old -and [W]::GetDlgItem($p.MainWindowHandle, 3) -ne $zero) { $p.MainWindowHandle } }
  Start-Sleep 1; Shot '2-welcome'; Button 1

  $box = Wait-For 'the terms' { Item 1034 }
  Need 'cannot go on before the terms are accepted' (-not [W]::IsWindowEnabled([W]::GetDlgItem($h, 1)))
  Click $box; Shot '3-terms'
  Need 'can go on when they are' ([W]::IsWindowEnabled([W]::GetDlgItem($h, 1)))
  Button 1

  $folder = Wait-For 'the folder page' { Item 1019 }
  Shot '4-folder'; "  suggests $(Text $folder)"
  [void][W]::SendMessage($folder, 0x0C, $zero, $locked); Button 1
  Need 'says no to a folder it cannot save in' (-not [W]::IsWindowEnabled([W]::GetDlgItem($h, 1)))
  Shot '5-refused'; Button 3
  $folder = Wait-For 'the folder page again' { Item 1019 }
  [void][W]::SendMessage($folder, 0x0C, $zero, $drive); Start-Sleep -Milliseconds 300; Button 1
  Start-Sleep 1; if ($first) { Shot '6-installing' }

  $null = Wait-For 'the last page' { Item 1203 } 180
  Shot '7-done'
  Need 'both boxes are ticked' ((Ticked 1203) -and (Ticked 1204))
  if (-not $first) { Click (Item 1203); Click (Item 1204) }
  Button 1
  Need 'the setup closes' ($p.WaitForExit(20000))
  $script:h = $null
  $home_ = Join-Path $drive 'RERUN STUDIO'
  Need "is in $home_" (Test-Path "$home_/RERUN STUDIO.exe")
  Need "shortcut on the desktop: $first" ((Test-Path $desktop) -eq $first)
  if ($first) {
    $app = Wait-For 'the app' { Get-Process 'RERUN STUDIO' -ErrorAction Ignore | Where-Object MainWindowTitle -eq 'RERUN STUDIO' } 60
    Start-Sleep 20; Shot '8-app'
    Need 'the app took over the language' ((Get-Content "$env:APPDATA/RERUN STUDIO/lang") -eq $lang -and -not (Test-Path $chosen))
    Stop-Process -Name 'RERUN STUDIO' -Force; Start-Sleep 2
  } else {
    Start-Sleep 3
    Need 'the app stays closed' (-not (Get-Process 'RERUN STUDIO' -ErrorAction Ignore))
    Need 'the language waits for the app' ((Get-Content $chosen) -eq $lang)
  }
}
$lang = 'uninstall'
[void](New-Item $desktop -ItemType File -Force)
Start-Process "$home_/Uninstall RERUN STUDIO.exe" /S -Wait
$null = Wait-For 'the folder to go' { -not (Test-Path $home_) } 60
Need 'the shortcuts are gone' (-not (Test-Path $desktop) -and -not (Test-Path "$env:APPDATA/Microsoft/Windows/Start Menu/Programs/RERUN STUDIO.lnk"))
