# Windows UI Automation helper for chatgpt.py (the Windows counterpart of axchat.swift).
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File uiachat.ps1 <in.json> <out.json>
# The input file holds one JSON object {"op": ..., ...}; the result is written to
# the output file as UTF-8 JSON. Keep this file ASCII: UI labels arrive in the input.
#
# ops:
#   windows   {procs:[names]}          -> {windows:[{hwnd,pid,proc,title,x,y,w,h,minimized}]}
#   dump      {hwnd}                   -> {nodes:[[depth,type,localType,name,value,class,toggle,enabled,focused]]}
#   set_text  {hwnd,text}              -> {ok}  write the chat composer (ProseMirror) through ValuePattern
#   invoke    {hwnd,names,which}       -> {ok,name} press the first|last button whose name is in names
#   expand    {hwnd,names}             -> {ok}  open a pop-up button (ExpandCollapsePattern)
#   key       {hwnd,vk}                -> {ok}  post a key press to the window (no foreground needed)
#   foreground {}                      -> {hwnd}
#   activate  {hwnd}                   -> {ok}  bring a window forward (restores it if minimized)
#   close     {hwnd}                   -> {ok}  ask a window to close (WM_CLOSE)
param([string]$InFile, [string]$OutFile)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Web.Extensions
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class UiaW32 {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte sc, uint fl, UIntPtr ex);
}
"@

$ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
$ser.MaxJsonLength = [int]::MaxValue
$cfg = $ser.DeserializeObject([IO.File]::ReadAllText($InFile, [Text.Encoding]::UTF8))
$AE = [System.Windows.Automation.AutomationElement]
$CT = [System.Windows.Automation.ControlType]
$Scope = [System.Windows.Automation.TreeScope]

function Write-Result($obj) {
  [IO.File]::WriteAllText($OutFile, $ser.Serialize($obj), (New-Object Text.UTF8Encoding($false)))
}

function Get-Root([long]$hwnd) {
  try { return $AE::FromHandle([IntPtr]$hwnd) } catch { throw "window $hwnd not found" }
}

function Find-All($root, $controlType) {
  $cond = New-Object System.Windows.Automation.PropertyCondition($AE::ControlTypeProperty, $controlType)
  return $root.FindAll($Scope::Descendants, $cond)
}

function Find-Composer($root) {
  foreach ($e in (Find-All $root $CT::Edit)) {
    $c = $e.Current
    if ($c.ClassName -match 'ProseMirror' -or $c.AutomationId -eq 'prompt-textarea') { return $e }
  }
  return $null
}

function Find-Buttons($root, $names) {
  $hits = @()
  foreach ($e in (Find-All $root $CT::Button)) {
    if ($names -contains $e.Current.Name) { $hits += $e }
  }
  return $hits
}

# The composer's own buttons (attach, model picker, send/stop/voice), found by
# position when the UI language has no known labels: the buttons of the nearest
# ancestor of the message box that holds at least two. (LocalizedControlType is
# translated by browsers, so "form" cannot be matched by name.)
function Find-FormButtons($root) {
  $e = Find-Composer $root
  $walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
  for ($i = 0; $e -and $i -lt 8; $i++) {
    $e = $walker.GetParent($e)
    if (-not $e) { break }
    $btns = @(Find-All $e $CT::Button)
    if ($btns.Count -ge 2) { return $btns }
  }
  return @()
}

function Press($e) {
  foreach ($p in @([System.Windows.Automation.InvokePattern]::Pattern,
                   [System.Windows.Automation.TogglePattern]::Pattern,
                   [System.Windows.Automation.ExpandCollapsePattern]::Pattern)) {
    $pat = $null
    if ($e.TryGetCurrentPattern($p, [ref]$pat)) {
      if ($pat -is [System.Windows.Automation.InvokePattern]) { $pat.Invoke() }
      elseif ($pat -is [System.Windows.Automation.TogglePattern]) { $pat.Toggle() }
      else { $pat.Expand() }
      return $true
    }
  }
  return $false
}

function Set-Front([IntPtr]$h) {
  # A zero key event makes this process the last input source, which lifts
  # Windows' foreground lock without pressing any real key.
  [UiaW32]::keybd_event(0, 0, 0, [UIntPtr]::Zero)
  [UiaW32]::keybd_event(0, 0, 2, [UIntPtr]::Zero)
  return [UiaW32]::SetForegroundWindow($h)
}

# Chromium activates its window when a control is pressed through UIA. Give the
# foreground back to whatever the user had in front, unless the caller keeps it.
function Restore-Front([IntPtr]$before) {
  if ($cfg['keep_front'] -or $before -eq [IntPtr]::Zero) { return }
  for ($i = 0; $i -lt 6; $i++) {
    Start-Sleep -Milliseconds 100
    $now = [UiaW32]::GetForegroundWindow()
    if ($now -ne $before) { [void](Set-Front $before); return }
  }
}

$op = $cfg['op']
$front = [UiaW32]::GetForegroundWindow()
$hwndArg = [long]0
if ($cfg.ContainsKey('hwnd')) { $hwndArg = [long]$cfg['hwnd'] }
if ($front -eq [IntPtr]$hwndArg) { $front = [IntPtr]::Zero }  # already in front: nothing to restore
try {
  switch ($op) {
    'windows' {
      $pids = @{}
      foreach ($n in $cfg['procs']) {
        foreach ($p in (Get-Process -Name $n -ErrorAction SilentlyContinue)) { $pids[[int]$p.Id] = $p.ProcessName }
      }
      $out = @()
      # every top-level window this process can see; 0 means a sandboxed or
      # non-interactive session that cannot reach the user's desktop at all
      $wins = $AE::RootElement.FindAll($Scope::Children, [System.Windows.Automation.Condition]::TrueCondition)
      $visible = $wins.Count
      if ($pids.Count) {
        foreach ($w in $wins) {
          $c = $w.Current
          if (-not $pids.ContainsKey([int]$c.ProcessId)) { continue }
          if ($c.ControlType -ne $CT::Window) { continue }
          $r = $c.BoundingRectangle
          $h = [long]$c.NativeWindowHandle
          $out += ,@{ hwnd = $h; pid = [int]$c.ProcessId; proc = $pids[[int]$c.ProcessId]; title = $c.Name;
                      x = [int]$r.X; y = [int]$r.Y; w = [int]$r.Width; h = [int]$r.Height;
                      minimized = [UiaW32]::IsIconic([IntPtr]$h) }
        }
      }
      Write-Result @{ ok = $true; windows = $out; desktop_windows = $visible }
    }
    'dump' {
      $cr = New-Object System.Windows.Automation.CacheRequest
      $cr.TreeScope = $Scope::Subtree
      $cr.TreeFilter = [System.Windows.Automation.Automation]::RawViewCondition
      foreach ($p in @($AE::ControlTypeProperty, $AE::NameProperty, $AE::LocalizedControlTypeProperty,
                       $AE::ClassNameProperty, $AE::IsEnabledProperty, $AE::HasKeyboardFocusProperty,
                       [System.Windows.Automation.ValuePattern]::ValueProperty,
                       [System.Windows.Automation.TogglePattern]::ToggleStateProperty)) {
        $cr.Add([System.Windows.Automation.AutomationProperty]$p)
      }
      $act = $cr.Activate()
      try { $root = (Get-Root $cfg['hwnd']).GetUpdatedCache($cr) } finally { $act.Dispose() }
      $nodes = New-Object System.Collections.ArrayList
      $stack = New-Object System.Collections.Stack
      $stack.Push(@($root, 0))
      $limit = 60000
      while ($stack.Count -and $nodes.Count -lt $limit) {
        $item = $stack.Pop(); $e = $item[0]; $d = $item[1]
        $c = $e.Cached
        $v = $e.GetCachedPropertyValue([System.Windows.Automation.ValuePattern]::ValueProperty)
        if ($v -isnot [string]) { $v = '' }
        $t = $e.GetCachedPropertyValue([System.Windows.Automation.TogglePattern]::ToggleStateProperty)
        $t = if ($t -is [System.Windows.Automation.ToggleState]) { [string]$t } else { '' }
        $row = New-Object 'object[]' 9
        $row[0] = [int]$d; $row[1] = [string]$c.ControlType.ProgrammaticName.Replace('ControlType.', '')
        $row[2] = [string]$c.LocalizedControlType; $row[3] = [string]$c.Name; $row[4] = [string]$v
        $row[5] = [string]$c.ClassName; $row[6] = [string]$t; $row[7] = [bool]$c.IsEnabled
        $row[8] = [bool]$c.HasKeyboardFocus
        [void]$nodes.Add($row)
        $kids = $e.CachedChildren
        for ($i = $kids.Count - 1; $i -ge 0; $i--) { $stack.Push(@($kids[$i], ($d + 1))) }
      }
      Write-Result @{ ok = $true; nodes = $nodes.ToArray(); truncated = ($nodes.Count -ge $limit) }
    }
    'set_text' {
      $e = Find-Composer (Get-Root $cfg['hwnd'])
      if (-not $e) { Write-Result @{ ok = $false; error = 'composer not found' }; break }
      $e.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue([string]$cfg['text'])
      Restore-Front $front
      Write-Result @{ ok = $true }
    }
    'invoke' {
      $root = Get-Root $cfg['hwnd']
      $hits = @(Find-Buttons $root $cfg['names'])
      if (-not $hits.Count -and $cfg['form_last']) {
        # the send button: the last button of the composer's form
        $fb = @(Find-FormButtons $root)
        if ($fb.Count) { $hits = @($fb[-1]) }
      }
      if (-not $hits.Count) { Write-Result @{ ok = $false; error = 'button not found' }; break }
      $e = if ($cfg['which'] -eq 'last') { $hits[-1] } else { $hits[0] }
      $name = $e.Current.Name
      $ok = Press $e
      Restore-Front $front
      Write-Result @{ ok = $ok; name = $name }
    }
    'expand' {
      $root = Get-Root $cfg['hwnd']
      $hits = @(Find-Buttons $root $cfg['names'])
      if (-not $hits.Count -and $cfg['form_menu']) {
        # the model picker: the last button of the composer's form that opens a menu
        $menus = @(Find-FormButtons $root | Where-Object {
          $p = $null; $_.TryGetCurrentPattern([System.Windows.Automation.ExpandCollapsePattern]::Pattern, [ref]$p) })
        if ($menus.Count) { $hits = @($menus[-1]) }
      }
      if (-not $hits.Count) { Write-Result @{ ok = $false; error = 'button not found' }; break }
      $pat = $null
      if ($hits[0].TryGetCurrentPattern([System.Windows.Automation.ExpandCollapsePattern]::Pattern, [ref]$pat)) {
        try { $pat.Expand(); Write-Result @{ ok = $true } }
        catch {
          # Chromium sometimes rejects Expand on a page that has just changed;
          # a plain press opens the same menu.
          $inv = $null
          if ($hits[0].TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$inv)) {
            $inv.Invoke(); Write-Result @{ ok = $true; via = 'invoke' }
          } else { Write-Result @{ ok = $false; error = $_.Exception.Message } }
        }
      } else { Write-Result @{ ok = (Press $hits[0]) } }
    }
    'key' {
      $h = [IntPtr][long]$cfg['hwnd']; $vk = [IntPtr][int]$cfg['vk']
      [void][UiaW32]::PostMessage($h, 0x100, $vk, [IntPtr]1)
      Start-Sleep -Milliseconds 40
      [void][UiaW32]::PostMessage($h, 0x101, $vk, [IntPtr]0xC0000001)
      Write-Result @{ ok = $true }
    }
    'foreground' {
      Write-Result @{ ok = $true; hwnd = [long][UiaW32]::GetForegroundWindow() }
    }
    'activate' {
      $h = [IntPtr][long]$cfg['hwnd']
      if ([UiaW32]::IsIconic($h)) { [void][UiaW32]::ShowWindow($h, 9) }  # SW_RESTORE
      Write-Result @{ ok = (Set-Front $h) }
    }
    'close' {
      [void][UiaW32]::PostMessage([IntPtr][long]$cfg['hwnd'], 0x10, [IntPtr]::Zero, [IntPtr]::Zero)
      Write-Result @{ ok = $true }
    }
    default { Write-Result @{ ok = $false; error = "unknown op $op" } }
  }
} catch {
  Write-Result @{ ok = $false; error = $_.Exception.Message }
}
