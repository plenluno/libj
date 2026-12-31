# Runs tools/windows-cmake.ps1 with a stand-in for cmake and checks the
# arguments the script passes to it.
$ErrorActionPreference = 'Stop'

$script = Join-Path $PSScriptRoot '../windows-cmake.ps1'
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

# the expectations below must not depend on the environment of the caller
$saved = @{}
foreach ($name in 'CMAKE_GENERATOR', 'CMAKE_GENERATOR_PLATFORM',
    'CMAKE_BUILD_TYPE') {
  $saved[$name] = [Environment]::GetEnvironmentVariable($name)
  [Environment]::SetEnvironmentVariable($name, $null)
}

Push-Location $work
try {
  # 40/SPEC-FR12-P2: without a generator CMake takes the newest Visual Studio
  Assert-Configure '-A x64 ..' @()
  # 40/SPEC-FR12-P2
  Assert-Configure '-A x64 -DLIBJ_USE_XML=ON ..' @('-DLIBJ_USE_XML=ON')
  # 40/SPEC-FR12-P2
  Assert-Configure '-A Win32 ..' @('-A', 'Win32')

  # 40/SPEC-FR12-P2: a generator or a platform in the environment is a choice
  $env:CMAKE_GENERATOR = 'Ninja'
  Assert-Configure '-DCMAKE_BUILD_TYPE=Release ..' @()
  $env:CMAKE_GENERATOR = $null
  $env:CMAKE_GENERATOR_PLATFORM = 'Win32'
  Assert-Configure '..' @()
  $env:CMAKE_GENERATOR_PLATFORM = $null

  # a platform or a generator given as an argument is a choice too
  Assert-Configure '-DCMAKE_GENERATOR_PLATFORM=Win32 ..' `
    @('-DCMAKE_GENERATOR_PLATFORM=Win32')
  Assert-Configure '-DCMAKE_BUILD_TYPE=Release -G Ninja ..' @('-G', 'Ninja')
  Assert-Configure '-G Ninja -DCMAKE_BUILD_TYPE=Debug ..' `
    @('-G', 'Ninja', '-DCMAKE_BUILD_TYPE=Debug')

  # an earlier run has cached its platform
  New-Item -ItemType File -Path (Join-Path 'build' 'CMakeCache.txt') | Out-Null
  Assert-Configure '..' @()

  # 40/SPEC-FR12-N1
  if (Select-String -Path $script -Pattern 'Visual Studio 11') {
    throw 'the script selects Visual Studio 11'
  }
  Write-Host 'windows-cmake.ps1: OK'
} finally {
  Pop-Location
  foreach ($name in $saved.Keys) {
    [Environment]::SetEnvironmentVariable($name, $saved[$name])
  }
  Remove-Item -Recurse -Force $work
}
