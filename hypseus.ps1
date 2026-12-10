# ==============================================================================
# BLOC 1 : INITIALISATION, MASQUAGE CONSOLE & CONFIGURATION PORTABLE
# ==============================================================================
Add-Type -Name Window -Namespace Console -MemberDefinition '
[DllImport("Kernel32.dll")]
public static extern IntPtr GetConsoleWindow();
[DllImport("user32.dll")]
public static extern bool ShowWindow(IntPtr hWnd, Int32 nCmdShow);
'
$ConsolePtr = [Console.Window]::GetConsoleWindow()
if ($ConsolePtr -ne [IntPtr]::Zero) {
    [Console.Window]::ShowWindow($ConsolePtr, 0) | Out-Null
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$BaseDir        = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$EmuPath        = Join-Path $BaseDir "hypseus.exe"
$VldpPath       = Join-Path $BaseDir "vldp"
$SingeRootPath  = Join-Path $BaseDir "singe"
$ImagesPath     = Join-Path $BaseDir "images"
$Xpadder        = if (Test-Path (Join-Path $BaseDir "Xpadder.exe")) { Join-Path $BaseDir "Xpadder.exe" } else { Join-Path $BaseDir "Xpadder\Xpadder.exe" }
$XpadderProfile = Join-Path $BaseDir "Hypseus.xpadderprofile"
$LogFile        = Join-Path $BaseDir "hypseus_launcher.log"

$Script:CurrentBgImage = $null

function Write-Log ([string]$Message) {
    Add-Content -Path $LogFile -Value "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $Message" -Encoding UTF8
}

Write-Log "=== DEMARRAGE DU LANCEUR HYPSEUS & SINGE (GUI TOR THEME) ==="

if ((Test-Path $Xpadder) -and (Test-Path $XpadderProfile)) {
    Start-Process -FilePath $Xpadder -ArgumentList "`"$XpadderProfile`" /M"
    Write-Log "Xpadder démarré : $XpadderProfile"
} else {
    Write-Log "[INFO] Xpadder ou Hypseus.xpadderprofile non trouvé."
}

$ColorBgMain       = [System.Drawing.Color]::FromArgb(29, 27, 34)    # #1D1B22
$ColorBgSecondary  = [System.Drawing.Color]::FromArgb(43, 40, 52)    # #2B2834
$ColorTorPurple    = [System.Drawing.Color]::FromArgb(125, 70, 152)  # #7D4698
$ColorTorHighlight = [System.Drawing.Color]::FromArgb(168, 100, 208) # #A864D0
$ColorTextPrimary  = [System.Drawing.Color]::FromArgb(249, 249, 250) # #F9F9FA
$ColorTextMuted    = [System.Drawing.Color]::FromArgb(177, 177, 179) # #B1B1B3

# ==============================================================================
# BLOC 2 : INTERFACE GRAPHIQUE (FENETRE, TABLEAU OWNERDRAW & BOUTONS)
# ==============================================================================
$Form = New-Object System.Windows.Forms.Form
$Form.Text = "Hypseus & Singe Launcher — Tor Onion Edition"
$Form.Size = New-Object System.Drawing.Size(720, 540)
$Form.StartPosition = "CenterScreen"
$Form.BackColor = $ColorBgMain
$Form.ForeColor = $ColorTextPrimary
$Form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedSingle
$Form.MaximizeBox = $false

$HeaderPanel = New-Object System.Windows.Forms.Panel
$HeaderPanel.Dock = "Top"
$HeaderPanel.Height = 65
$HeaderPanel.BackColor = $ColorBgSecondary
$Form.Controls.Add($HeaderPanel)

$AccentLine = New-Object System.Windows.Forms.Panel
$AccentLine.Dock = "Bottom"
$AccentLine.Height = 3
$AccentLine.BackColor = $ColorTorPurple
$HeaderPanel.Controls.Add($AccentLine)

$TitleLabel = New-Object System.Windows.Forms.Label
$TitleLabel.Text = "LANCEUR HYPSEUS && SINGE"
$TitleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
$TitleLabel.ForeColor = $ColorTorHighlight
$TitleLabel.AutoSize = $true
$TitleLabel.Location = New-Object System.Drawing.Point(20, 12)
$HeaderPanel.Controls.Add($TitleLabel)

$SubTitleLabel = New-Object System.Windows.Forms.Label
$SubTitleLabel.Text = "Haut/Bas Naviguer  •  Entrée/Espace Lancer  •  L Log  •  R Actualiser  •  Échap Quitter"
$SubTitleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Regular)
$SubTitleLabel.ForeColor = $ColorTextMuted
$SubTitleLabel.AutoSize = $true
$SubTitleLabel.Location = New-Object System.Drawing.Point(24, 42)
$HeaderPanel.Controls.Add($SubTitleLabel)

$BtnRefresh = New-Object System.Windows.Forms.Button
$BtnRefresh.Text = "R"
$BtnRefresh.Size = New-Object System.Drawing.Size(32, 32)
$BtnRefresh.Location = New-Object System.Drawing.Point(652, 16)
$BtnRefresh.BackColor = $ColorBgSecondary
$BtnRefresh.ForeColor = $ColorTextMuted
$BtnRefresh.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$BtnRefresh.FlatAppearance.BorderSize = 0
$BtnRefresh.Font = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Bold)
$BtnRefresh.Cursor = [System.Windows.Forms.Cursors]::Hand
$BtnRefresh.TabStop = $false
$HeaderPanel.Controls.Add($BtnRefresh)

$GameListView = New-Object System.Windows.Forms.ListView
$GameListView.Location = New-Object System.Drawing.Point(20, 85)
$GameListView.Size = New-Object System.Drawing.Size(664, 340)
$GameListView.View = [System.Windows.Forms.View]::Details
$GameListView.FullRowSelect = $true
$GameListView.GridLines = $false
$GameListView.MultiSelect = $false
$GameListView.HideSelection = $false
$GameListView.HeaderStyle = [System.Windows.Forms.ColumnHeaderStyle]::Nonclickable
$GameListView.BackColor = $ColorBgSecondary
$GameListView.ForeColor = $ColorTextPrimary
$GameListView.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$GameListView.Font = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Regular)
$GameListView.OwnerDraw = $true

$PropDoubleBuffered = $GameListView.GetType().GetProperty("DoubleBuffered", [System.Reflection.BindingFlags]"Instance,NonPublic")
$PropDoubleBuffered.SetValue($GameListView, $true, $null)

[void]$GameListView.Columns.Add("Titre du Jeu", 470)
[void]$GameListView.Columns.Add("Mode", 170)
$Form.Controls.Add($GameListView)

$ButtonPanel = New-Object System.Windows.Forms.Panel
$ButtonPanel.Location = New-Object System.Drawing.Point(20, 440)
$ButtonPanel.Size = New-Object System.Drawing.Size(664, 45)
$ButtonPanel.BackColor = $ColorBgMain
$Form.Controls.Add($ButtonPanel)

$BtnPlay = New-Object System.Windows.Forms.Button
$BtnPlay.Text = "Lancer le jeu"
$BtnPlay.Size = New-Object System.Drawing.Size(180, 40)
$BtnPlay.Location = New-Object System.Drawing.Point(0, 0)
$BtnPlay.BackColor = $ColorTorPurple
$BtnPlay.ForeColor = $ColorTextPrimary
$BtnPlay.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$BtnPlay.FlatAppearance.BorderSize = 0
$BtnPlay.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$BtnPlay.Cursor = [System.Windows.Forms.Cursors]::Hand
$BtnPlay.TabStop = $false
$ButtonPanel.Controls.Add($BtnPlay)

$BtnLog = New-Object System.Windows.Forms.Button
$BtnLog.Text = "Voir le Log [L]"
$BtnLog.Size = New-Object System.Drawing.Size(160, 40)
$BtnLog.Location = New-Object System.Drawing.Point(195, 0)
$BtnLog.BackColor = $ColorBgSecondary
$BtnLog.ForeColor = $ColorTextPrimary
$BtnLog.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$BtnLog.FlatAppearance.BorderColor = $ColorTorPurple
$BtnLog.FlatAppearance.BorderSize = 1
$BtnLog.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Regular)
$BtnLog.Cursor = [System.Windows.Forms.Cursors]::Hand
$BtnLog.TabStop = $false
$ButtonPanel.Controls.Add($BtnLog)

$BtnQuit = New-Object System.Windows.Forms.Button
$BtnQuit.Text = "Quitter [Échap]"
$BtnQuit.Size = New-Object System.Drawing.Size(130, 40)
$BtnQuit.Location = New-Object System.Drawing.Point(534, 0)
$BtnQuit.BackColor = $ColorBgSecondary
$BtnQuit.ForeColor = $ColorTextMuted
$BtnQuit.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
$BtnQuit.FlatAppearance.BorderSize = 0
$BtnQuit.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Regular)
$BtnQuit.Cursor = [System.Windows.Forms.Cursors]::Hand
$BtnQuit.TabStop = $false
$ButtonPanel.Controls.Add($BtnQuit)

# ==============================================================================
# BLOC 3 : DETECTION DES JEUX (VLDP + SINGE), LOGS & LANCEMENT HYPSEUS
# ==============================================================================
$NomsJeux = @{
    "carbon"     = "Altered Carbon Resleeved"
    "chantze-hd" = "Chantze's Stone (HD)"
    "firefox"    = "Firefox"
    "freedomfighter"    = "Freedom Fighter"
    "friday13"   = "Friday the 13th"
    "cliff"      = "Cliff Hanger"
    "cliffalt"   = "Cliff Hanger (Alt)"
    "gtg"        = "Goal to Goal"
    "oeil"       = "Oeil pour Oeil"
    "triad"      = "Triad Stone"
    "tron"       = "Tron"
}

function Refresh-GameList {
    $GameListView.BeginUpdate()
    $GameListView.Items.Clear()

    if (Test-Path $VldpPath) {
        foreach ($Dir in @(Get-ChildItem -Path $VldpPath -Directory | Sort-Object Name)) {
            $Key = $Dir.Name.ToLower()
            $BeauTitre = if ($NomsJeux.ContainsKey($Key)) { $NomsJeux[$Key] } else { $Dir.Name.ToUpper() }
            $Item = New-Object System.Windows.Forms.ListViewItem($BeauTitre)
            $Item.Tag = @{ Mode = "VLDP"; Rom = $Dir.Name.ToLower(); Dir = $Dir.FullName; Titre = $BeauTitre }
            [void]$Item.SubItems.Add("VLDP ($($Dir.Name.ToLower()))")
            $Item.ForeColor = $ColorTextPrimary
            [void]$GameListView.Items.Add($Item)
        }
    }

    if (Test-Path $SingeRootPath) {
        foreach ($Dir in @(Get-ChildItem -Path $SingeRootPath -Directory | Sort-Object Name)) {
            $HasSinge = Get-ChildItem -Path $Dir.FullName -Filter "*.singe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($HasSinge) {
                $Key = $Dir.Name.ToLower()
                $BeauTitre = if ($NomsJeux.ContainsKey($Key)) { $NomsJeux[$Key] } else { $Dir.Name }
                $Item = New-Object System.Windows.Forms.ListViewItem($BeauTitre)
                $Item.Tag = @{ Mode = "SINGE"; Rom = "singe"; Dir = $Dir.FullName; Titre = $BeauTitre }
                [void]$Item.SubItems.Add("Singe ($($Dir.Name))")
                $Item.ForeColor = $ColorTorHighlight
                [void]$GameListView.Items.Add($Item)
            }
        }
    }

    if ($GameListView.Items.Count -gt 0) {
        $GameListView.Items[0].Selected = $true
    }
    $GameListView.EndUpdate()
    $GameListView.Focus()
}

Refresh-GameList

function Show-LogWindow {
    $LogForm = New-Object System.Windows.Forms.Form
    $LogForm.Text = "Journal d'exécution — hypseus.log & launcher.log (L ou Échap pour fermer)"
    $LogForm.Size = New-Object System.Drawing.Size(700, 440)
    $LogForm.StartPosition = "CenterParent"
    $LogForm.BackColor = $ColorBgMain
    $LogForm.ForeColor = $ColorTextPrimary
    $LogForm.KeyPreview = $true

    $TxtLog = New-Object System.Windows.Forms.TextBox
    $TxtLog.Multiline = $true
    $TxtLog.ReadOnly = $true
    $TxtLog.ScrollBars = "Vertical"
    $TxtLog.Dock = "Fill"
    $TxtLog.BackColor = $ColorBgSecondary
    $TxtLog.ForeColor = $ColorTorHighlight
    $TxtLog.Font = New-Object System.Drawing.Font("Consolas", 10)
    $TxtLog.BorderStyle = [System.Windows.Forms.BorderStyle]::None

    $Contenu = @()
    if (Test-Path $LogFile) {
        $Contenu += "=== LANCEUR ==="
        $Contenu += (Get-Content $LogFile -Tail 25)
    }
    $NativeLog = Join-Path $BaseDir "hypseus.log"
    if (Test-Path $NativeLog) {
        $Contenu += "`r`n=== HYPSEUS.LOG ==="
        $Contenu += (Get-Content $NativeLog -Tail 25)
    }
    $TxtLog.Text = if ($Contenu.Count -gt 0) { $Contenu -join "`r`n" } else { "Aucun log disponible." }

    $LogForm.Add_KeyDown({
        if ($_.KeyCode -eq "Escape" -or $_.KeyCode -eq "L") {
            $LogForm.Close()
            $_.SuppressKeyPress = $true
        }
    })

    $LogForm.Controls.Add($TxtLog)
    [void]$LogForm.ShowDialog($Form)
    $GameListView.Focus()
}

function Launch-SelectedGame {
    if ($GameListView.SelectedItems.Count -eq 0) { return }

    $Selected = $GameListView.SelectedItems[0].Tag
    $Mode     = $Selected.Mode
    $GameDir  = $Selected.Dir
    $CmdArgs  = $null

    if (-not (Test-Path $EmuPath)) {
        Write-Log "[ERREUR] hypseus.exe introuvable dans : $BaseDir"
        [System.Windows.Forms.MessageBox]::Show("hypseus.exe est introuvable dans :`n$BaseDir", "Exécutable manquant", "OK", "Error") | Out-Null
        return
    }

    if ($Mode -eq "VLDP") {
        $RomName   = $Selected.Rom
        $FrameFile = Get-ChildItem -Path $GameDir -Filter "$RomName.txt" -File | Select-Object -First 1
        if (-not $FrameFile) {
            $FrameFile = Get-ChildItem -Path $GameDir -Filter "*.txt" -File | Select-Object -First 1
        }
        if ($FrameFile) {
            $RelFrame = $FrameFile.FullName.Substring($BaseDir.Length).TrimStart('\')
            $CmdArgs  = "$RomName vldp -framefile `"$RelFrame`" -fullscreen"
        }
    }
    elseif ($Mode -eq "SINGE") {
        $AllSinge = @(Get-ChildItem -Path $GameDir -Filter "*.singe" -Recurse | Where-Object {
            $_.DirectoryName -notmatch "\\Scripts?$" -and
            $_.BaseName -notmatch "^(addons|globals|service|controls|hiscores|save|map|menu)$"
        })
        if ($AllSinge.Count -eq 0) {
            $AllSinge = @(Get-ChildItem -Path $GameDir -Filter "*.singe" -Recurse)
        }

        $Singe     = $null
        $FrameFile = $null

        foreach ($Cand in $AllSinge) {
            $MatchTxt = Get-ChildItem -Path $GameDir -Filter "$($Cand.BaseName).txt" -Recurse | Select-Object -First 1
            if ($MatchTxt) {
                $Singe     = $Cand
                $FrameFile = $MatchTxt
                break
            }
        }

        if (-not $Singe) { $Singe = $AllSinge | Select-Object -First 1 }
        if (-not $FrameFile) {
            $FrameFile = Get-ChildItem -Path $GameDir -Filter "*.txt" -Recurse |
                         Where-Object { $_.Name -notmatch "readme|info|changelog|license" } | Select-Object -First 1
        }

        if ($Singe -and $FrameFile) {
            $RelFrame = $FrameFile.FullName.Substring($BaseDir.Length).TrimStart('\')
            $RelSinge = $Singe.FullName.Substring($BaseDir.Length).TrimStart('\')
            $CmdArgs  = "singe vldp -framefile `"$RelFrame`" -script `"$RelSinge`" -fullscreen"
        }
    }

    if (-not $CmdArgs) {
        Write-Log "[ERREUR] Fichiers requis introuvables dans $GameDir"
        [System.Windows.Forms.MessageBox]::Show("Framefile (.txt) ou script (.singe) introuvable dans :`n$GameDir", "Fichiers manquants", "OK", "Error") | Out-Null
        return
    }

    Write-Log "Lancement [$($Selected.Titre)] : hypseus.exe $CmdArgs"
    $Form.Hide()

    $Proc = Start-Process -FilePath $EmuPath -ArgumentList $CmdArgs -WorkingDirectory $BaseDir -PassThru
    $Handle = $Proc.Handle
    $Proc.WaitForExit()

    Write-Log "Fin de [$($Selected.Titre)] (Code retour : $($Proc.ExitCode))"

    $Form.Show()
    $Form.Activate()
    $GameListView.Focus()

    if ($null -ne $Proc.ExitCode -and $Proc.ExitCode -ne 0) {
        $NativeLog = Join-Path $BaseDir "hypseus.log"
        $Details = if (Test-Path $NativeLog) { (Get-Content $NativeLog -Tail 12) -join "`n" } else { "Consultez hypseus.log" }
        [System.Windows.Forms.MessageBox]::Show("hypseus.exe s'est fermé avec le code $($Proc.ExitCode).`n`nDétails (hypseus.log) :`n$Details", "Erreur Hypseus", "OK", "Error") | Out-Null
    }
}
# ==============================================================================
# BLOC 4 : RENDU IMAGES DE FOND, SURBRILLANCE TEXTE, CLAVIER & AFFICHAGE
# ==============================================================================
function Update-GameBackground {
    if ($Script:CurrentBgImage) {
        $Script:CurrentBgImage.Dispose()
        $Script:CurrentBgImage = $null
    }
    if ($GameListView.SelectedItems.Count -gt 0 -and (Test-Path $ImagesPath)) {
        $Tag = $GameListView.SelectedItems[0].Tag
        $FolderKey = Split-Path $Tag.Dir -Leaf
        foreach ($Ext in @("jpg", "jpeg", "png", "bmp")) {
            $Candidate = Join-Path $ImagesPath "$FolderKey.$Ext"
            if (Test-Path $Candidate) {
                $Bytes = [System.IO.File]::ReadAllBytes($Candidate)
                $Ms = New-Object System.IO.MemoryStream(,$Bytes)
                $Script:CurrentBgImage = [System.Drawing.Image]::FromStream($Ms)
                break
            }
        }
    }
    $GameListView.Invalidate()
}

$GameListView.Add_DrawColumnHeader({
    param($sender, $e)
    $BrushBg = New-Object System.Drawing.SolidBrush($ColorBgMain)
    $BrushTxt = New-Object System.Drawing.SolidBrush($ColorTextMuted)
    $e.Graphics.FillRectangle($BrushBg, $e.Bounds)
    $Rect = New-Object System.Drawing.RectangleF(($e.Bounds.X + 8), ($e.Bounds.Y + 4), $e.Bounds.Width, $e.Bounds.Height)
    $e.Graphics.DrawString($e.Header.Text, $GameListView.Font, $BrushTxt, $Rect)
    $BrushBg.Dispose()
    $BrushTxt.Dispose()
})

$GameListView.Add_DrawSubItem({
    param($sender, $e)
    if ($e.ColumnIndex -eq 0) {
        if ($Script:CurrentBgImage) {
            $e.Graphics.DrawImage($Script:CurrentBgImage, $GameListView.ClientRectangle)
            $Overlay = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(165, 29, 27, 34))
            $e.Graphics.FillRectangle($Overlay, $e.Bounds.X, $e.Bounds.Y, $GameListView.ClientSize.Width, $e.Bounds.Height)
            $Overlay.Dispose()
        } else {
            $BgBrush = New-Object System.Drawing.SolidBrush($ColorBgSecondary)
            $e.Graphics.FillRectangle($BgBrush, $e.Bounds.X, $e.Bounds.Y, $GameListView.ClientSize.Width, $e.Bounds.Height)
            $BgBrush.Dispose()
        }

        if ($e.Item.Selected) {
            $SelBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(170, 125, 70, 152))
            $e.Graphics.FillRectangle($SelBrush, $e.Bounds.X, $e.Bounds.Y, $GameListView.ClientSize.Width, $e.Bounds.Height)
            $SelBrush.Dispose()
        }
    }

    $TxtColor  = if ($e.Item.Selected) { [System.Drawing.Color]::White } elseif ($e.ColumnIndex -eq 1 -and $e.Item.Tag.Mode -eq "SINGE") { $ColorTorHighlight } else { $ColorTextPrimary }
    $FontStyle = if ($e.Item.Selected) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $DrawFont  = New-Object System.Drawing.Font("Segoe UI", 11, $FontStyle)
    $TxtBrush  = New-Object System.Drawing.SolidBrush($TxtColor)
    $Sf        = New-Object System.Drawing.StringFormat
    $Sf.LineAlignment = [System.Drawing.StringAlignment]::Center
    $Rect      = New-Object System.Drawing.RectangleF(($e.Bounds.X + 8), $e.Bounds.Y, ($e.Bounds.Width - 10), $e.Bounds.Height)
    $e.Graphics.DrawString($e.SubItem.Text, $DrawFont, $TxtBrush, $Rect, $Sf)

    $DrawFont.Dispose()
    $TxtBrush.Dispose()
    $Sf.Dispose()
})

$GameListView.Add_SelectedIndexChanged({ Update-GameBackground })

$Form.KeyPreview = $true
$Form.Add_KeyDown({
    if ($_.Control) {
        switch ($_.KeyCode) {
            "P" { Launch-SelectedGame; $_.SuppressKeyPress = $true }
            "L" { Show-LogWindow; $_.SuppressKeyPress = $true }
            "R" { Refresh-GameList; Update-GameBackground; Write-Log "Liste actualisée (Ctrl+R)."; $_.SuppressKeyPress = $true }
            "Q" { Write-Log "Fermeture du lanceur."; $Form.Close(); $_.SuppressKeyPress = $true }
        }
        return
    }

    $Count  = $GameListView.Items.Count
    $CurIdx = if ($GameListView.SelectedIndices.Count -gt 0) { $GameListView.SelectedIndices[0] } else { 0 }

    switch ($_.KeyCode) {
        "Up" {
            if ($Count -gt 0) {
                $NextIdx = if ($CurIdx -gt 0) { $CurIdx - 1 } else { $Count - 1 }
                $GameListView.Items[$NextIdx].Selected = $true
                $GameListView.EnsureVisible($NextIdx)
            }
            $_.SuppressKeyPress = $true
        }
        "Down" {
            if ($Count -gt 0) {
                $NextIdx = if ($CurIdx -lt ($Count - 1)) { $CurIdx + 1 } else { 0 }
                $GameListView.Items[$NextIdx].Selected = $true
                $GameListView.EnsureVisible($NextIdx)
            }
            $_.SuppressKeyPress = $true
        }
        "Enter"  { Launch-SelectedGame; $_.SuppressKeyPress = $true }
        "Space"  { Launch-SelectedGame; $_.SuppressKeyPress = $true }
        "L"      { Show-LogWindow; $_.SuppressKeyPress = $true }
        "R"      { Refresh-GameList; Update-GameBackground; Write-Log "Liste actualisée (R)."; $_.SuppressKeyPress = $true }
        "F5"     { Refresh-GameList; Update-GameBackground; Write-Log "Liste actualisée (F5)."; $_.SuppressKeyPress = $true }
        "Escape" { Write-Log "Fermeture du lanceur."; $Form.Close(); $_.SuppressKeyPress = $true }
    }
})

$BtnPlay.Add_MouseEnter({ $BtnPlay.BackColor = $ColorTorHighlight })
$BtnPlay.Add_MouseLeave({ $BtnPlay.BackColor = $ColorTorPurple })

$BtnRefresh.Add_MouseEnter({ $BtnRefresh.ForeColor = $ColorTorHighlight })
$BtnRefresh.Add_MouseLeave({ $BtnRefresh.ForeColor = $ColorTextMuted })
$BtnRefresh.Add_Click({ Refresh-GameList; Update-GameBackground; Write-Log "Liste actualisée (clic)." })

$BtnPlay.Add_Click({ Launch-SelectedGame })
$GameListView.Add_DoubleClick({ Launch-SelectedGame })
$BtnLog.Add_Click({ Show-LogWindow })
$BtnQuit.Add_Click({ Write-Log "Fermeture du lanceur."; $Form.Close() })

$Form.Add_Shown({ $GameListView.Focus(); Update-GameBackground })

[void]$Form.ShowDialog()
if ($Script:CurrentBgImage) { $Script:CurrentBgImage.Dispose() }
$Form.Dispose()
