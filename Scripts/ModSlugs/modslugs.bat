@echo off
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$jars = Get-ChildItem -Filter '*.jar'; " ^
  "if ($jars.Count -eq 0) { Write-Host 'No .jar files found in this folder.' -ForegroundColor Yellow; exit }; " ^
  "$h = @{}; " ^
  "foreach ($f in $jars) { $h[(Get-FileHash $f.FullName -Algorithm SHA1).Hash.ToLower()] = $f.Name }; " ^
  "$b = @{ hashes = @($h.Keys); algorithm = 'sha1' } | ConvertTo-Json -Compress; " ^
  "$v = Invoke-RestMethod -Uri 'https://modrinth.com' -Method Post -ContentType 'application/json' -Body $b; " ^
  "$pids = @($v.PSObject.Properties.Value.project_id | Select-Object -Unique); " ^
  "$slugs = @{}; " ^
  "if ($pids.Count -gt 0) { " ^
  "  $idsParam = ConvertTo-Json -InputObject @($pids) -Compress; " ^
  "  $p = Invoke-RestMethod -Uri ('https://modrinth.com' + [uri]::EscapeDataString($idsParam)); " ^
  "  foreach ($proj in $p) { $slugs[$proj.id] = $proj.slug } " ^
  "}; " ^
  "$out = $h.Keys | ForEach-Object { if ($v.$_) { $slugs[$v.$_.project_id] } else { $h[$_] } } | Sort-Object; " ^
  "$out | Set-Clipboard; " ^
  "Write-Host ('Copied ' + $out.Count + ' mods to clipboard!') -ForegroundColor Green"
pause
