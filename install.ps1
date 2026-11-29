# Windows twin of install.sh: link every skill in .\skills into ~\.claude\skills and
# ~\.agents\skills, and into ~\.omp\agent\skills when OMP is installed (~\.omp exists).
# The repo stays the source of truth. Uses directory junctions, which
# need neither admin rights nor Developer Mode.
# Usage: powershell -ExecutionPolicy Bypass -File install.ps1 [-HomeDir <path>]
param([string]$HomeDir = $HOME)
$ErrorActionPreference = 'Stop'

$repo = $PSScriptRoot
$roots = @('.claude\skills', '.agents\skills')
if (Test-Path -LiteralPath (Join-Path $HomeDir '.omp') -PathType Container) { $roots += '.omp\agent\skills' }
foreach ($root in $roots) {
  $dest = Join-Path $HomeDir $root
  New-Item -ItemType Directory -Force -Path $dest | Out-Null

  foreach ($dir in Get-ChildItem -Directory (Join-Path $repo 'skills')) {
    $name = $dir.Name
    $target = Join-Path $dest $name
    $label = "~\$root\$name"
    $item = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType) {
      # an existing junction or symlink: point it at this repo again
      [System.IO.Directory]::Delete($target)
      New-Item -ItemType Junction -Path $target -Target $dir.FullName | Out-Null
      Write-Output "updated  $label"
    } elseif ($item) {
      [Console]::Error.WriteLine("conflict ${label}: $target is a real folder; move it away, then re-run")
    } else {
      New-Item -ItemType Junction -Path $target -Target $dir.FullName | Out-Null
      Write-Output "linked   $label"
    }
  }
}
