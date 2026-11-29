# Verifies install.ps1 links every skill into ~\.claude\skills and ~\.agents\skills, and into
# ~\.omp\agent\skills only when ~\.omp exists.
# Runs install.ps1 only against throwaway home directories.
# Usage: powershell -ExecutionPolicy Bypass -File tests\install\test-install.ps1
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$installer = Join-Path $repo 'install.ps1'
$skill = 'ask-chatgpt'
$work = Join-Path ([IO.Path]::GetTempPath()) ("skills-install-" + [guid]::NewGuid())
function Fail($msg) { Write-Output "FAIL: $msg"; exit 1 }
function Run-Install($homeDir) {
  $ErrorActionPreference = 'Continue'  # the installer reports conflicts on stderr
  & powershell -NoProfile -ExecutionPolicy Bypass -File $installer -HomeDir $homeDir 2>&1 | ForEach-Object { "$_" }
}
$skills = Get-ChildItem -Directory (Join-Path $repo 'skills')
try {
  # 1. Fresh home: every skill is a junction to the repo in both roots.
  $home1 = Join-Path $work 'home1'
  New-Item -ItemType Directory -Force (Join-Path $home1 '.omp') | Out-Null
  Run-Install $home1 | Out-Null
  foreach ($s in $skills) {
    foreach ($root in '.claude\skills', '.agents\skills', '.omp\agent\skills') {
      $link = Get-Item -Force (Join-Path $home1 "$root\$($s.Name)")
      if (-not $link.LinkType) { Fail "$($link.FullName) is not a link" }
      if ((@($link.Target)[0]).TrimEnd('\') -ne $s.FullName.TrimEnd('\')) { Fail "$($link.FullName) does not point to $($s.FullName)" }
      if (-not (Test-Path (Join-Path $link.FullName 'SKILL.md'))) { Fail "$($link.FullName)\SKILL.md not reachable" }
    }
  }
  # 2. Re-run: existing links are reported as updated in both roots.
  $out2 = Run-Install $home1
  foreach ($root in '~\.claude\skills', '~\.agents\skills', '~\.omp\agent\skills') {
    if ($out2 -notcontains "updated  $root\$skill") { Fail "re-run did not report 'updated  $root\$skill'" }
  }
  # 3. Conflict: a real folder is reported and left untouched; other skills still link.
  $home2 = Join-Path $work 'home2'
  $conflict = Join-Path $home2 ".agents\skills\$skill"
  New-Item -ItemType Directory -Force $conflict | Out-Null
  Set-Content (Join-Path $conflict 'marker.txt') 'keep'
  $out3 = Run-Install $home2
  if (-not ($out3 -match [regex]::Escape("conflict ~\.agents\skills\$skill"))) { Fail "conflict not reported" }
  $c = Get-Item -Force $conflict
  if ($c.LinkType) { Fail "conflicting real folder was replaced" }
  if ((Get-Content (Join-Path $conflict 'marker.txt')) -ne 'keep') { Fail "conflicting folder contents changed" }
  if (-not (Get-Item -Force (Join-Path $home2 ".claude\skills\$skill")).LinkType) { Fail "$skill not linked into ~\.claude\skills after a conflict" }
  if (Test-Path (Join-Path $home2 '.omp')) { Fail "~\.omp was created on a machine without OMP" }
  Write-Output 'PASS'
} finally {
  # remove junctions first so deleting the temp tree never touches the repo
  Get-ChildItem -Recurse -Force $work -ErrorAction SilentlyContinue | Where-Object { $_.LinkType } |
    ForEach-Object { [System.IO.Directory]::Delete($_.FullName) }
  Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}
