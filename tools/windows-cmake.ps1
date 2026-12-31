$build_dir = 'build'
if (!(Test-Path -Path $build_dir)) {
  New-Item -ItemType directory -Path $build_dir
}
cd $build_dir

# CMake picks the newest installed Visual Studio. Build x64 unless the caller
# chooses an architecture or a generator.
$defaults = @()
if (!($args | Where-Object { "$_" -cmatch '^-[AG]' })) {
  $defaults = @('-A', 'x64')
}

cmake @defaults @args ..
if ($LASTEXITCODE -eq 0) {
  cmake --build . --config Release
}
$status = $LASTEXITCODE

cd ..
exit $status
