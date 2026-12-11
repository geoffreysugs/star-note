<#
  啟動 Windows 版 App、等待繪製完成、擷取視窗畫面後關閉。
  用法：powershell -File tool\screenshot_windows.ps1 -Exe build\windows\x64\runner\Debug\star_note.exe -Out docs\screenshots\p0\home.png
#>
param(
    [Parameter(Mandatory)] [string]$Exe,
    [Parameter(Mandatory)] [string]$Out,
    [int]$WaitSeconds = 8,
    [string[]]$AppArgs = @()
)
Add-Type -AssemblyName System.Drawing
Add-Type -Namespace W -Name U -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out RECT r, int s);
public struct RECT { public int L, T, R, B; }
'@
$p = if ($AppArgs.Count -gt 0) { Start-Process -FilePath $Exe -ArgumentList $AppArgs -PassThru } else { Start-Process -FilePath $Exe -PassThru }
try {
    $deadline = (Get-Date).AddSeconds(30)
    while ($p.MainWindowHandle -eq 0 -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 300; $p.Refresh() }
    Start-Sleep -Seconds $WaitSeconds
    [void][W.U]::SetForegroundWindow($p.MainWindowHandle)
    Start-Sleep -Milliseconds 500
    $r = New-Object W.U+RECT
    # DWMWA_EXTENDED_FRAME_BOUNDS (9) excludes the invisible resize border.
    [void][W.U]::DwmGetWindowAttribute($p.MainWindowHandle, 9, [ref]$r, 16)
    $w = $r.R - $r.L; $h = $r.B - $r.T
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($r.L, $r.T, 0, 0, $bmp.Size)
    New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
    $bmp.Save((Resolve-Path -LiteralPath (Split-Path $Out)).Path + '\' + (Split-Path $Out -Leaf), [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "saved $Out ($w x $h)"
} finally {
    if (-not $p.HasExited) { $p.CloseMainWindow() | Out-Null; Start-Sleep 1; if (-not $p.HasExited) { $p.Kill() } }
}
