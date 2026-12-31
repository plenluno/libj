$build_dir = 'build'
if (!(Test-Path -Path $build_dir)) {
  New-Item -ItemType directory -Path $build_dir
}
cd $build_dir

# CMake picks the newest installed Visual Studio. Build x64 unless the caller
# chooses an architecture or a generator, as an argument or in the environment,
# or an earlier run already cached one. A generator of the caller's choice may
# build a single configuration, which ignores --config, so name the release
# build for it too, unless the caller names a build type.
$generator = $env:CMAKE_GENERATOR -or
  ($args | Where-Object { "$_" -cmatch '^-G' })
$platform = $env:CMAKE_GENERATOR_PLATFORM -or
  ($args | Where-Object { "$_" -cmatch '^-A|CMAKE_GENERATOR_PLATFORM' })
$build_type = $env:CMAKE_BUILD_TYPE -or
  ($args | Where-Object { "$_" -cmatch 'CMAKE_BUILD_TYPE' })
$defaults = @()
if ($generator) {
  if (!$build_type) {
    $defaults = @('-DCMAKE_BUILD_TYPE=Release')
  }
} elseif (!$platform -and !(Test-Path -Path 'CMakeCache.txt')) {
  $defaults = @('-A', 'x64')
}

cmake @defaults @args ..
if ($LASTEXITCODE -eq 0) {
  cmake --build . --config Release
}
$status = $LASTEXITCODE

cd ..
exit $status
