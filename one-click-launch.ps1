# One-click launch: cleanup -> SmoovPlay (waits for frame tap) -> chiaki -> wake PS5 & connect.
# Tested on Windows 11 + RTX 5090. Run:  powershell -ExecutionPolicy Bypass -File one-click-launch.ps1
$ErrorActionPreference = 'Stop'

$ws = Split-Path -Parent $MyInvocation.MyCommand.Path
$smoov = "$env:LOCALAPPDATA\Programs\SmoovPlay"

Write-Output '[1/6] kill leftover processes...'
# Cleanup: a missing process is expected and harmless — suppress only here.
Get-Process chiaki -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Process python -ErrorAction SilentlyContinue |
  Where-Object { $_.Path -like '*SmoovPlay*' } | Stop-Process -Force
Start-Sleep -Seconds 3

# auto_connect must stay off: the stream has to start AFTER SmoovPlay is waiting,
# otherwise the frame tap misses the stream start ("no picture").
reg delete "HKCU\Software\Chiaki\Chiaki\registered_hosts\1" /v auto_connect /f 2>$null | Out-Null
Write-Output '[2/6] auto_connect disabled (script clicks to connect instead)'

Write-Output '[3/6] start chiaki (OpenGL + frametap)...'
$env:CHIAKI_FRAMETAP = '1'
Start-Process -FilePath "$smoov\chiaki\chiaki.exe" -ArgumentList '--opengl'
Start-Sleep -Seconds 12

Write-Output '[4/6] start SmoovPlay (waiting for frames)...'
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "`"$ws\start-120fps.cmd`""

Write-Output '[5/6] waiting for SmoovPlay ready...'
$ready = $false
for ($i = 0; $i -lt 30; $i++) {
  Start-Sleep -Seconds 5
  $sw = Get-Process python -ErrorAction SilentlyContinue | Where-Object { $_.Path -like '*SmoovPlay*' }
  if ($sw) { $ready = $true; Start-Sleep -Seconds 12; break }
}
if (-not $ready) { Write-Output '!! SmoovPlay not ready, connecting anyway'; }

Write-Output '[6/6] double-click the console row to connect...'
Add-Type @"
using System;
using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential)]
public struct R3 { public int Left, Top, Right, Bottom; }
[StructLayout(LayoutKind.Sequential)]
public struct P3 { public int X, Y; }
public class U4 {
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R3 r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref P3 p);
}
public class DP {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int v);
}
"@
# PER_MONITOR DPI awareness: real pixel coords, no virtualization
[DP]::SetProcessDpiAwareness(2) | Out-Null
$p = Get-Process chiaki | Select-Object -First 1
$hwnd = $p.MainWindowHandle
[U4]::ShowWindow($hwnd, 9) | Out-Null
Start-Sleep -Milliseconds 500
[U4]::SetForegroundWindow($hwnd) | Out-Null
Start-Sleep -Milliseconds 500
$r = New-Object R3
[U4]::GetWindowRect($hwnd, [ref]$r) | Out-Null
# Console row center in client coords, proportional (robust against DPI and window size)
$pt = New-Object P3
$pt.X = [int](($r.Right - $r.Left) * 0.254)
$pt.Y = [int](($r.Bottom - $r.Top) * 0.18)
[U4]::ClientToScreen($hwnd, [ref]$pt) | Out-Null
[U4]::SetCursorPos($pt.X, $pt.Y) | Out-Null
Start-Sleep -Milliseconds 300
[U4]::mouse_event(0x02, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 80
[U4]::mouse_event(0x04, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 250
[U4]::mouse_event(0x02, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 80
[U4]::mouse_event(0x04, 0, 0, 0, [IntPtr]::Zero)
Write-Output ("double-click at {0},{1}, hwnd {2}" -f $pt.X, $pt.Y, $hwnd)
Write-Output 'DONE. PS5 wake + stream + interpolation fully automatic. Picture ready in 60-90s.'
Write-Output 'Gamepad targets the SmoovPlay window. Ctrl+Alt+R saves the last 30s.'
