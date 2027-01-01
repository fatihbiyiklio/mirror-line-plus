[CmdletBinding()]
param(
    [string]$Jdk = $env:JAVA_HOME,
    [switch]$Package
)
$ErrorActionPreference = 'Stop'
if (!$Jdk -or !(Test-Path -LiteralPath "$Jdk\bin\javac.exe")) {
    throw 'Set JAVA_HOME or pass -Jdk with a Windows x64 JDK 17 directory.'
}
$root = Split-Path $PSScriptRoot -Parent
$android = Join-Path $root 'android\app'
$version = (Select-String -Path "$root\pubspec.yaml" -Pattern '^version: ([0-9.]+)\+').Matches[0].Groups[1].Value
$build = Join-Path $PSScriptRoot ("build\" + [Guid]::NewGuid().ToString('N'))
$portable = Join-Path $build 'MirrorLine-Plus'
$app = Join-Path $portable 'app'
$classes = Join-Path $build 'classes'
$tests = Join-Path $build 'checks'
$src = 'io\github\yildizib\mirrorline\voice'
New-Item -ItemType Directory -Path $app,$classes,$tests -Force | Out-Null
$gson = 'gson-2.13.1.jar'
$bc = 'bcprov-jdk18on-1.84.jar'
Copy-Item -LiteralPath "$PSScriptRoot\$gson","$android\libs\$bc" -Destination $app
$files = (Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.java').FullName
& "$Jdk\bin\javac.exe" -encoding UTF-8 --release 17 -cp "$app\$gson;$app\$bc" -d $classes @files "$android\src\main\java\$src\Pairing.java"
if ($LASTEXITCODE) { throw 'Windows compilation failed' }
@(
    'Main-Class: mirrorline.MirrorLine'
    "Class-Path: $gson $bc"
    "Implementation-Version: $version"
    ''
) | Set-Content -LiteralPath "$build\manifest.mf" -Encoding ASCII
& "$Jdk\bin\jar.exe" --create --file "$app\MirrorLinePlus.jar" --manifest "$build\manifest.mf" -C $classes . -C $PSScriptRoot twemoji.zip
if ($LASTEXITCODE) { throw 'JAR packaging failed' }
Push-Location $tests
try {
    & "$Jdk\bin\javac.exe" -encoding UTF-8 --release 17 -d . "$android\src\main\java\$src\Pcm.java" "$android\src\test\java\$src\PcmTest.java"
    if ($LASTEXITCODE) { throw 'PCM test compilation failed' }
    & "$Jdk\bin\java.exe" io.github.yildizib.mirrorline.voice.PcmTest
    if ($LASTEXITCODE) { throw 'PCM test failed' }
    & "$Jdk\bin\java.exe" -jar "$app\MirrorLinePlus.jar" --check
    if ($LASTEXITCODE) { throw 'Windows checks failed' }
} finally {
    Pop-Location
}
Write-Output "Tested app: $app"
if (!$Package) { return }
$release = Get-Content -LiteralPath "$Jdk\release" -Raw
if ($release -notmatch 'JAVA_VERSION="17\.' -or $release -notmatch 'OS_ARCH="(x86_64|amd64)"') {
    throw 'Use a Windows x64 JDK 17 to build the portable ZIP.'
}
$runtime = Join-Path $portable 'runtime'
New-Item -ItemType Directory -Path $runtime | Out-Null
foreach ($entry in 'bin','conf','legal','lib','release','DISCLAIMER','readme.txt','LICENSE','NOTICE') {
    if (Test-Path -LiteralPath "$Jdk\$entry") {
        Copy-Item -LiteralPath "$Jdk\$entry" -Destination $runtime -Recurse
    }
}
Copy-Item -LiteralPath "$PSScriptRoot\mirrorline.ico" -Destination $app
Copy-Item -LiteralPath "$PSScriptRoot\MirrorLine Plus.cmd","$PSScriptRoot\NOTICE.txt","$PSScriptRoot\Twemoji-LICENSE.txt","$root\LICENSE","$root\NOTICE" -Destination $portable
$dest = Join-Path $PSScriptRoot 'dist'
New-Item -ItemType Directory -Path $dest -Force | Out-Null
$zip = Join-Path $dest "MirrorLine-Plus-$version-windows-x64.zip"
if (Test-Path -LiteralPath $zip) { throw "Archive already exists: $zip" }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($portable,$zip,[IO.Compression.CompressionLevel]::Optimal,$true)
Get-FileHash -LiteralPath $zip -Algorithm SHA256 | Format-List Hash,Path
