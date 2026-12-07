param([string]$OutputDirectory = (Join-Path $PSScriptRoot '..\artifacts\native-arm64'))
$ErrorActionPreference = 'Stop'
$sourceUrl = 'https://github.com/webmproject/libwebp/archive/refs/tags/v1.6.0.zip'
$sourceSha256 = '7a89bb7a6a0c30b5c0f521c2673635381b4e7c916585f4a1f702d3b47f15d5e5'
$stage = Join-Path ([IO.Path]::GetTempPath()) ('pcl-libwebp-arm64-' + [Guid]::NewGuid().ToString('N'))
$archive = Join-Path $stage 'libwebp-v1.6.0.zip'
$sourceRoot = Join-Path $stage 'source'
$buildRoot = Join-Path $stage 'build'
New-Item -ItemType Directory -Path $stage -Force | Out-Null
Invoke-WebRequest -Uri $sourceUrl -OutFile $archive -UseBasicParsing -TimeoutSec 120
$actual = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
if ($actual -ne $sourceSha256) { throw "libwebp source checksum mismatch: $actual" }
Expand-Archive -LiteralPath $archive -DestinationPath $sourceRoot -Force
$source = Get-ChildItem -LiteralPath $sourceRoot -Directory | Select-Object -First 1 -ExpandProperty FullName
$cmake = (Get-Command cmake.exe -ErrorAction Stop).Source
& $cmake -S $source -B $buildRoot -A ARM64 `
  -DCMAKE_BUILD_TYPE=Release `
  -DCMAKE_POLICY_DEFAULT_CMP0091=NEW `
  -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded `
  -DBUILD_SHARED_LIBS=ON `
  -DWEBP_LINK_STATIC=ON `
  -DWEBP_ENABLE_SIMD=ON `
  -DWEBP_BUILD_ANIM_UTILS=OFF `
  -DWEBP_BUILD_CWEBP=OFF `
  -DWEBP_BUILD_DWEBP=OFF `
  -DWEBP_BUILD_GIF2WEBP=OFF `
  -DWEBP_BUILD_IMG2WEBP=OFF `
  -DWEBP_BUILD_VWEBP=OFF `
  -DWEBP_BUILD_WEBPINFO=OFF `
  -DWEBP_BUILD_LIBWEBPMUX=OFF `
  -DWEBP_BUILD_WEBPMUX=OFF `
  -DWEBP_BUILD_EXTRAS=OFF `
  -DWEBP_BUILD_WEBP_JS=OFF `
  -DWEBP_BUILD_FUZZTEST=OFF `
  -DWEBP_USE_THREAD=OFF
if ($LASTEXITCODE -ne 0) { throw 'libwebp ARM64 configuration failed.' }
& $cmake --build $buildRoot --config Release --target webp --parallel
if ($LASTEXITCODE -ne 0) { throw 'libwebp ARM64 build failed.' }
$webp = Get-ChildItem -LiteralPath $buildRoot -Recurse -File -Filter 'libwebp.dll' | Select-Object -First 1
$sharpyuv = Get-ChildItem -LiteralPath $buildRoot -Recurse -File -Filter 'libsharpyuv.dll' | Select-Object -First 1
if (-not $webp -or -not $sharpyuv) { throw 'Expected libwebp.dll and libsharpyuv.dll outputs were not produced.' }
function Get-PeMachine([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try {
        $reader = [IO.BinaryReader]::new($stream)
        $stream.Position = 0x3c
        $peOffset = $reader.ReadInt32()
        $stream.Position = $peOffset
        if ($reader.ReadUInt32() -ne 0x00004550) { throw "Invalid PE image: $Path" }
        return $reader.ReadUInt16()
    } finally { $stream.Dispose() }
}
foreach ($dll in @($webp,$sharpyuv)) {
    $machine = Get-PeMachine $dll.FullName
    if ($machine -ne 0xAA64) { throw "Expected ARM64 PE file: $($dll.Name) machine=0x$('{0:X4}' -f $machine)" }
}
$output = [IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $output -Force | Out-Null
Copy-Item -LiteralPath $webp.FullName -Destination (Join-Path $output 'libwebp.dll') -Force
Copy-Item -LiteralPath $sharpyuv.FullName -Destination (Join-Path $output 'libsharpyuv.dll') -Force
Copy-Item -LiteralPath (Join-Path $source 'COPYING') -Destination (Join-Path $output 'libwebp-COPYING.txt') -Force
Copy-Item -LiteralPath (Join-Path $source 'PATENTS') -Destination (Join-Path $output 'libwebp-PATENTS.txt') -Force
Copy-Item -LiteralPath $archive -Destination (Join-Path $output 'libwebp-source-v1.6.0.zip') -Force
Write-Output "Built libwebp v1.6.0 for ARM64: $output"
