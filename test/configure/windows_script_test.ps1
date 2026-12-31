# Runs tools/windows-cmake.ps1 with a stand-in for cmake and checks the
# arguments the script passes to it.
$ErrorActionPreference = 'Stop'

$script = Join-Path $PSScriptRoot '../../tools/windows-cmake.ps1'
$work = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid())
New-Item -ItemType Directory -Path $work | Out-Null
$calls = New-Object System.Collections.ArrayList

function cmake {
  [void]$calls.Add(($args -join ' '))
  $global:LASTEXITCODE = 0
}

function Assert-Configure($expected, $options) {
  $calls.Clear()
  # the script ends with "exit", which only leaves a script called with "&"
  & $script @options | Out-Null
  if ($calls[0] -cne $expected) {
    throw "expected 'cmake $expected' but ran 'cmake $($calls[0])'"
  }
  if ($calls[1] -cne '--build . --config Release') {
    throw "expected a release build but ran 'cmake $($calls[1])'"
  }
}

Push-Location $work
try {
  # 40/SPEC-FR12-P2: without a generator CMake takes the newest Visual Studio
  Assert-Configure '-A x64 ..' @()
  # 40/SPEC-FR12-P2
  Assert-Configure '-A x64 -DLIBJ_USE_XML=ON ..' @('-DLIBJ_USE_XML=ON')
  # 40/SPEC-FR12-P2
  Assert-Configure '-A Win32 ..' @('-A', 'Win32')

  # 40/SPEC-FR12-N1
  if (Select-String -Path $script -Pattern 'Visual Studio 11') {
    throw 'the script selects Visual Studio 11'
  }
  Write-Host 'windows-cmake.ps1: OK'
} finally {
  Pop-Location
  Remove-Item -Recurse -Force $work
}
