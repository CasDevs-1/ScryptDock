@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul

powershell -NoProfile -STA -ExecutionPolicy Bypass -Command "Add-Type -AssemblyName System.Windows.Forms; Add-Type -AssemblyName System.Drawing

$script:ModsFolder = ''

$form = New-Object System.Windows.Forms.Form
$form.Text = 'ScryptDock - ModSlugs'
$form.Size = New-Object System.Drawing.Size(720, 520)
$form.StartPosition = 'CenterScreen'
$form.MinimumSize = New-Object System.Drawing.Size(600, 420)
$form.FormBorderStyle = 'Sizable'

$title = New-Object System.Windows.Forms.Label
$title.Text = 'ModSlugs'
$title.Font = New-Object System.Drawing.Font('Segoe UI', 18, [System.Drawing.FontStyle]::Bold)
$title.Location = New-Object System.Drawing.Point(20, 14)
$title.AutoSize = $true

$folderBox = New-Object System.Windows.Forms.TextBox
$folderBox.Location = New-Object System.Drawing.Point(20, 58)
$folderBox.Size = New-Object System.Drawing.Size(540, 28)
$folderBox.Anchor = 'Top, Left, Right'
$folderBox.ReadOnly = $true
$folderBox.Text = 'No mods folder selected'

$browseButton = New-Object System.Windows.Forms.Button
$browseButton.Text = 'Browse...'
$browseButton.Location = New-Object System.Drawing.Point(570, 56)
$browseButton.Size = New-Object System.Drawing.Size(110, 32)
$browseButton.Anchor = 'Top, Right'

$runButton = New-Object System.Windows.Forms.Button
$runButton.Text = 'Get Mod Names'
$runButton.Location = New-Object System.Drawing.Point(20, 98)
$runButton.Size = New-Object System.Drawing.Size(150, 36)

$copyButton = New-Object System.Windows.Forms.Button
$copyButton.Text = 'Copy Results'
$copyButton.Location = New-Object System.Drawing.Point(180, 98)
$copyButton.Size = New-Object System.Drawing.Size(120, 36)
$copyButton.Enabled = $false

$clearButton = New-Object System.Windows.Forms.Button
$clearButton.Text = 'Clear'
$clearButton.Location = New-Object System.Drawing.Point(310, 98)
$clearButton.Size = New-Object System.Drawing.Size(90, 36)

$closeButton = New-Object System.Windows.Forms.Button
$closeButton.Text = 'Close'
$closeButton.Location = New-Object System.Drawing.Point(590, 98)
$closeButton.Size = New-Object System.Drawing.Size(90, 36)
$closeButton.Anchor = 'Top, Right'

$results = New-Object System.Windows.Forms.TextBox
$results.Location = New-Object System.Drawing.Point(20, 150)
$results.Size = New-Object System.Drawing.Size(660, 290)
$results.Anchor = 'Top, Bottom, Left, Right'
$results.Multiline = $true
$results.ScrollBars = 'Vertical'
$results.ReadOnly = $true
$results.WordWrap = $false
$results.Font = New-Object System.Drawing.Font('Consolas', 10)

$status = New-Object System.Windows.Forms.Label
$status.Text = 'Ready'
$status.Location = New-Object System.Drawing.Point(20, 448)
$status.Size = New-Object System.Drawing.Size(660, 22)
$status.Anchor = 'Bottom, Left, Right'

$browseButton.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'Select the folder containing Minecraft mod jars'
    $dialog.ShowNewFolderButton = $false
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $script:ModsFolder = $dialog.SelectedPath
        $folderBox.Text = $script:ModsFolder
        $status.Text = 'Folder selected: ' + $script:ModsFolder
    }
})

$runButton.Add_Click({
    if ([string]::IsNullOrWhiteSpace($script:ModsFolder)) {
        [System.Windows.Forms.MessageBox]::Show('Please select a mods folder first.', 'ModSlugs', 'OK', 'Warning') | Out-Null
        return
    }

    $runButton.Enabled = $false
    $copyButton.Enabled = $false
    $status.Text = 'Processing jars...'
    $results.Text = ''
    [System.Windows.Forms.Application]::DoEvents()

    try {
        $jars = @(Get-ChildItem -LiteralPath $script:ModsFolder -File -Filter '*.jar')
        if ($jars.Count -eq 0) {
            $results.Text = 'No .jar files found in the selected folder.'
            $status.Text = 'No jar files found'
            [System.Windows.Forms.MessageBox]::Show($results.Text, 'ModSlugs', 'OK', 'Information') | Out-Null
            return
        }

        $hashToName = @{}
        foreach ($file in $jars) {
            $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA1).Hash.ToLowerInvariant()
            $hashToName[$hash] = $file.Name
        }

        $body = @{ hashes = @($hashToName.Keys); algorithm = 'sha1' } | ConvertTo-Json -Compress
        $lookup = Invoke-RestMethod -Uri 'https://api.modrinth.com/v2/version_files' -Method Post -ContentType 'application/json' -Body $body -ErrorAction Stop

        $projectIds = @($lookup.PSObject.Properties.Value.project_id | Where-Object { $_ } | Select-Object -Unique)
        $slugs = @{}
        if ($projectIds.Count -gt 0) {
            $encodedIds = [Uri]::EscapeDataString((ConvertTo-Json -InputObject @($projectIds) -Compress))
            $projects = Invoke-RestMethod -Uri ('https://api.modrinth.com/v2/projects?ids=' + $encodedIds) -ErrorAction Stop
            foreach ($project in $projects) { $slugs[$project.id] = $project.slug }
        }

        $output = @($hashToName.Keys | ForEach-Object {
            $property = $lookup.PSObject.Properties[$_]
            $projectId = if ($null -ne $property) { $property.Value.project_id } else { $null }
            if ($projectId -and $slugs[$projectId]) {
                $slugs[$projectId]
            } else {
                $hashToName[$_]
            }
        } | Sort-Object -Unique)

        $results.Text = $output -join [Environment]::NewLine
        $copyButton.Enabled = $true
        $status.Text = 'Complete - ' + $output.Count + ' mod name(s) found'
        [System.Windows.Forms.Clipboard]::SetText($results.Text)
    }
    catch {
        $results.Text = 'Error: ' + $_.Exception.Message
        $status.Text = 'Lookup failed'
        [System.Windows.Forms.MessageBox]::Show($results.Text, 'ModSlugs', 'OK', 'Error') | Out-Null
    }
    finally {
        $runButton.Enabled = $true
    }
})

$copyButton.Add_Click({
    if (-not [string]::IsNullOrEmpty($results.Text)) {
        [System.Windows.Forms.Clipboard]::SetText($results.Text)
        $status.Text = 'Results copied to clipboard'
    }
})

$clearButton.Add_Click({
    $results.Clear()
    $copyButton.Enabled = $false
    $status.Text = 'Results cleared'
})

$closeButton.Add_Click({ $form.Close() })
$form.AcceptButton = $runButton
$form.CancelButton = $closeButton

$form.Controls.AddRange(@($title, $folderBox, $browseButton, $runButton, $copyButton, $clearButton, $closeButton, $results, $status))

[void]$form.ShowDialog()"

exit /b %ERRORLEVEL%
