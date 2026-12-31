$build_dir = 'build'
if (!(Test-Path -Path $build_dir)) {
  New-Item -ItemType directory -Path $build_dir
}
cd $build_dir

# CMake picks the newest installed Visual Studio. Build x64 unless the caller
# chooses an architecture or a generator, as an argument or in the environment.
# A generator from the environment may build a single configuration, which
# ignores --config, so name the release build for it too.
$defaults = @()
if (!($args | Where-Object { "$_" -cmatch '^-[AG]' })) {
  if ($env:CMAKE_GENERATOR) {
    $defaults = @('-DCMAKE_BUILD_TYPE=Release')
  } elseif (!$env:CMAKE_GENERATOR_PLATFORM) {
    $defaults = @('-A', 'x64')
  }
}

cmake @defaults @args ..
if ($LASTEXITCODE -eq 0) {
  cmake --build . --config Release
}
$status = $LASTEXITCODE

cd ..
exit $status
