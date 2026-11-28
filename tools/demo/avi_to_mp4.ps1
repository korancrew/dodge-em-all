# Mengubah video hasil Movie Maker Godot (AVI MJPEG + PCM) menjadi MP4 (H.264 + AAC)
# memakai Media Foundation bawaan Windows, jadi tidak perlu ffmpeg. File AVI tidak diubah.
#
# Pemakaian (dari folder project, Windows PowerShell 5.1):
#   powershell -ExecutionPolicy Bypass -File tools\demo\avi_to_mp4.ps1
#   powershell -ExecutionPolicy Bypass -File tools\demo\avi_to_mp4.ps1 -InPath release\demo.avi -OutPath release\demo.mp4
#
# Bawaan: release\demo.avi -> release\demo.mp4 (MP4 yang sudah ada ditimpa).
param(
    [string]$InPath = "release\demo.avi",
    [string]$OutPath = "",
    [int]$Width = 480,
    [int]$Height = 720,
    [int]$Fps = 30,
    [int]$Bitrate = 4000000
)

$ErrorActionPreference = "Stop"
$InPath = (Resolve-Path $InPath).Path  # API WinRT butuh path absolut
if ($OutPath -eq "") {
    $OutPath = [IO.Path]::ChangeExtension($InPath, ".mp4")
}
$OutPath = [IO.Path]::GetFullPath($OutPath)

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder, Windows.Media.Transcoding, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media.MediaProperties, ContentType = WindowsRuntime]

# Operasi WinRT bersifat async; diubah ke Task .NET supaya bisa ditunggu dari PowerShell.
$asTaskOperation = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$asTaskProgress = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' })[0]

function Await($op, [Type]$resultType) {
    $task = $asTaskOperation.MakeGenericMethod($resultType).Invoke($null, @($op))
    $task.Wait(-1) | Out-Null
    $task.Result
}

$inFile = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($InPath)) ([Windows.Storage.StorageFile])
$outDir = Await ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync((Split-Path $OutPath))) ([Windows.Storage.StorageFolder])
$outFile = Await ($outDir.CreateFileAsync((Split-Path $OutPath -Leaf), [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])

$profile = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp4([Windows.Media.MediaProperties.VideoEncodingQuality]::HD720p)
$profile.Video.Width = $Width
$profile.Video.Height = $Height
$profile.Video.Bitrate = $Bitrate
$profile.Video.FrameRate.Numerator = $Fps
$profile.Video.FrameRate.Denominator = 1

$transcoder = New-Object Windows.Media.Transcoding.MediaTranscoder
$transcoder.HardwareAccelerationEnabled = $true
$prep = Await ($transcoder.PrepareFileTranscodeAsync($inFile, $outFile, $profile)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
if (-not $prep.CanTranscode) {
    throw "Tidak bisa transcode: $($prep.FailureReason)"
}

Write-Host "Mengonversi $InPath ..."
$task = $asTaskProgress.MakeGenericMethod([double]).Invoke($null, @($prep.TranscodeAsync()))
$task.Wait(-1) | Out-Null
Write-Host "Selesai: $OutPath"
