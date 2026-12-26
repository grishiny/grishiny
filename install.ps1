# ============================================================
#  install.ps1 — единый скрипт: СНАЧАЛА ВСЕ НАСТРОЙКИ, затем установки.
#  Запускать от имени администратора.
# ============================================================

# ============================================================
# РАЗДЕЛ 0. GUI (общее окно выбора с чекбоксами)
# ============================================================

# Подключаем графическую библиотеку (работает с PS 2.0 по PS 7)
[void][System.Reflection.Assembly]::LoadWithPartialName("System.Windows.Forms")
[void][System.Reflection.Assembly]::LoadWithPartialName("System.Drawing")

# Функция: показывает окно со списком и чекбоксами,
# возвращает выбранные элементы массива; $null — если нажата "Отмена".
function Show-SelectionForm {
    param([string]$Title, [array]$Items, [string]$OkText = "Установить")

    # Создаём окно
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $Title
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedDialog"
    $form.MaximizeBox = $false

    # Список с чекбоксами (высота окна зависит от количества элементов)
    $checkedList = New-Object System.Windows.Forms.CheckedListBox
    $checkedList.Location = New-Object System.Drawing.Point(15, 15)
    $itemHeight = 22 # стандартная высота элемента CheckedListBox
    $listHeight = $Items.Count * $itemHeight + 2
    $checkedList.Size = New-Object System.Drawing.Size(330, $listHeight)
    $checkedList.CheckOnClick = $true # Галочка ставится с первого клика

    foreach ($item in $Items) {
        $index = $checkedList.Items.Add($item.Name)
        $checkedList.SetItemChecked($index, $item.Checked)
    }
    $form.Controls.Add($checkedList)

    # Кнопка подтверждения (перенесена ниже списка)
    $btnOk = New-Object System.Windows.Forms.Button
    $btnOk.Location = New-Object System.Drawing.Point(130, ($listHeight + 25))
    $btnOk.Size = New-Object System.Drawing.Size(85, 30)
    $btnOk.Text = $OkText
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

    # Высота окна подстраивается под количество элементов:
    # 15 сверху + список + 10 зазор + кнопки 30 + 20 снизу
    $form.ClientSize = New-Object System.Drawing.Size(360, ($listHeight + 25 + 30 + 20))

    # Показываем окно и возвращаем выбранные элементы
    # (запятая перед $result сохраняет даже пустой массив как массив)
    if ($form.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $result = @()
        foreach ($idx in $checkedList.CheckedIndices) {
            $result += $Items[$idx]
        }
        return ,$result
    }
    return $null
}

# ============================================================
# РАЗДЕЛ 1. НАСТРОЙКИ (из common_settings.ps1, выбор в окне)
# ============================================================

# Список настроек (все включены по умолчанию, как и раньше — применялось всё)
$settings = @(
    @{ Name = "Языки интерфейса: Русский, English"; Checked = $true; Action = {
        # Устанавливаем список языков (Русский — первый/основной, Английский — второй)
        Set-WinUserLanguageList -LanguageList "ru-RU", "en-US" -Force
    } },
    @{ Name = "Раскладка по умолчанию: English"; Checked = $true; Action = {
        # Устанавливаем Английский (США) как язык ввода по умолчанию (override)
        Set-WinDefaultInputMethodOverride -InputTip "0409:00000409"
    } },
    @{ Name = "Метод ввода: для каждого окна"; Checked = $true; Action = {
        # Активируем "Позволить выбирать метод ввода для каждого окна приложения"
        Set-WinLanguageBarOption -UseLegacySwitchMode
    } },
    @{ Name = "Смена раскладки: Ctrl+Shift"; Checked = $true; Action = {
        # Меняем сочетание клавиш на Ctrl + Shift
        if (!(Test-Path "HKCU:\Keyboard Layout\Toggle")) { New-Item -Path "HKCU:\Keyboard Layout\Toggle" -Force }
        Set-ItemProperty -Path "HKCU:\Keyboard Layout\Toggle" -Name "Language Hotkey" -Value "2"
        Set-ItemProperty -Path "HKCU:\Keyboard Layout\Toggle" -Name "Layout Hotkey" -Value "2"
    } },
    @{ Name = "Мышь: отключить ускорение"; Checked = $true; Action = {
        # Отключаем ускорение мыши
        Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseSpeed" -Value "0"
        Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseThreshold1" -Value "0"
        Set-ItemProperty -Path "HKCU:\Control Panel\Mouse" -Name "MouseThreshold2" -Value "0"
    } },
    @{ Name = "Скопировать настройки для экрана входа"; Checked = $true; Action = {
        # Применяем настройки для экрана входа и новых пользователей
        # Создаем временный файл ответов, запускаем копирование, удаляем файл
        $XmlPath = "$env:TEMP\LanguageSettings.xml"
        $XmlContent = '<gs:GlobalizationServices xmlns:gs="urn:longhornGlobals"><gs:UserList><gs:User UserID="Current" CopySettingsToSystem="true" /></gs:UserList></gs:GlobalizationServices>'
        [System.IO.File]::WriteAllText($XmlPath, $XmlContent)
        Start-Process -FilePath "control.exe" -ArgumentList "intl.cpl,,/f:`"$XmlPath`"" -Wait
        Remove-Item $XmlPath
    } },
    @{ Name = "Скопировать настройки для пользователя по умолчанию"; Checked = $true; Action = {
        # Применяем настройки для экрана входа и новых пользователей
        # Создаем временный файл ответов, запускаем копирование, удаляем файл
        $XmlPath = "$env:TEMP\LanguageSettings.xml"
        $XmlContent = '<gs:GlobalizationServices xmlns:gs="urn:longhornGlobals"><gs:UserList><gs:User UserID="Current" CopySettingsToDefaultUser="true" /></gs:UserList></gs:GlobalizationServices>'
        [System.IO.File]::WriteAllText($XmlPath, $XmlContent)
        Start-Process -FilePath "control.exe" -ArgumentList "intl.cpl,,/f:`"$XmlPath`"" -Wait
        Remove-Item $XmlPath
    } },

    @{ Name = "Пуск влево"; Checked = $true; Action = {
        # Убираем Пуск влево
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "TaskbarAl" -Value 0
    } },
    @{ Name = "Скрыть строку поиска"; Checked = $true; Action = {

        # Убираем строку поиска с панели задач (SearchboxTaskbarMode = 0)
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name "SearchboxTaskbarMode" -Value 0
    } },

    @{ Name = "Удалить OneDrive"; Checked = $true; Action = {
        # Сносим OneDrive
        Stop-Process -Name "OneDrive" -Force -ErrorAction SilentlyContinue
        winget uninstall Microsoft.OneDrive
        Remove-Item "$env:USERPROFILE\OneDrive" -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item "$env:LOCALAPPDATA\Microsoft\OneDrive" -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item "$env:ProgramData\Microsoft OneDrive" -Recurse -Force -ErrorAction SilentlyContinue
    } },
    @{ Name = "Удалить виджеты"; Checked = $true; Action = {
        # Сносим виджеты
        winget uninstall "Windows Web Experience Pack"
    } },
    @{ Name = "Старый добрый cmd"; Checked = $true; Action = {
        # Ставим старый добрый cmd (в пути реестра % — с одним символом)
        reg add "HKCU\Console\%Startup" /v "DelegationTerminal" /t REG_SZ /d "{B23D10C0-7EB8-410E-9914-24E608F90FFC}" /f
        reg add "HKCU\Console\%Startup" /v "DelegationConsole" /t REG_SZ /d "{B23D10C0-7EB8-410E-9914-24E608F90FFC}" /f
    } }
)

# Показываем окно и применяем только выбранные настройки
$selectedSettings = Show-SelectionForm -Title "Выбор настроек" -OkText "Применить" -Items $settings
if ($null -ne $selectedSettings) {
    if ($selectedSettings.Count -eq 0) {
        Write-Host "Ничего не выбрано — настройки не применены." -ForegroundColor Yellow
    }
    foreach ($item in $selectedSettings) {
        Write-Host ("Применяем: " + $item.Name) -ForegroundColor Green
        & $item.Action
    }
} else {
    Write-Host "Настройки не применены (отменено пользователем)." -ForegroundColor Yellow
}

# ============================================================
# РАЗДЕЛ 2. WINGET (один общий bootstrap)
# ============================================================

# Устанавливаем winget
powershell -c "irm https://github.com/asheroto/winget-install/releases/latest/download/winget-install.ps1 | iex"

# ============================================================
# РАЗДЕЛ 3. УСТАНОВКА ПРИЛОЖЕНИЙ (выбор пакетов в окне)
# ============================================================

# Список пакетов (все включены по умолчанию, как раньше — устанавливалось всё)
$packages = @(
    @{ Name = "Mozilla Firefox ESR (+ uBlock)";   ID = "Mozilla.Firefox.ESR";             Checked = $true },
    @{ Name = "Far Manager";                      ID = "FarManager.FarManager";           Checked = $true },
    @{ Name = "7-Zip";                            ID = "7zip.7zip";                       Checked = $true },
    @{ Name = "K-Lite Codec Pack (Full)";         ID = "CodecGuide.K-LiteCodecPack.Full"; Checked = $true },
    @{ Name = "MPC-HC";                           ID = "clsid2.mpc-hc";                   Checked = $true },
    @{ Name = "Telegram Desktop";                 ID = "Telegram.TelegramDesktop";        Checked = $true },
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

# Показываем окно и устанавливаем выбранные пакеты
$selected = Show-SelectionForm -Title "Выбор программ для установки" -Items $packages

if ($null -ne $selected) {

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
