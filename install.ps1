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
# РАЗДЕЛ 3. УСТАНОВКА ПРИЛОЖЕНИЙ (minimal + lite + full)
# ============================================================

# Ставим Mozilla Firefox с uBlock
winget install -e --id Mozilla.Firefox.ESR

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

# Остальные приложения (из minmal_install.ps1)
winget install -e --id FarManager.FarManager
winget install -e --id 7zip.7zip
winget install -e --id CodecGuide.K-LiteCodecPack.Full
winget install -e --id clsid2.mpc-hc
winget install -e --id Telegram.TelegramDesktop
winget install -e --id MatsuriDayo.NekoRay

# Приложения (из lite_install.ps1)
winget install -e --id Notepad++.Notepad++
winget install -e --id Git.Git
winget install -e --id Apache.OpenOffice

# Приложения (из full_install.ps1)
winget install -e --id Nvidia.app
winget install -e --id Valve.Steam
winget install -e --id Abbodi1406.vcredistRepo
winget install -e --id Dropbox.Dropbox
winget install -e --id Boxcryptor.Boxcryptor
winget install -e --id Discord.Discord
