@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul
title ScryptDock - ModSlugs GUI

powershell -NoProfile -STA -ExecutionPolicy Bypass -Command "[System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms') | Out-Null; [System.Windows.Forms.Application]::EnableVisualStyles(); $host.UI.RawUI.WindowTitle='ScryptDock - ModSlugs'; $folder=[System.Windows.Forms.FolderBrowserDialog]::new(); $folder.Description='Select the folder containing Minecraft mod jars'; $folder.ShowNewFolderButton=$false; if($folder.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK){ [Environment]::SetEnvironmentVariable('MODSLUGS_FOLDER',$folder.SelectedPath,'Process') }"

if not defined MODSLUGS_FOLDER (
    echo Cancelled - no folder selected.
    pause
    exit /b 0
)

cd /d "%MODSLUGS_FOLDER%" || (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "[System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms') | Out-Null; [System.Windows.Forms.MessageBox]::Show('The selected folder could not be opened.','ModSlugs',[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Error)"
    exit /b 1
)

echo.
echo  ScryptDock / ModSlugs
echo  ========================================
echo  Folder: %MODSLUGS_FOLDER%
echo.

set "TEMP_OUTPUT=%TEMP%\scryptdock_modslugs_%RANDOM%.txt"

powershell -NoProfile -ExecutionPolicy Bypass -Command "^
$jars = @(Get-ChildItem -LiteralPath $env:MODSLUGS_FOLDER -File -Filter '*.jar'); ^
if($jars.Count -eq 0){ ^
  [System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms') | Out-Null; ^
  [System.Windows.Forms.MessageBox]::Show('No .jar files were found in the selected folder.','ModSlugs',[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null; ^
  exit 2 ^
}; ^
try{ ^
  $hashToName = @{}; ^
  foreach($file in $jars){ ^
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA1).Hash.ToLowerInvariant(); ^
    $hashToName[$hash] = $file.Name ^
  }; ^
  $body = @{ hashes=@($hashToName.Keys); algorithm='sha1' } | ConvertTo-Json -Compress; ^
  $lookup = Invoke-RestMethod -Uri 'https://api.modrinth.com/v2/version_files' -Method Post -ContentType 'application/json' -Body $body -ErrorAction Stop; ^
  $projectIds = @($lookup.PSObject.Properties.Value.project_id | Where-Object { $_ } | Select-Object -Unique); ^
  $slugs = @{}; ^
  if($projectIds.Count -gt 0){ ^
    $encodedIds = [Uri]::EscapeDataString((ConvertTo-Json -InputObject @($projectIds) -Compress)); ^
    $projects = Invoke-RestMethod -Uri ('https://api.modrinth.com/v2/projects?ids=' + $encodedIds) -ErrorAction Stop; ^
    foreach($project in $projects){ $slugs[$project.id] = $project.slug } ^
  }; ^
  $output = @($hashToName.Keys | ForEach-Object { ^
    if($lookup.PSObject.Properties[$_].Value.project_id -and $slugs[$lookup.PSObject.Properties[$_].Value.project_id]){ ^
      $slugs[$lookup.PSObject.Properties[$_].Value.project_id] ^
    }else{ ^
      $hashToName[$_] ^
    } ^
  } | Sort-Object -Unique); ^
  $output -join [Environment]::NewLine | Set-Clipboard; ^
  $output | Set-Content -LiteralPath $env:TEMP_OUTPUT -Encoding UTF8; ^
  [System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms') | Out-Null; ^
  [System.Windows.Forms.MessageBox]::Show(('Copied ' + $output.Count + ' mod name(s) to the clipboard.' + [Environment]::NewLine + [Environment]::NewLine + ($output -join [Environment]::NewLine)),'ModSlugs',[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null ^
}catch{ ^
  [System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms') | Out-Null; ^
  [System.Windows.Forms.MessageBox]::Show(('ModSlugs could not complete the request:' + [Environment]::NewLine + [Environment]::NewLine + $_.Exception.Message),'ModSlugs',[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null; ^
  exit 1 ^
}"

set "RESULT=%ERRORLEVEL%"
if exist "%TEMP_OUTPUT%" (
    echo.
    echo Copied mod names:
    type "%TEMP_OUTPUT%"
    del /q "%TEMP_OUTPUT%" >nul 2>&1
)

echo.
pause
exit /b %RESULT%
