# ============================================================
#  install.ps1 — единый скрипт: СНАЧАЛА ВСЕ НАСТРОЙКИ, затем установки.
#  Запускать от имени администратора.
# ============================================================

# ============================================================
# РАЗДЕЛ 1. НАСТРОЙКИ (из common_settings.ps1)
# ============================================================

# Устанавливаем список языков (Русский — первый/основной, Английский — второй)
Set-WinUserLanguageList -LanguageList "ru-RU", "en-US" -Force

# Устанавливаем Английский (США) как язык ввода по умолчанию (override)
Set-WinDefaultInputMethodOverride -InputTip "0409:00000409"

# Активируем "Позволить выбирать метод ввода для каждого окна приложения"
Set-WinLanguageBarOption -UseLegacySwitchMode

# Меняем сочетание клавиш на Ctrl + Shift (код "2")
if (!(Test-Path "HKCU:\Keyboard Layout\Toggle")) { New-Item -Path "HKCU:\Keyboard Layout\Toggle" -Force }
Set-ItemProperty -Path "HKCU:\Keyboard Layout\Toggle" -Name "Language Hotkey" -Value "2"
Set-ItemProperty -Path "HKCU:\Keyboard Layout\Toggle" -Name "Layout Hotkey" -Value "2"

# Отключаем ускорение мыши
Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseSpeed" -Value "0"
Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseThreshold1" -Value "0"
Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseThreshold2" -Value "0"

# Применяем настройки для экрана входа и новых пользователей
# Создаем временный файл ответов для системной утилиты
# Запускаем копирование настроек (требуются права администратора)
# Удаляем временный файл
$XmlPath = "$env:TEMP\LanguageSettings.xml"
$XmlContent = '<gs:GlobalizationServices xmlns:gs="urn:longhornGlobals"><gs:UserList><gs:User UserID="Current" CopySettingsToSystem="true" CopySettingsToDefaultUser="true" /></gs:UserList></gs:GlobalizationServices>'
[System.IO.File]::WriteAllText($XmlPath, $XmlContent)
Start-Process -FilePath "control.exe" -ArgumentList "intl.cpl,,/f:`"$XmlPath`"" -Wait
Remove-Item $XmlPath

# Убираем Пуск влево
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "TaskbarAl" -Value 0

# Убираем строку поиска с панели задач
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name "SearchboxTaskbarMode" -Value 0

#Сносим Onedrive
taskkill /f /im OneDrive.exe
winget uninstall Microsoft.OneDrive
rd /s /q "%UserProfile%\OneDrive"
rd /s /q "%LocalAppData%\Microsoft\OneDrive"
rd /s /q "%ProgramData%\Microsoft OneDrive"

#Сносим виджеты
winget uninstall "Windows Web Experience Pack"

# Ставим старый добрый cmd
reg add "HKCU\Console\%%Startup" /v "DelegationTerminal" /t REG_SZ /d "{B23D10C0-7EB8-410E-9914-24E608F90FFC}" /f
reg add "HKCU\Console\%%Startup" /v "DelegationConsole" /t REG_SZ /d "{B23D10C0-7EB8-410E-9914-24E608F90FFC}" /f

# ============================================================
# РАЗДЕЛ 2. WINGET (один общий bootstrap)
# ============================================================

# Устанавливаем winget
powershell -c "irm https://github.com/asheroto/winget-install/releases/latest/download/winget-install.ps1 | iex"

# ============================================================
# РАЗДЕЛ 3. УСТАНОВКА ПРИЛОЖЕНИЙ (выбор пакетов в окне, как в sample.ps1)
# ============================================================

# Подключаем графическую библиотеку (работает с PS 2.0 по PS 7)
[void][System.Reflection.Assembly]::LoadWithPartialName("System.Windows.Forms")
[void][System.Reflection.Assembly]::LoadWithPartialName("System.Drawing")

# Список пакетов (все включены по умолчанию, как раньше — устанавливалось всё)
$packages = @(
    @{ Name = "Mozilla Firefox ESR (+ uBlock)";   ID = "Mozilla.Firefox.ESR";             Checked = $true },
    @{ Name = "Far Manager";                      ID = "FarManager.FarManager";           Checked = $true },
    @{ Name = "7-Zip";                            ID = "7zip.7zip";                       Checked = $true },
    @{ Name = "K-Lite Codec Pack (Full)";         ID = "CodecGuide.K-LiteCodecPack.Full"; Checked = $true },
    @{ Name = "MPC-HC";                           ID = "clsid2.mpc-hc";                   Checked = $true },
    @{ Name = "Telegram Desktop";                 ID = "Telegram.TelegramDesktop";        Checked = $true },
    @{ Name = "NekoRay";                          ID = "MatsuriDayo.NekoRay";             Checked = $true },
    @{ Name = "Notepad++";                        ID = "Notepad++.Notepad++";             Checked = $true },
    @{ Name = "Git";                              ID = "Git.Git";                         Checked = $true },
    @{ Name = "OpenOffice";                       ID = "Apache.OpenOffice";               Checked = $true },
    @{ Name = "NVIDIA app";                       ID = "Nvidia.app";                      Checked = $true },
    @{ Name = "Steam";                            ID = "Valve.Steam";                     Checked = $true },
    @{ Name = "vcredistRepo";                     ID = "Abbodi1406.vcredistRepo";         Checked = $true },
    @{ Name = "Dropbox";                          ID = "Dropbox.Dropbox";                 Checked = $true },
    @{ Name = "Boxcryptor";                       ID = "Boxcryptor.Boxcryptor";           Checked = $true },
    @{ Name = "Discord";                          ID = "Discord.Discord";                 Checked = $true }
)

# Создаём окно
$form = New-Object System.Windows.Forms.Form
$form.Text = "Выбор программ для установки"
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false

# Список с чекбоксами (высота окна зависит от количества пакетов)
$checkedList = New-Object System.Windows.Forms.CheckedListBox
$checkedList.Location = New-Object System.Drawing.Point(15, 15)
$itemHeight = 22 # стандартная высота элемента CheckedListBox
$listHeight = $packages.Count * $itemHeight + 2
$checkedList.Size = New-Object System.Drawing.Size(330, $listHeight)
$checkedList.CheckOnClick = $true # Галочка ставится с первого клика

foreach ($pkg in $packages) {
    $index = $checkedList.Items.Add($pkg.Name)
    $checkedList.SetItemChecked($index, $pkg.Checked)
}
$form.Controls.Add($checkedList)

# Кнопка "Установить" (перенесена ниже списка)
$btnOk = New-Object System.Windows.Forms.Button
$btnOk.Location = New-Object System.Drawing.Point(130, ($listHeight + 25))
$btnOk.Size = New-Object System.Drawing.Size(85, 30)
$btnOk.Text = "Установить"
$btnOk.DialogResult = [System.Windows.Forms.DialogResult]::OK
$form.AcceptButton = $btnOk
$form.Controls.Add($btnOk)

# Кнопка "Отмена"
$btnCancel = New-Object System.Windows.Forms.Button
$btnCancel.Location = New-Object System.Drawing.Point(225, ($listHeight + 25))
$btnCancel.Size = New-Object System.Drawing.Size(85, 30)
$btnCancel.Text = "Отмена"
$btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$form.CancelButton = $btnCancel
$form.Controls.Add($btnCancel)

# Высота окна подстраивается под количество пакетов:
# 15 сверху + список + 10 зазор + кнопки 30 + 20 снизу
$form.ClientSize = New-Object System.Drawing.Size(360, ($listHeight + 25 + 30 + 20))

# Показываем окно и устанавливаем выбранные пакеты
if ($form.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
    $selected = @()
    foreach ($idx in $checkedList.CheckedIndices) {
        $selected += $packages[$idx]
    }

    if ($selected.Count -eq 0) {
        Write-Host "Ничего не выбрано — установки не выполнено." -ForegroundColor Yellow
    }

    $installFirefox = $false
    foreach ($item in $selected) {
        Write-Host ("Установка: " + $item.Name) -ForegroundColor Green
        winget install -e --id $item.ID
        if ($item.ID -eq "Mozilla.Firefox.ESR") {
            $installFirefox = $true
        }
    }

    if ($installFirefox) {
        # Для Firefox дополнительно прописываем политику предустановки uBlock
        $policiesPath = "HKLM:\SOFTWARE\Policies\Mozilla\Firefox\Extensions"
        $jsonFile = @{
            "uBlock0@raymondhill.net" = @{
                "installation_mode" = "normal_installed"
                "install_url" = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi"
            }
        }
        if (-not (Test-Path $policiesPath)) {
            New-Item -Path $policiesPath -Force | Out-Null
        }
        Set-ItemProperty -Path $policiesPath -Name "uBlock0@raymondhill.net" -Value ($jsonFile | ConvertTo-Json -Compress) -Force
        Write-Host "Предустановка uBlock Origin настроена. Расширение предложит установку при запуске Firefox." -ForegroundColor Cyan
    }
} else {
    Write-Host "Установка отменена пользователем." -ForegroundColor Yellow
}
