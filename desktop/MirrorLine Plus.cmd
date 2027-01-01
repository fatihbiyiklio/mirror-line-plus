@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "runtime\bin\javaw.exe" goto missing
if not exist "app\MirrorLinePlus.jar" goto missing
rem Create a local shortcut for the opt-in "Start with Windows" setting.
powershell.exe -NoProfile -NonInteractive -Command "$root=(Get-Location).Path; $shell=New-Object -ComObject WScript.Shell; $link=$shell.CreateShortcut((Join-Path $root 'MirrorLine Plus.lnk')); $link.TargetPath=Join-Path $root 'runtime\bin\javaw.exe'; $link.Arguments='-jar app\MirrorLinePlus.jar'; $link.WorkingDirectory=$root; $link.IconLocation=(Join-Path $root 'app\mirrorline.ico')+',0'; $link.Save()"
start "" "runtime\bin\javaw.exe" -jar "app\MirrorLinePlus.jar"
popd
exit /b 0
:missing
echo Extract the complete ZIP before starting MirrorLine Plus.
pause
popd
exit /b 1
