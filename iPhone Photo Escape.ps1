#Requires -Version 5.1
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

if (-not ([System.Management.Automation.PSTypeName]'Win32.Sleep').Type) {
    Add-Type -Namespace Win32 -Name Sleep -MemberDefinition '[DllImport("kernel32.dll")] public static extern int SetThreadExecutionState(int f);'
}

$script:cancelar = $false

# --- Interfaz Gráfica ---
$form = New-Object System.Windows.Forms.Form -Property @{
    Text = 'iPhone Photo Escape — by @eltecnicucho'; Size = New-Object System.Drawing.Size(540, 480)
    StartPosition = 'CenterScreen'; FormBorderStyle = 'FixedDialog'; MaximizeBox = $false
}

$lblUser = New-Object System.Windows.Forms.Label -Property @{ Text = 'Usuario:'; Location = '15,18'; AutoSize = $true }
$txtUser = New-Object System.Windows.Forms.TextBox -Property @{ Text = 'Guillermo'; Location = '120,15'; Width = 390 }

$lblDev = New-Object System.Windows.Forms.Label -Property @{ Text = 'Dispositivo:'; Location = '15,48'; AutoSize = $true }
$txtDev = New-Object System.Windows.Forms.TextBox -Property @{ Text = 'Apple iPhone'; Location = '120,45'; Width = 390 }

$lblDest = New-Object System.Windows.Forms.Label -Property @{ Text = 'Carpeta Raíz:'; Location = '15,78'; AutoSize = $true }
$txtDest = New-Object System.Windows.Forms.TextBox -Property @{ Location = '120,75'; Width = 305; ReadOnly = $true }
$btnBrowse = New-Object System.Windows.Forms.Button -Property @{ Text = 'Elegir...'; Location = '430,73'; Width = 80 }

$chkAae = New-Object System.Windows.Forms.CheckBox -Property @{
    Text = 'Copiar archivo de propiedades extendidas (.aae)'; Location = '120,104'; Width = 390; Checked = $true
}

$btnStart = New-Object System.Windows.Forms.Button -Property @{ Text = 'Iniciar Backup'; Location = '15,136'; Width = 330; Height = 32; BackColor = 'LightGreen' }
$btnCancel = New-Object System.Windows.Forms.Button -Property @{ Text = 'Cancelar'; Location = '355,136'; Width = 155; Height = 32; BackColor = 'LightCoral'; Enabled = $false }

$prog = New-Object System.Windows.Forms.ProgressBar -Property @{ Location = '15,180'; Width = 495; Height = 20 }
$logBox = New-Object System.Windows.Forms.TextBox -Property @{
    Location = '15,210'; Width = 495; Height = 215; Multiline = $true
    ScrollBars = 'Vertical'; ReadOnly = $true; BackColor = 'Black'; ForeColor = 'LightGray'
    Font = New-Object System.Drawing.Font('Consolas', 9)
}

$form.Controls.AddRange(@($lblUser, $txtUser, $lblDev, $txtDev, $lblDest, $txtDest, $btnBrowse, $chkAae, $btnStart, $btnCancel, $prog, $logBox))

function Write-Log($msg, $logFile) {
    $line = "[$(Get-Date -Format 'HH:mm:ss')] $msg"
    $logBox.AppendText("$line`r`n")
    if ($logFile) { Add-Content -Path $logFile -Value $line -Encoding UTF8 }
    [System.Windows.Forms.Application]::DoEvents()
}

$btnBrowse.Add_Click({
    $fb = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($fb.ShowDialog() -eq 'OK') { $txtDest.Text = $fb.SelectedPath }
})

$btnCancel.Add_Click({
    $script:cancelar = $true
    $btnCancel.Enabled = $false
    $logBox.AppendText("[$(Get-Date -Format 'HH:mm:ss')] Cancelando al terminar el archivo actual...`r`n")
})

$btnStart.Add_Click({
    $usuario = $txtUser.Text.Trim()
    $phoneName = $txtDev.Text.Trim()
    $rootDest = $txtDest.Text.Trim()
    $incluirAae = $chkAae.Checked

    if (-not $usuario -or -not $phoneName -or -not $rootDest) {
        [System.Windows.Forms.MessageBox]::Show('Completá usuario, dispositivo y carpeta de destino.', 'Faltan datos', 'OK', 'Warning')
        return
    }

    $script:cancelar = $false
    $btnStart.Enabled = $false; $btnBrowse.Enabled = $false; $chkAae.Enabled = $false; $btnCancel.Enabled = $true
    $logBox.Clear()

    $logFile = Join-Path $rootDest "Backup_Log_$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
    [void][Win32.Sleep]::SetThreadExecutionState(-2147483645)

    $copiados = 0; $omitidos = 0
    $listaFallidos = [System.Collections.Generic.List[PSCustomObject]]::new()

    try {
        $modoAae = if ($incluirAae) { 'INCLUIDOS' } else { 'EXCLUIDOS' }
        Write-Log "Inicio de respaldo para $usuario desde '$phoneName' (.aae: $modoAae)" $logFile

        $shell = New-Object -ComObject Shell.Application
        $phone = $shell.NameSpace(17).Self.GetFolder.Items() | Where-Object Name -eq $phoneName | Select-Object -First 1
        if (-not $phone) { Write-Log "[ERROR] No se encontró '$phoneName'." $logFile; return }

        $storage = $phone.GetFolder.Items() | Where-Object Name -eq 'Internal Storage' | Select-Object -First 1
        if (-not $storage) { Write-Log "[ERROR] Desbloqueá el iPhone y reintentá." $logFile; return }

        $folders = @($storage.GetFolder.Items() | Where-Object Name -match '^(\d{6}_\w+|\d{3}[A-Za-z]+)$')
        if (-not $folders) {
            $dcim = $storage.GetFolder.Items() | Where-Object Name -eq 'DCIM' | Select-Object -First 1
            if ($dcim) { $folders = @($dcim.GetFolder.Items() | Where-Object Name -match '^(\d{6}_\w+|\d{3}[A-Za-z]+)$') }
        }
        if (-not $folders) { Write-Log "[ERROR] No se encontraron carpetas con fotos." $logFile; return }

        $meses = @{ '01'='01 - Enero';'02'='02 - Febrero';'03'='03 - Marzo';'04'='04 - Abril';'05'='05 - Mayo';'06'='06 - Junio';'07'='07 - Julio';'08'='08 - Agosto';'09'='09 - Septiembre';'10'='10 - Octubre';'11'='11 - Noviembre';'12'='12 - Diciembre' }
        $exts = if ($incluirAae) { 'jpg|jpeg|mp4|mov|png|heic|heif|dng|gif|aae' } else { 'jpg|jpeg|mp4|mov|png|heic|heif|dng|gif' }
        $filter = "\.($exts)$"

        foreach ($folder in $folders) {
            if ($script:cancelar) { break }
            $fname = $folder.Name
            if ($fname -match '^\d{6}_\w+') {
                $ano = $fname.Substring(0, 4); $m = $fname.Substring(4, 2)
                $mes = if ($meses[$m]) { $meses[$m] } else { "$m - Mes" }
            } else {
                $ano = 'Sin_Fecha'; $mes = $fname
            }

            $items = @($folder.GetFolder.Items() | Where-Object Name -match $filter)
            if (-not $items) { continue }

            $destPath = Join-Path $rootDest "$ano\$mes\$usuario"
            if (-not (Test-Path $destPath)) { New-Item -ItemType Directory -Path $destPath -Force | Out-Null }
            $destShell = $shell.Namespace($destPath).Self.GetFolder

            Write-Log "--- Carpeta [$fname] -> $ano\$mes\$usuario ($($items.Count) archivos) ---" $logFile
            $prog.Maximum = $items.Count; $prog.Value = 0

            foreach ($item in $items) {
                if ($script:cancelar) { break }
                $prog.Value++
                $target = Join-Path $destPath $item.Name

                if ((Test-Path $target) -and (Get-Item $target).Length -gt 0) {
                    $omitidos++
                    Write-Log "OMITIDO: $fname\$($item.Name)" $logFile
                    continue
                }
                if (Test-Path $target) { Remove-Item $target -Force }

                $destShell.CopyHere($item, 20)
                if ((Test-Path $target) -and (Get-Item $target).Length -gt 0) {
                    $copiados++
                    Write-Log "OK: $fname\$($item.Name)" $logFile
                } else {
                    Write-Log "ERROR: $fname\$($item.Name)" $logFile
                    $listaFallidos.Add([PSCustomObject]@{
                        FolderName = $fname
                        Item       = $item
                        DestPath   = $destPath
                        Target     = $target
                    })
                }
            }
        }

        $ronda = 0
        while (-not $script:cancelar -and $listaFallidos.Count -gt 0) {
            $resp = [System.Windows.Forms.MessageBox]::Show(
                "Fallaron $($listaFallidos.Count) archivos durante la copia.`n`n¿Querés reintentar copiar únicamente esos $($listaFallidos.Count) archivos ahora?",
                'Archivos con error', 'YesNo', 'Warning'
            )
            if ($resp -ne 'Yes') { break }

            $ronda++
            Write-Log "`r`n=== REINTENTO #$ronda ($($listaFallidos.Count) archivos) ===" $logFile
            $pendientes = $listaFallidos.ToArray()
            $listaFallidos.Clear()
            $prog.Maximum = $pendientes.Count; $prog.Value = 0

            foreach ($f in $pendientes) {
                if ($script:cancelar) { $listaFallidos.Add($f); continue }
                $prog.Value++
                if (Test-Path $f.Target) { Remove-Item $f.Target -Force }

                $destShell = $shell.Namespace($f.DestPath).Self.GetFolder
                $destShell.CopyHere($f.Item, 20)

                if ((Test-Path $f.Target) -and (Get-Item $f.Target).Length -gt 0) {
                    $copiados++
                    Write-Log "OK (Reintento #$ronda): $($f.FolderName)\$($f.Item.Name)" $logFile
                } else {
                    Write-Log "ERROR (Reintento #$ronda): $($f.FolderName)\$($f.Item.Name)" $logFile
                    $listaFallidos.Add($f)
                }
            }
        }

        $estado = if ($script:cancelar) { 'CANCELADO POR EL USUARIO' } else { 'FINALIZADO' }
        Write-Log "`r`n=== $estado | Copiados: $copiados | Omitidos: $omitidos | Errores finales: $($listaFallidos.Count) ===" $logFile
        Write-Log "Log guardado en: $logFile" $logFile

        if ($listaFallidos.Count -gt 0) {
            $verLog = [System.Windows.Forms.MessageBox]::Show(
                "Quedaron $($listaFallidos.Count) archivos sin poder copiarse.`n¿Querés abrir el archivo de log para ver cuáles son?",
                'Atención: Archivos pendientes', 'YesNo', 'Error'
            )
            if ($verLog -eq 'Yes') { Start-Process notepad.exe $logFile }
        }
        elseif (-not $script:cancelar) {
            [System.Windows.Forms.MessageBox]::Show(
                "Respaldo completado sin errores.`nCopiados nuevos: $copiados`nOmitidos (ya existían): $omitidos",
                'iPhone Photo Escape — by @eltecnicucho', 'OK', 'Information'
            )
        }
    }
    finally {
        [void][Win32.Sleep]::SetThreadExecutionState(-2147483648)
        $btnStart.Enabled = $true; $btnBrowse.Enabled = $true; $chkAae.Enabled = $true; $btnCancel.Enabled = $false
    }
})

[void]$form.ShowDialog()