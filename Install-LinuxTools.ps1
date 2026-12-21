<#
.SYNOPSIS
    Separate Linux command-line tools for Windows 10/11, installed with Scoop:
    install, update, and full removal. No winget, no BusyBox.

.DESCRIPTION
    What is installed, and where it comes from:

      Commands                        Scoop package         Source
      ------------------------------  --------------------  --------------------------------
      ls cat head tail wc cut sort    uutils-coreutils      github.com/uutils/coreutils
      uniq tr tee du cp mv rm ... 89                        (Rust, GNU-compatible options)
      find xargs                      uutils-findutils      github.com/uutils/findutils
      grep egrep fgrep                grep                  GNU grep
      awk gawk                        gawk                  GNU awk
      sed                             sed                   GNU sed
      less                            less                  github.com/jftuga/less-Windows
      jq                              jq                    github.com/jqlang/jq
      rg                              ripgrep               github.com/BurntSushi/ripgrep
      fd                              fd                    github.com/sharkdp/fd
      edamame  (Markdown editor)      edamame (own manifest) github.com/mijowi/edamame; Windows Terminal
      ugrep ug                        ugrep                 github.com/Genivia/ugrep
      bat  (cat with highlighting)    bat                   github.com/sharkdp/bat
      eza  exa  (ls; ll = eza -la ...) eza                  github.com/eza-community/eza
      dust  gdu  (du)  duf (df)       dust, gdu, duf        github.com/bootandy/dust, dundee/gdu, muesli/duf
      btm  (top)  procs  (ps)         bottom, procs         github.com/ClementTsang/bottom, dalance/procs
      gsudo  (sudo)                   gsudo                 github.com/gerardog/gsudo
      xh  xhs  (HTTP requests)        xh                    github.com/ducaale/xh
      curl                            curl                  curl.se (Windows' own curl.exe stays)
      wget                            wget                  eternallybored.org/misc/wget (+ cacert)
      lsd                             lsd                   github.com/lsd-rs/lsd
      far              (-WithFar)     far                   farmanager.com; with ArcLite, FarColorer
        Far plugin NetBox (SFTP...)   -                     github.com/michaellukashov/Far-NetBox
        Far plugin IntChecker2        -                     github.com/lazyhamster/IntChecker
        Far theme FarDark-2026        -                     github.com/Phoenix-/theming-far
        (with FarColorer scheme)
      which                           which                 GnuWin32 which
      dig host                        bind                  ISC BIND 9.16 (the last one for Windows)
      doggo (DoH, DoT)                doggo                 github.com/mr-karan/doggo
      rustscan  (fast port scan)      rustscan              github.com/bee-san/RustScan
      trip  (= mtr)                   trippy                github.com/fujiapple852/trippy
      whois                           whois (own manifest)  github.com/likexian/whois
      nmap ncat (= nc) (-WithNmap)    nmap                  nmap.org; needs the Npcap driver
      tree                            -                     already in Windows (tree.com)

    The script reads from the programs which Visual C++ runtime they need,
    and installs Microsoft Visual C++ 2015-2022 of that architecture from
    Microsoft, after it checks the signature. It does this right after it
    installs each package. mtr, nc and ll are Scoop shims that run trip,
    ncat and eza -la --classify --git --smart-group
    --group-directories-first --time-style "+%F %R:%S" - in PowerShell and cmd, also without -LinuxFirst. For nmap it opens the Npcap
    installer. For mtr it adds inbound Windows Defender Firewall rules for
    ICMP replies only (ICMPv4 types 0, 3, 11 and ICMPv6 type 129): without
    them trip shows no hops. The computer still does not answer ping.
    At the end it lists, step by step, what it could not install.
    Without Visual C++ 2015-2022 x64 most tools do not start. If the script
    cannot install it, it stops before it changes anything else.

    Each run writes its full output to a log next to the script:
    Install-LinuxTools_<date-time>.log.

    The script records what it changes in
    %LOCALAPPDATA%\Install-LinuxTools\state.json. -Uninstall uses that file
    and removes only what the script added: its packages except git, the
    shims mtr, nc, ll, Scoop (if the script installed it and Scoop has no
    other packages), the PowerShell profile blocks, its part of the cmd
    AutoRun, LS_COLORS and EZA_COLORS, the lsd config.yaml, the firewall
    rules for mtr, the Nerd Font, the Windows Terminal settings (puts back
    the copy it made, if the file was not changed since), and the execution
    policy change. In Far it removes its plugins NetBox and
    IntChecker2, the FarColorer scheme and the far folder macro, and puts
    back the Far settings, theme and FarColorer style it saved before the
    change. System components that the script installed stay: Visual C++
    and Npcap. Other programs can need them. git stays too: it can be in use
    for your own repositories (remove it with: scoop uninstall git).

.PARAMETER LinuxFirst
    Also make the Linux names win: ls, cat, find, sort, rm, curl, wget... open the Linux
    tools in PowerShell (profile) and in cmd (doskey macros, loaded by
    AutoRun; with clink they work after | and & too).

.PARAMETER WithFar
    Also install Far Manager with its plugins, theme and settings. Without it
    Far is not installed. Run the script with -WithFar at any time to add Far;
    the other options do not need to be repeated.

.PARAMETER WithNmap
    Also install nmap and ncat (nc), with the Npcap driver. Without it nmap is
    not installed. Like -WithFar, it can be added at any time.

.PARAMETER Update
    Update Scoop and everything installed, and install the tools that were
    added to this script later. Far and nmap are updated if they are
    installed; -Update does not add them.

.PARAMETER Uninstall
    Remove everything that this script added.

.PARAMETER Help
    Show a short help. --help, -h and /? do the same.

.PARAMETER Rest
    Not an option. It catches --help, /? and unknown arguments, so that the
    script can show the help instead of an error.

.EXAMPLE
    .\Install-LinuxTools.ps1 -LinuxFirst
.EXAMPLE
    .\Install-LinuxTools.ps1 -Update
.EXAMPLE
    .\Install-LinuxTools.ps1 -Uninstall
#>

[CmdletBinding(DefaultParameterSetName = 'Install')]
param(
    [Parameter(ParameterSetName = 'Install')] [switch] $LinuxFirst,
    # С -Uninstall: удалить только Far и/или nmap
    [Parameter(ParameterSetName = 'Install')] [Parameter(ParameterSetName = 'Uninstall')] [switch] $WithFar,
    [Parameter(ParameterSetName = 'Install')] [Parameter(ParameterSetName = 'Uninstall')] [switch] $WithNmap,
    [Parameter(ParameterSetName = 'Install')] [Parameter(ParameterSetName = 'Uninstall')] [switch] $WithClink,
    [Parameter(ParameterSetName = 'Install')] [Parameter(ParameterSetName = 'Uninstall')] [switch] $WithOhMyPosh,
    [Parameter(ParameterSetName = 'Update', Mandatory = $true)] [switch] $Update,
    [Parameter(ParameterSetName = 'Uninstall', Mandatory = $true)] [switch] $Uninstall,
    # без набора параметров: справка выводится и вместе с любым режимом
    [switch] $Help,
    # --help, /? и всё остальное, чего PowerShell не узнал как ключ
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)] [string[]] $Rest
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Windows PowerShell 5.1 по умолчанию может не предлагать TLS 1.2 - GitHub и
# Microsoft без него не отвечают
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

# --- справка -------------------------------------------------------------------
function Show-Usage {
    # Справка кусками разного цвета: блок про -LinuxFirst выделен, потому что
    # без него ls, rm, find, curl... в PowerShell и cmd - не Linux-утилиты
    $c = 'Cyan'; $y = 'Yellow'; $g = 'Green'
    Write-Host "Install-LinuxTools.ps1 - separate Linux command-line tools for Windows 10/11,`ninstalled with Scoop" -ForegroundColor $c
    Write-Host @'

Usage in PowerShell:
    .\Install-LinuxTools.ps1 [option]
If running scripts is blocked, or in cmd:
    powershell -ExecutionPolicy Bypass -File .\Install-LinuxTools.ps1 [option]

Options:
  (none)         Install the tools. Tools that are already installed stay
                 as they are.
'@
    Write-Host '  -LinuxFirst    Install, and make the Linux names win (see below).' -ForegroundColor $y
    Write-Host @'
  -WithFar       Also install Far Manager with its plugins and theme.
  -WithNmap      Also install nmap and ncat (nc) with the Npcap driver.
  -WithClink     Also install clink: bash-like editing in cmd, grey hints
                 from history (Right arrow accepts), Up/Down search history
                 by the typed start, Tab as in bash (twice - all matches),
                 macros after | and &.
                 History as in bash, with the time of each command.
  -WithOhMyPosh  Also install oh-my-posh: a PowerShell prompt with the folder,
                 git branch and changes, and the time of a slow command. Plain
                 characters only - no special font needed.
                 Without these two options Far and nmap are not installed.
                 Add either one at any time, for example:
                   .\Install-LinuxTools.ps1 -WithFar
                 Nothing installed earlier is removed, and the other options
                 do not need to be repeated.
  -Update        Update Scoop and the tools that this script installed, and
                 install the tools that were added to this script later.
  -Uninstall     Remove everything that this script added, the firewall
                 rules for mtr too. git and the execution policy RemoteSigned
                 stay. Remove git with
                   scoop uninstall git
  -Uninstall -WithFar, -WithNmap, -WithClink, -WithOhMyPosh
                 Remove only that add-on (Far with its plugins, theme and
                 settings). Everything else stays.
  -Help, --help  Show this help.
'@
    Write-Host "`nDO YOU NEED -LinuxFirst?" -ForegroundColor $y
    Write-Host @'
  Without it, some names do NOT open the Linux tools:
  - PowerShell: ls cat cp mv rm sort tee echo kill pwd sleep curl wget are
    PowerShell's own aliases. "ls -la" fails, "rm -rf dir" does not work.
  - PowerShell and cmd: find sort whoami hostname timeout more curl are
    Windows programs: the system PATH comes before Scoop.
  With -LinuxFirst these names open the Linux tools: PowerShell gets a block
  in its profile, cmd gets doskey macros (with clink also after | and &).
  PowerShell also gets grey hints from history (Right arrow accepts), git
  branch and changes in the prompt (posh-git), Ctrl+R fuzzy history and
  Ctrl+T file search (fzf, PSFzf): the script installs fzf from Scoop and
  PSReadLine, posh-git, PSFzf from PSGallery for that. cmd without
  clink has no such hints: F8 completes from history, F7 lists it.
  History as in bash: 999999 commands, no line that starts with a space, no
  ls ll la pwd exit history clear; "history" lists all saved commands, with
  the time for commands typed after the script set this up.
  Tab as in bash: the common start of the matches, a second Tab lists them
  all, folders with \ at the end.
  Only what you type changes: scripts (.ps1) and Windows modules keep the
  usual commands, also when you start them from that window.
  -Uninstall removes both.
'@
    Write-Host "  Use it if you type Linux commands by hand:`n    .\Install-LinuxTools.ps1 -LinuxFirst" -ForegroundColor $g
    Write-Host @'

If the tools need the Visual C++ runtime or the Npcap driver, the script
installs them. At the end it lists, step by step, what it could not do.

Firewall: Windows Defender Firewall drops the ICMP replies that trip (mtr)
waits for, so trip shows no hops. The script adds two inbound rules for any
program, for replies only: ICMPv4 0, 3, 11 and ICMPv6 129. The computer
still does not answer ping. This needs administrator rights; Windows asks
for them. -Uninstall removes the rules.
Only these rules, without this script:  tools\Enable-TripFirewall.ps1

Tools: ls cat head tail wc cut sort uniq tr tee du... (uutils-coreutils),
find xargs, grep, awk, sed, less, jq, which, rg (ripgrep), ugrep (ug), fd,
lsd, eza (exa), bat, edamame, dust, gdu, duf, btm (bottom), procs, gsudo, dig
host, doggo, rustscan, trip, xh, curl, wget, whois. Windows' own curl.exe
stays; with -LinuxFirst the name curl opens the new one.
Add-ons: -WithNmap - nmap ncat; -WithFar - Far Manager with the NetBox and
IntChecker2 plugins, the dark FarDark-2026 theme and its editor colors (the
script also turns on VT rendering and the FarColorer TrueMod style).
Short names, in PowerShell and cmd, also without -LinuxFirst:
  mtr  runs trip through gsudo (asks for admin rights)     nc  runs ncat
  nmap, nping (with -WithNmap) also run through gsudo
  far  (with -WithFar) opens in the current folder, and when you quit it the
       shell stays in the folder Far was in - like mc (PowerShell and cmd).
       Backspace in a Far panel (empty command line) goes one folder up.
       The desktop also gets two shortcuts, Far4Pwsh and Far4CMD: they open
       PowerShell or cmd and run far, so after you quit Far the window stays
       open in the folder Far was in.
  ll   runs eza -la --classify --git --smart-group --group-directories-first
       --time-style "+%F %R:%S"
File colors in ll, eza, ls, fd: LS_COLORS and EZA_COLORS (readable folders
and file types), set for your user unless you already have your own.
grep, egrep, fgrep highlight matches in bold green: --color=auto in their
shims, GREP_COLORS=mt=1;32 for your user. LESS=-FRX -Da: less shows
colors from a pipe.
Fonts: JetBrainsMono Nerd Font (Windows Terminal) and its Mono version (the
console font list), from the Scoop bucket nerd-fonts. For all users with
administrator rights (Windows asks), otherwise for your user only.
Windows Terminal installed from Microsoft Store: themes\settings.json is
merged into its settings.json (colors, theme, font, keys); your own profiles
stay. A copy of your file is kept next to it; -Uninstall puts it back.
A portable Windows Terminal is left alone.
Full table with sources:  Get-Help .\Install-LinuxTools.ps1 -Full

Log of each run, next to the script:
    Install-LinuxTools_<date-time>.log
What the script added:
    %LOCALAPPDATA%\Install-LinuxTools\state.json
'@
}

if ($Help -or $Rest) {
    $helpWords = @('--help', '-help', '--h', '-h', '/?', '/h', '/help', '-?', '?', 'help')
    $unknown = @($Rest | Where-Object { $_ -and $helpWords -notcontains $_ })
    if ($unknown.Count) { Write-Host "Unknown argument: $($unknown -join ' ')`n" -ForegroundColor Red }
    Show-Usage
    exit $(if ($unknown.Count) { 1 } else { 0 })
}

$Home2     = Join-Path $env:LOCALAPPDATA 'Install-LinuxTools'
$StateFile = Join-Path $Home2 'state.json'
$MacroFile = Join-Path $Home2 'cmd-macros.txt'
# Журнал времени команд PowerShell (-LinuxFirst) - рядом с историей PSReadLine
$TimesName = 'Install-LinuxTools-times.txt'
$TimesFile = Join-Path $env:APPDATA "Microsoft\Windows\PowerShell\PSReadLine\$TimesName"
$ScoopRoot = if ($env:SCOOP) { $env:SCOOP } else { Join-Path $env:USERPROFILE 'scoop' }
$ShimDir   = Join-Path $ScoopRoot 'shims'
$LogFile   = Join-Path $PSScriptRoot ('Install-LinuxTools_{0}.log' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$Begin     = '# >>> Install-LinuxTools: Linux commands first >>>'
$End       = '# <<< Install-LinuxTools <<<'
$CmdKey    = 'HKCU:\Software\Microsoft\Command Processor'
$Docs      = [Environment]::GetFolderPath('MyDocuments')
# Профили обеих PowerShell: Windows PowerShell 5.1 и PowerShell 7
$Profiles  = @((Join-Path $Docs 'WindowsPowerShell\profile.ps1'), (Join-Path $Docs 'PowerShell\profile.ps1'))
$VcPage    = 'https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist'

# Имена, которые в PowerShell заняты псевдонимами, а в cmd - программами
# Windows или встроенными командами; при -LinuxFirst они ведут на Linux-утилиты
# curl и wget в PowerShell 5.1 - псевдонимы Invoke-WebRequest; curl.exe есть и в
# System32 (владелец TrustedInstaller): его скрипт не трогает, только имя ведёт
# на curl из Scoop
$PsNames  = @('ls', 'cat', 'cp', 'mv', 'rm', 'rmdir', 'mkdir', 'sort', 'tee', 'echo', 'kill', 'pwd',
              'find', 'whoami', 'hostname', 'timeout', 'more', 'sleep', 'curl', 'wget')
$CmdNames = @('find', 'sort', 'whoami', 'hostname', 'timeout', 'more', 'mkdir', 'rmdir', 'curl')

# Что проверяется в конце, с каким ключом версии и из какого пакета Scoop
$Checks = [ordered]@{
    ls = '--version'; cat = '--version'; wc = '--version'; sort = '--version'; find = '--version'
    xargs = '--version'; grep = '--version'; awk = '--version'; sed = '--version'; less = '--version'
    rg = '--version'; fd = '--version'; lsd = '--version'; ll = '--version'
    ugrep = '--version'; bat = '--version'; eza = '--version'; dust = '--version'; gdu = '--version'; duf = '--version'
    btm = '--version'; procs = '--version'; xh = '--version'; sudo = '--version'
    curl = '--version'; wget = '--version'
    jq = '--version'; which = '--version'; dig = '-v'; doggo = '--version'; rustscan = '--version'; edamame = '--version'; trip = '--version'; whois = '--version'
    nmap = '--version'; ncat = '--version'; mtr = '--version'; nc = '--version'
}
$ToolPkg = @{
    ls = 'uutils-coreutils'; cat = 'uutils-coreutils'; wc = 'uutils-coreutils'; sort = 'uutils-coreutils'
    find = 'uutils-findutils'; xargs = 'uutils-findutils'; grep = 'grep'; awk = 'gawk'; sed = 'sed'
    less = 'less'; jq = 'jq'; which = 'which'; dig = 'bind'; doggo = 'doggo'; rustscan = 'rustscan'; edamame = 'edamame'; trip = 'trippy'; whois = 'whois'
    rg = 'ripgrep'; fd = 'fd'; lsd = 'lsd'; ll = 'eza'; far = 'far'
    ugrep = 'ugrep'; bat = 'bat'; eza = 'eza'; dust = 'dust'; gdu = 'gdu'; duf = 'duf'
    btm = 'bottom'; procs = 'procs'; xh = 'xh'; sudo = 'gsudo'   # gsudo даёт ярлык Scoop с именем sudo
    curl = 'curl'; wget = 'wget'
    nmap = 'nmap'; ncat = 'nmap'; mtr = 'trippy'; nc = 'nmap'
}
# Короткие имена-ярлыки Scoop: имя -> утилита
# Args - строка ключей, которую ярлык подставляет перед ключами пользователя
$Aliases = [ordered]@{
    mtr = @{ Tool = 'trip'; Args = ''; Elevate = $true }
    nc  = @{ Tool = 'ncat'; Args = '' }
    ll  = @{ Tool = 'eza';  Args = '-la --classify --git --smart-group --group-directories-first --time-style "+%F %R:%S"' }
}
# Ярлыки пакетов, которым без прав администратора не работать (raw-сокеты):
# скрипт пускает их через gsudo - только если пакет поставил он сам
$ElevateShims = [ordered]@{ nmap = 'nmap'; nping = 'nmap' }
# Ярлыки пакетов, которым скрипт дописывает --color=auto (имя -> пакет), как
# alias grep='grep --color=auto' в Linux
$ColorShims = [ordered]@{ grep = 'grep'; egrep = 'grep'; fgrep = 'grep' }
# ls, dir, vdir (uutils) с --color=auto были в 9a12eb2 и убраны: uutils ls
# пишет коды ANSI, не включая их обработку в консоли, и в окне conhost без
# HKCU\Console\VirtualTerminalLevel=1 вместо цвета видно "←[0m←[1;38;2;…m"
# (Win11, 2026-11-03). Пользователь выбрал убрать цвет, а не менять реестр.
# -Update снимает ключ с уже переписанных ярлыков.
$NoColorShims = [ordered]@{ ls = 'uutils-coreutils'; dir = 'uutils-coreutils'; vdir = 'uutils-coreutils' }
# Ярлык far - с путём ".": Far открывается в текущей папке, как mc в Linux.
# Без пути Far открывает папки, где закрылся в прошлый раз (они сохраняются с
# настройками). Командная строка Far: far [ключи] [путь_активной [путь_пассивной]]
$AllPkgs = @('uutils-coreutils', 'uutils-findutils', 'grep', 'gawk', 'sed', 'less', 'jq', 'which', 'ripgrep', 'fd', 'lsd',
             'ugrep', 'bat', 'eza', 'dust', 'gdu', 'duf', 'bottom', 'procs', 'gsudo',
             'far', 'bind', 'doggo', 'rustscan', 'edamame', 'trippy', 'xh', 'curl', 'wget', 'whois', 'nmap', 'clink', 'fzf', 'oh-my-posh')

# Far Manager: плагины с GitHub - последний релиз, файл x64, SHA-256 из поля
# digest в GitHub API. ArcLite и FarColorer уже входят в сам Far.
$FarPlugins = @(
    @{ Name = 'NetBox';      Repo = 'michaellukashov/Far-NetBox'; Asset = '^NetBox\.x64\.[\d.]+\.7z$' }
    @{ Name = 'IntChecker2'; Repo = 'lazyhamster/IntChecker';     Asset = '^IntChecker2_Far3_x64_[\d.]+\.7z$' }
)
# Тема FarDark-2026 (github.com/Phoenix-/theming-far, MIT). Обновления автора
# приходят сами (выбор пользователя 2026-11-07): -Update берёт из GitHub API
# (contents папки темы, ветка main) git blob SHA-1 трёх файлов темы и ставит
# тему и схему FarColorer заново, только если хэш хоть одного поменялся -
# правка README автора тему не трогает. Скачанный файл сверяется с этим же
# хэшем. Наши изменения (порядок цветов, $FarColorOverrides, $ColorerCrossBack)
# накладываются на файлы автора при каждой установке. GitHub не ответил: тема
# уже стоит - остаётся как есть; ещё не стоит - Fallback, коммит и хэши,
# проверенные 2026-10-30 (данные темы те же и в 7abbd304 от 2026-11-07).
$FarTheme = @{
    Name     = 'FarDark-2026'
    Repo     = 'Phoenix-/theming-far'
    Branch   = 'main'
    Dir      = 'themes/FarDark-2026'
    Files    = @('FarDark2026.farconfig', 'Highlighting.farconfig')
    # Подсветка синтаксиса в редакторе (F4): схема для FarColorer
    Colorer  = @{ File = 'Colorer.hrd'; Scheme = 'FarDark2026' }
    Fallback = @{ Ref = 'f0bb86da98905119a884ead8453542a97e932cae'
                  Sha = @{ 'FarDark2026.farconfig'  = 'e91b0bfcaecbc2c8e565ef9b9a1353b963739a72'
                           'Highlighting.farconfig' = 'b5b4bd529f69ccd9a4a42a164b58cabccd1558c3'
                           'Colorer.hrd'            = '385336d7b4ab845f16fe0cd4cbe2455238f0390d' } }
}
# Откуда брать файлы темы: Ref (ветка или коммит) и git blob SHA-1 каждого.
# $null - GitHub не ответил
function Get-FarThemeSource {
    try {
        $list = Invoke-RestMethod -Uri "https://api.github.com/repos/$($FarTheme.Repo)/contents/$($FarTheme.Dir)?ref=$($FarTheme.Branch)" -TimeoutSec 20 -Headers @{ 'User-Agent' = 'Install-LinuxTools' }
        $sha = @{}
        foreach ($f in @($FarTheme.Files) + $FarTheme.Colorer.File) {
            $e = @($list) | Where-Object { $_.name -eq $f } | Select-Object -First 1
            if (-not $e) { Warn "Far theme: $f is no longer in $($FarTheme.Repo)/$($FarTheme.Dir) - the theme is not updated"; return $null }
            $sha[$f] = $e.sha
        }
        return @{ Ref = $FarTheme.Branch; Sha = $sha }
    } catch { return $null }
}
function Get-FarThemeKey { param($Src) return (@(@($FarTheme.Files) + $FarTheme.Colorer.File | ForEach-Object { $Src.Sha[$_] }) -join ';') }
# Подсветка текущей строки (крест FarColorer) - элемент def:HorzCross схемы.
# В схеме темы #2A2A2A на фоне редактора #1F1F1F - на части мониторов не видно.
# Цвет в .hrd - обычный #RRGGBB (порядок BGR тут не нужен). #3A3D41 был
# хорош на #1F1F1F; на фоне #2D353B (с 2026-12-10) разница та же, что у темы,
# - #4B5263, как курсор на панели.
$ColorerCrossBack = '#4B5263'
$ColorerBegin = '<!-- Install-LinuxTools:begin -->'
$ColorerEnd   = '<!-- Install-LinuxTools:end -->'
# Свои цвета поверх темы: ключ цвета Far -> Back (фон) и/или Text (текст),
# #RRGGBB; в Far уходят в его порядке (BGR). Ключа нет в теме - он
# добавляется. Имена ключей - far/palette.cpp.
#   Panel.Cursor(.Selected) - курсор на панели: в теме #2A2A2A, почти не виден;
#                        #3A3D41 тоже оказался тускловат на части мониторов
#   Editor.LineNumbers - номера строк: в теме нет, Far рисует серым по синему
#   Editor.Status      - верхняя строка редактора (путь, Col, Ch): в теме
#                        акцентный синий #0078D4
#   Panel.* с фоном     - фон панелей #2D353B вместо #1F1F1F темы (просьба
#                        пользователя 2026-12-10). Это все ключи Panel.* с
#                        фоном #1F1F1F в FarDark2026.farconfig; цвета групп
#                        файлов (Highlighting.farconfig) с прозрачным фоном
#                        берут его сами. Командная строка и диалоги
#                        остаются #1F1F1F.
#   Editor.Text        - фон редактора тот же #2D353B (просьба пользователя
#                        2026-12-10). С FarColorer фон берётся из схемы -
#                        def:Text в .hrd, его меняет Install-FarColorerScheme.
$FarPanelBack = '#2D353B'
$FarColorOverrides = [ordered]@{
    'Panel.Cursor'          = @{ Back = '#4B5263' }
    'Panel.Cursor.Selected' = @{ Back = '#4B5263' }
    'Editor.LineNumbers'    = @{ Back = '#275A65'; Text = '#CCCCCC' }
    'Editor.Status'         = @{ Back = '#124B55' }
    'Panel.Text'            = @{ Back = $FarPanelBack }
    'Panel.Text.Selected'   = @{ Back = $FarPanelBack }
    'Panel.Text.Highlight'  = @{ Back = $FarPanelBack }
    'Panel.Text.Info'       = @{ Back = $FarPanelBack }
    'Panel.Title'           = @{ Back = $FarPanelBack }
    'Panel.Title.Column'    = @{ Back = $FarPanelBack }
    'Panel.Box'             = @{ Back = $FarPanelBack }
    'Panel.Info.Total'      = @{ Back = $FarPanelBack }
    'Panel.Info.Selected'   = @{ Back = $FarPanelBack }
    'Panel.ScreensNumber'   = @{ Back = $FarPanelBack }
    'Editor.Text'           = @{ Back = $FarPanelBack }
}
# Ревизия того, что скрипт делает с темой. Тема с ревизией меньше этой
# импортируется заново один раз: 1 - цвета в порядке BGR, 2 - курсор ярче,
# 3 - цвет номеров строк, 4 - верхняя строка редактора, 5 - курсор ещё ярче,
# 6 - фон панелей #2D353B, 7 - тот же фон в редакторе (и в схеме FarColorer).
# Тема автора обновилась - тоже заново, это $State.FarThemeKey (хэши файлов).
$FarThemeRev = 7
$FarMarker = '.install-linuxtools'   # файл в папке плагина: её положил этот скрипт, в нём версия

# Библиотеки Visual C++ по имени DLL. 2015-2022 скрипт ставит сам с прямой
# ссылки Microsoft; у старых прямых ссылок нет - только страница загрузки.
# Ссылки - со страницы $VcPage (проверено 2026-10-29).
$Redists = @(
    @{ Re = '^(vcruntime140(_1)?|msvcp140(_\w+)?|concrt140|vccorlib140|vcomp140)\.dll$'; Name = 'Microsoft Visual C++ 2015-2022'; Auto = $true }
    @{ Re = '^msv(cr|cp)120\.dll$'; Name = 'Microsoft Visual C++ 2013'; Page = 'https://support.microsoft.com/topic/update-for-visual-c-2013-redistributable-package-d8ccd6a5-4e26-c290-517b-8da6cfdf4f10' }
    @{ Re = '^msv(cr|cp)110\.dll$'; Name = 'Microsoft Visual C++ 2012 Update 4'; Page = 'https://www.microsoft.com/download/details.aspx?id=30679' }
    @{ Re = '^msv(cr|cp)100\.dll$'; Name = 'Microsoft Visual C++ 2010 SP1'; Page = 'https://www.microsoft.com/download/details.aspx?id=26999' }
    @{ Re = '^msv(cr|cp)90\.dll$';  Name = 'Microsoft Visual C++ 2008 SP1'; Page = 'https://www.microsoft.com/download/details.aspx?id=26368' }
)

# --- вывод: лог, предупреждения, шаги руками, итог ---------------------------
# Предупреждения видны по ходу и ещё раз в конце, каждое один раз. Шаги
# руками копятся молча и выводятся только в итоге - по порядку, с командой.
$script:Warnings = New-Object System.Collections.Generic.List[string]
$script:Steps    = New-Object System.Collections.Generic.List[object]
$script:Notes    = New-Object System.Collections.Generic.List[string]
$script:LogUsed  = $null
$script:Changed  = $false      # PATH или профиль поменялись - нужно новое окно
$script:Fixed    = @{}         # утилита -> что для неё поставлено автоматически
$script:FarDone  = @()         # что поставлено в Far - для итога
$script:VcFailed = @()         # разрядности Visual C++, которые поставить не вышло - второй раз не пробовать

function Say  { param([string] $Text) Write-Host "`n$Text" -ForegroundColor Cyan }
function Ok   { param([string] $Text) Write-Host "  OK   $Text" -ForegroundColor Green }
function Warn {
    param([string] $Text)
    Write-Host "  !!   $Text" -ForegroundColor Yellow
    if (-not $script:Warnings.Contains($Text)) { $script:Warnings.Add($Text) }
}
# Шаг руками. $Order - место в списке: 10 библиотеки, 20 драйвер, 80
# перепроверка, 90 новое окно. Одинаковый заголовок второй раз не добавляется.
function Add-Step {
    param([int] $Order, [string] $Title, [string[]] $Lines = @())
    if (@($script:Steps | Where-Object { $_.Title -eq $Title }).Count) { return }
    $script:Steps.Add([PSCustomObject]@{ Order = $Order; Title = $Title; Lines = $Lines })
}
function Add-Note { param([string] $Text) if (-not $script:Notes.Contains($Text)) { $script:Notes.Add($Text) } }

# Лог - рядом со скриптом; папка только для чтения - в %TEMP%
function Start-Log {
    foreach ($f in @($LogFile, (Join-Path $env:TEMP (Split-Path -Leaf $LogFile)))) {
        try { Start-Transcript -LiteralPath $f -ErrorAction Stop | Out-Null; $script:LogUsed = $f; break } catch { }
    }
    if (-not $script:LogUsed) { Warn 'Could not write a log file, neither next to the script nor in %TEMP%.' }
    elseif ($script:LogUsed -ne $LogFile) { Warn "The script folder is not writable - log is in $script:LogUsed" }
}

# Итог. $Sections - список @{ Title; Items; Color; Tail }; пустые не печатаются
function Finish {
    param([int] $Code = 0, [object[]] $Sections = @(), [object[]] $Installed = @())
    Write-Host "`n======================== SUMMARY ========================" -ForegroundColor Cyan
    foreach ($s in $Sections) {
        $items = @($s.Items | Where-Object { $_ })
        if ($items.Count) { Write-Host ("{0} ({1}): {2}{3}" -f $s.Title, $items.Count, ($items -join ', '), $s.Tail) -ForegroundColor $s.Color }
    }
    # Полный список команд - когда установка прошла без ошибок
    if ($Installed.Count) {
        Write-Host "`nInstalled commands, by Scoop package:" -ForegroundColor Green
        foreach ($i in $Installed) {
            $line = "  $($i.Package):"; $pad = ' ' * 6
            foreach ($c in $i.Commands) {
                if (($line.Length + $c.Length + 1) -gt 100) { Write-Host $line; $line = $pad + $c }
                else { $line += " $c" }
            }
            Write-Host $line
        }
    }
    # Перепроверка нужна, только если остались шаги про библиотеки или драйвер
    if (@($script:Steps | Where-Object { $_.Order -lt 80 }).Count -and $Code -eq 0) {
        Add-Step 80 'When the steps above are done, check again:' @('.\Install-LinuxTools.ps1 -Update')
    }
    if ($script:Steps.Count) {
        Write-Host "`nTO DO BY HAND, in this order:" -ForegroundColor Magenta
        $i = 0
        foreach ($s in @($script:Steps | Sort-Object Order)) {
            $i++; Write-Host "  $i. $($s.Title)" -ForegroundColor Magenta
            foreach ($l in $s.Lines) { Write-Host "       $l" }
        }
    } else { Write-Host "`nNothing to do by hand." -ForegroundColor Green }
    if ($script:Notes.Count) {
        Write-Host "`nRemember:" -ForegroundColor Cyan
        foreach ($n in $script:Notes) { Write-Host "  $n" }
    }
    if ($script:Warnings.Count) {
        Write-Host "`nWarnings ($($script:Warnings.Count)):" -ForegroundColor Yellow
        foreach ($w in $script:Warnings) { Write-Host "  !!   $w" -ForegroundColor Yellow }
    }
    if ($script:LogUsed) {
        Write-Host "`nLog: $script:LogUsed"
        try { Stop-Transcript | Out-Null } catch { }
    }
    exit $Code
}

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
# PATH этого окна - заново из реестра: Scoop пишет его в реестр
function Update-SessionPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}
# UAC выключен (EnableLUA = 0): администратор всегда с правами, а обычный
# пользователь получить их не может вообще - окна UAC нет, RunAs не поднимет
# права. Тогда шаги с правами администратора пропускаются без попытки.
function Test-UacOff {
    $v = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name EnableLUA -ErrorAction SilentlyContinue).EnableLUA
    return ($null -ne $v -and [int]$v -eq 0)
}
function Test-CanElevate { return ((Test-Admin) -or -not (Test-UacOff)) }
$NoAdminText = "Administrator rights are not available: UAC is off and $env:USERNAME is not an administrator. The steps that need them are skipped (see TO DO BY HAND)"
# При старте - короткое окно Info, только если прав администратора не будет
# вовсе: пользователь не администратор и UAC выключен. При включённом UAC
# окна нет - Windows сама спросит права у шага, которому они нужны (выбор
# пользователя 2026-11-07: длинный текст никто не читает, а Cancel жмут,
# приняв окно за ошибку). Кнопка одна - OK. Текст - и в консоль, ради лога.
# -Uninstall - без окна. Окно - своё, не MessageBox: у того шрифт системный,
# мелкий, и не меняется; здесь Segoe UI 12.
function Show-RightsDialog {
    param([string] $Text)
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Install-LinuxTools - Info'; $f.StartPosition = 'CenterScreen'; $f.TopMost = $true
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.AutoSize = $true; $f.AutoSizeMode = 'GrowAndShrink'; $f.Padding = New-Object System.Windows.Forms.Padding(16)
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 12)
    $pic = New-Object System.Windows.Forms.PictureBox
    $pic.Image = [System.Drawing.SystemIcons]::Information.ToBitmap(); $pic.SizeMode = 'AutoSize'; $pic.Location = New-Object System.Drawing.Point(16, 16)
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $Text; $lbl.AutoSize = $true; $lbl.MaximumSize = New-Object System.Drawing.Size(760, 0)
    $lbl.Location = New-Object System.Drawing.Point(64, 16)
    $ok = New-Object System.Windows.Forms.Button
    $ok.Text = 'OK'; $ok.DialogResult = 'OK'; $ok.AutoSize = $true; $ok.MinimumSize = New-Object System.Drawing.Size(110, 36)
    $f.Controls.AddRange(@($pic, $lbl, $ok))
    $f.AcceptButton = $ok; $f.CancelButton = $ok
    # Кнопка - под текстом, справа: после того как текст получил свой размер
    $f.Add_Load({
        $y = [Math]::Max($lbl.Bottom, $pic.Bottom) + 20
        $ok.Location = New-Object System.Drawing.Point(([Math]::Max($lbl.Right, 200) - $ok.Width), $y)
    })
    try { $null = $f.ShowDialog() } finally { $f.Dispose() }
}
function Show-RightsNotice {
    if ($Uninstall -or (Test-Admin) -or -not (Test-UacOff)) { return }
    $text = "User $env:USERNAME - no administrator rights`nUAC is OFF`n`nSome programs and firewall rules may not be installed."
    Write-Host "`nInfo:`n$text" -ForegroundColor Yellow
    if (-not [Environment]::UserInteractive) { return }
    try { Show-RightsDialog $text } catch { }
}
# Запуск установщика: из окна администратора - сразу, иначе через UAC.
# Отказ в окне UAC - исключение; тогда $null. UAC выключен у обычного
# пользователя - не запускать, одно предупреждение на весь запуск
function Start-Elevated {
    param([string] $File, [string[]] $Arguments = @())
    if (-not (Test-CanElevate)) {
        if (-not $script:NoAdminWarned) { Warn $NoAdminText; $script:NoAdminWarned = $true }
        return $null
    }
    $a = @{ FilePath = $File; Wait = $true; PassThru = $true }
    if ($Arguments.Count) { $a.ArgumentList = $Arguments }
    if (-not (Test-Admin)) { $a.Verb = 'RunAs' }
    try { return (Start-Process @a) } catch { Warn "$(Split-Path -Leaf $File) did not start: $($_.Exception.Message)"; return $null }
}
function Test-Signature {
    param([string] $File, [string] $Publisher)
    $sig = Get-AuthenticodeSignature -LiteralPath $File
    if ($sig.Status -eq 'Valid' -and $sig.SignerCertificate.Subject -match $Publisher) { return $true }
    Warn "$(Split-Path -Leaf $File): signature $($sig.Status), signer '$($sig.SignerCertificate.Subject)' - expected $Publisher; not started"
    return $false
}

# --- DLL: какие нужны программе и каких нет -----------------------------------
# Системная папка для программы данной разрядности. 32-битная PowerShell
# видит вместо System32 папку SysWOW64 - тогда Sysnative.
function Get-SysDir {
    param([string] $Arch)
    $os64 = [Environment]::Is64BitOperatingSystem
    if ($Arch -eq 'x86' -and $os64) { return (Join-Path $env:SystemRoot 'SysWOW64') }
    if ($os64 -and -not [Environment]::Is64BitProcess) { return (Join-Path $env:SystemRoot 'Sysnative') }
    return (Join-Path $env:SystemRoot 'System32')
}
function Test-VcRuntime { param([string] $Arch) return (Test-Path -LiteralPath (Join-Path (Get-SysDir $Arch) 'vcruntime140.dll')) }

# Разрядность и таблица импорта PE-файла (.exe/.dll): какие DLL он грузит
function Get-PeImports {
    param([string] $Path)
    $b = [IO.File]::ReadAllBytes($Path)
    $pe = [BitConverter]::ToInt32($b, 0x3C)
    if ($pe -le 0 -or $pe + 24 -gt $b.Length -or [BitConverter]::ToUInt32($b, $pe) -ne 0x4550) { return $null }
    $machine = [BitConverter]::ToUInt16($b, $pe + 4)
    $nSec    = [BitConverter]::ToUInt16($b, $pe + 6)
    $optSize = [BitConverter]::ToUInt16($b, $pe + 20)
    $opt     = $pe + 24
    $dirs    = $opt + $(if ([BitConverter]::ToUInt16($b, $opt) -eq 0x20b) { 112 } else { 96 })
    $sec     = $opt + $optSize
    $toOff = {
        param([uint32] $Rva)
        for ($i = 0; $i -lt $nSec; $i++) {
            $s = $sec + 40 * $i
            $va = [BitConverter]::ToUInt32($b, $s + 12)
            $size = [Math]::Max([BitConverter]::ToUInt32($b, $s + 8), [BitConverter]::ToUInt32($b, $s + 16))
            if ($Rva -ge $va -and $Rva -lt $va + $size) { return [int]($Rva - $va + [BitConverter]::ToUInt32($b, $s + 20)) }
        }
        return -1
    }
    $dlls = @()
    $impRva = [BitConverter]::ToUInt32($b, $dirs + 8)
    if ($impRva) {
        $o = & $toOff $impRva
        while ($o -ge 0 -and $o + 20 -le $b.Length) {
            $nameRva = [BitConverter]::ToUInt32($b, $o + 12)
            if (-not $nameRva) { break }
            $n = & $toOff $nameRva
            if ($n -lt 0) { break }
            $e = [Array]::IndexOf($b, [byte]0, $n)
            $dlls += [Text.Encoding]::ASCII.GetString($b, $n, $e - $n)
            $o += 20
        }
    }
    $arch = switch ($machine) { 0x14c { 'x86' } 0x8664 { 'x64' } 0xAA64 { 'arm64' } default { 'unknown' } }
    return [PSCustomObject]@{ Arch = $arch; Dlls = $dlls }
}
# Есть ли DLL там, где её ищет Windows: папка программы, системная папка
# нужной разрядности, папка Windows, PATH (кроме системных - их разрядность
# уже учтена). api-ms-win-* - не файлы, а наборы функций Windows.
# Visual C++ 2005/2008 лежат не в System32, а в WinSxS.
function Test-Dll {
    param([string] $Name, [string] $Arch, [string] $ExeDir)
    if ($Name -match '^(api|ext)-ms-') { return $true }
    $where = @($ExeDir, (Get-SysDir $Arch), $env:SystemRoot) +
             @($env:Path -split ';' | Where-Object { $_ -and $_ -notlike "$env:SystemRoot*" })
    foreach ($d in $where) { if (Test-Path -LiteralPath (Join-Path $d $Name)) { return $true } }
    if ($Name -match '^msv(cr|cp)(80|90)\.dll$') {
        $a = if ($Arch -eq 'x86') { 'x86' } else { 'amd64' }
        if (Get-ChildItem -Path (Join-Path $env:SystemRoot 'WinSxS') -Filter "${a}_microsoft.vc$($Matches[2]).crt_*" -Directory -ErrorAction SilentlyContinue) { return $true }
    }
    return $false
}
# Каких DLL не хватает программе - и DLL из её папки, которые грузятся вместе с ней
function Get-MissingDlls {
    param([string] $Exe)
    $dir = Split-Path -Parent $Exe
    $info = Get-PeImports $Exe
    if (-not $info) { return $null }
    $missing = @(); $seen = @{}; $queue = @($Exe)
    while ($queue.Count) {
        $f = $queue[0]; $queue = @($queue | Select-Object -Skip 1)
        $pe = Get-PeImports $f
        if (-not $pe) { continue }
        foreach ($d in $pe.Dlls) {
            $k = $d.ToLower()
            if ($seen[$k]) { continue }
            $seen[$k] = $true
            if (-not (Test-Dll $d $info.Arch $dir)) { $missing += $k }
            elseif (Test-Path -LiteralPath (Join-Path $dir $d)) { $queue += (Join-Path $dir $d) }
        }
    }
    return [PSCustomObject]@{ Arch = $info.Arch; Missing = $missing }
}
# Настоящий .exe за ярлыком Scoop: shims\<name>.shim, строка path = "..."
# Ярлык, пущенный через gsudo (path = gsudo.exe, args = "<программа>" …),
# возвращает настоящую программу - для проверки DLL и версии
function Get-ShimTarget {
    param([string] $Name)
    $shim = Join-Path $ShimDir "$Name.shim"
    if (-not (Test-Path -LiteralPath $shim)) { return $null }
    $text = Get-Content -LiteralPath $shim -Raw
    $m = [regex]::Match($text, 'path\s*=\s*"?([^"\r\n]+)"?')
    if (-not $m.Success) { return $null }
    $path = $m.Groups[1].Value.Trim()
    if ((Split-Path -Leaf $path) -ieq 'gsudo.exe') {
        $a = [regex]::Match($text, 'args\s*=\s*"([^"]+)"')
        if ($a.Success) { return $a.Groups[1].Value }
    }
    return $path
}
function Test-ShimElevated {
    param([string] $Name)
    $shim = Join-Path $ShimDir "$Name.shim"
    return ((Test-Path -LiteralPath $shim) -and (Get-Content -LiteralPath $shim -Raw) -match 'gsudo\.exe')
}
# Настоящий gsudo.exe: у пакета gsudo ярлык Scoop называется sudo
function Get-GsudoExe {
    $t = Get-ShimTarget 'sudo'
    if ($t -and (Split-Path -Leaf $t) -ieq 'gsudo.exe' -and (Test-Path -LiteralPath $t)) { return $t }
    $p = Join-Path $ScoopRoot 'apps\gsudo\current\gsudo.exe'
    if (Test-Path -LiteralPath $p) { return $p }
    return $null
}
# .shim: path и args. С gsudo - path = gsudo.exe, программа первой в args
function Write-Shim {
    param([string] $Shim, [string] $Target, [string] $ArgLine, [string] $Gsudo)
    $lines = if ($Gsudo) { @("path = `"$Gsudo`"", ("args = `"$Target`" $ArgLine").TrimEnd()) }
             else { @("path = `"$Target`"") + $(if ($ArgLine) { "args = $ArgLine" } else { @() }) }
    [IO.File]::WriteAllLines($Shim, [string[]]$lines)     # UTF-8 без BOM, как пишет сам Scoop
}

# --- установка недостающего -----------------------------------------------------
# Visual C++ 2015-2022: прямая ссылка Microsoft, проверка подписи, тихая
# установка. Коды: 0 - готово, 3010 - готово, нужна перезагрузка, 1638 -
# уже стоит версия новее.
function Install-VcRedist {
    param([string] $Arch, $State)
    if (Test-VcRuntime $Arch) { return $true }
    if ($script:VcFailed -contains $Arch) { return $false }
    $script:VcFailed += $Arch     # снимается ниже, если установка удалась
    $url = "https://aka.ms/vc14/vc_redist.$Arch.exe"
    $file = Join-Path $env:TEMP "vc_redist.$Arch.exe"
    Write-Host "  ...  Visual C++ 2015-2022 ${Arch}: downloading $url"
    try { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $file -TimeoutSec 300 }
    catch { Warn "Visual C++ 2015-2022 ${Arch}: download failed - $($_.Exception.Message)"; return $false }
    if (-not (Test-Signature $file 'O=Microsoft Corporation')) { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue; return $false }
    Write-Host "  ...  Visual C++ 2015-2022 ${Arch}: installing (Windows may ask for administrator rights)"
    $p = Start-Elevated $file @('/install', '/quiet', '/norestart')
    Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    if (-not $p) { return $false }
    if ($p.ExitCode -eq 3010) { Add-Step 15 'Restart Windows: the Visual C++ installer asks for it' }
    if (@(0, 3010, 1638) -notcontains $p.ExitCode) { Warn "Visual C++ 2015-2022 ${Arch}: installer exit code $($p.ExitCode)"; return $false }
    if (-not (Test-VcRuntime $Arch)) { Warn "Visual C++ 2015-2022 ${Arch}: installer finished, but vcruntime140.dll is still missing"; return $false }
    Ok "Visual C++ 2015-2022 $Arch installed"
    $script:VcFailed = @($script:VcFailed | Where-Object { $_ -ne $Arch })
    $State.SystemInstalled = @($State.SystemInstalled) + "Visual C++ 2015-2022 $Arch"; Save-State $State
    return $true
}
function Add-VcStep {
    param([string] $Arch, [string[]] $Tools)
    $url = "https://aka.ms/vc14/vc_redist.$Arch.exe"
    Add-Step 10 "Install Microsoft Visual C++ 2015-2022 $Arch. Without it, these do not start: $($Tools -join ', ')" @(
        "Download and run:  $url",
        "Microsoft page:    $VcPage")
}

# Npcap: драйвер для nmap. Его установщик лежит в пакете nmap. Тихая установка
# есть только в платной Npcap OEM - поэтому окно установщика, кнопки - руками.
function Install-Npcap {
    param($State)
    if (Get-Service -Name npcap -ErrorAction SilentlyContinue) { Ok 'Npcap driver is installed'; return }
    $exe = Join-Path (scoop prefix nmap 6>$null) 'npcap.exe'
    $manual = @("In an administrator window:  & '$exe'", 'Or download it from https://npcap.com/#download')
    if (-not (Test-Path -LiteralPath $exe)) { Add-Step 20 'Install the Npcap driver. Without it, nmap cannot scan.' @('Download it from https://npcap.com/#download'); return }
    if (-not (Test-Signature $exe 'Nmap Software|Insecure\.Com')) { Add-Step 20 'Install the Npcap driver. Without it, nmap cannot scan.' $manual; return }
    Write-Host '  ...  Npcap: its installer opens now - press I Agree, Install, Next, Finish' -ForegroundColor Magenta
    $null = Start-Elevated $exe
    if (Get-Service -Name npcap -ErrorAction SilentlyContinue) {
        Ok 'Npcap driver installed'
        $State.SystemInstalled = @($State.SystemInstalled) + 'Npcap'; Save-State $State
    } else { Add-Step 20 'Install the Npcap driver. Without it, nmap cannot scan.' $manual }
}

# --- брандмауэр: ответы ICMP для trip (mtr) ------------------------------------
# trip ловит ответы узлов на raw-сокете, а Windows Defender Firewall входящий
# ICMP режет: на Win11 2026-11-01 без правила - ни одного узла, ни по ICMP, ни
# по TCP. Правило с -Program не помогает: ICMP, пришедший на raw-сокет, с
# программой не сопоставляется (проверено и через current, и через папку
# версии). Поэтому правило - для любой программы, но только на типы ответов:
# ICMPv4 0 Echo Reply, 3 Destination Unreachable, 11 Time Exceeded (проверено
# tools\Test-Trippy.ps1 -RuleTest: 8 узлов по ICMP и по TCP 443); ICMPv6 129
# Echo Reply - 1 и 3 Windows уже пропускает правилами CoreNet. Echo Request
# (ICMPv4 8) не открыт: на ping машина по-прежнему не отвечает.
# Те же имена и типы - в tools\Enable-TripFirewall.ps1 (без этого скрипта):
# правка здесь - правка там.
$TripRules = [ordered]@{
    'InstallLinuxTools-trip-ICMPv4' = @{ Protocol = 'ICMPv4'; IcmpType = @('0', '3', '11') }
    'InstallLinuxTools-trip-ICMPv6' = @{ Protocol = 'ICMPv6'; IcmpType = @('129') }
}
function Get-EncodedCommand { param([string] $Command) return [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Command)) }
# Модуль Windows NetSecurity (Get-NetFirewallRule и др.) у части
# пользователей не загружается: "found in the module 'NetSecurity', but the
# module could not be loaded" (Win11, обычный пользователь, 2026-11-07). Это
# ошибка загрузки модуля - -ErrorAction её не глушит, и на каждое правило
# выходила простыня. Проверка один раз; не загрузился - одно предупреждение,
# правила - шагом руками.
$script:NetSecurityOk = $null
function Test-NetSecurity {
    if ($null -eq $script:NetSecurityOk) {
        try { Import-Module NetSecurity -ErrorAction Stop; $script:NetSecurityOk = $true }
        catch { $script:NetSecurityOk = $false; Warn "Windows module NetSecurity does not load ($($_.Exception.Message)) - firewall rules for mtr (trip) are not checked or changed" }
    }
    return $script:NetSecurityOk
}
function Test-FirewallRule {
    param([string] $Name)
    if (-not (Test-NetSecurity)) { return $false }
    try { return [bool](Get-NetFirewallRule -Name $Name -ErrorAction SilentlyContinue) } catch { return $false }
}
function Get-TripRuleCommand {
    param([string[]] $Names)
    return (@(foreach ($n in $Names) {
        $r = $TripRules[$n]
        "New-NetFirewallRule -Name '$n' -DisplayName 'Install-LinuxTools: trip (mtr) $($r.Protocol) replies' " +
            "-Group 'Install-LinuxTools' -Direction Inbound -Protocol $($r.Protocol) -IcmpType $($r.IcmpType -join ',') " +
            "-Action Allow -Profile Any | Out-Null"
    }) -join '; ')
}
function Install-TripFirewall {
    param($State)
    if ((Get-ScoopInstalled) -notcontains 'trippy') { return }
    if (-not (Test-NetSecurity)) {
        Add-Step 30 'Allow ICMP replies in Windows Defender Firewall. Without it, mtr (trip) shows no hops.' @(
            "In an administrator PowerShell:  $(Get-TripRuleCommand @($TripRules.Keys))")
        return
    }
    $ours = @($State.FirewallRules)
    $foreign = @($TripRules.Keys | Where-Object { $ours -notcontains $_ -and (Test-FirewallRule $_) })
    foreach ($n in $foreign) { Ok "firewall rule $n already exists, left alone" }
    $missing = @($TripRules.Keys | Where-Object { $foreign -notcontains $_ -and -not (Test-FirewallRule $_) })
    if (-not $missing.Count) { Ok 'firewall: ICMP replies for trip (mtr) are allowed'; return }
    $cmd = Get-TripRuleCommand $missing
    Write-Host '  ...  firewall: allowing ICMP replies for trip (mtr) (Windows may ask for administrator rights)'
    if (Test-Admin) {
        try { Invoke-Expression $cmd } catch { Warn "firewall rule for trip: $($_.Exception.Message)" }
    } else {
        $null = Start-Elevated 'powershell.exe' @('-NoProfile', '-EncodedCommand', (Get-EncodedCommand $cmd))
    }
    $made = @($missing | Where-Object { Test-FirewallRule $_ })
    if ($made.Count) {
        $State.FirewallRules = @($ours + $made | Select-Object -Unique); Save-State $State; $script:Changed = $true
        Ok "firewall: ICMP replies for trip (mtr) allowed: $($made -join ', ')"
    }
    $left = @($missing | Where-Object { $made -notcontains $_ })
    if ($left.Count) {
        Add-Step 30 'Allow ICMP replies in Windows Defender Firewall. Without it, mtr (trip) shows no hops.' @(
            "In an administrator PowerShell:  $(Get-TripRuleCommand $left)")
    }
}
function Remove-TripFirewall {
    param($State)
    $names = @($State.FirewallRules)
    if (-not $names.Count) { return @() }
    if (-not (Test-NetSecurity)) {
        Add-Step 30 'Remove the firewall rules for trip (mtr):' @("In an administrator PowerShell:  Remove-NetFirewallRule -Name $(@($names | ForEach-Object { "'$_'" }) -join ',')")
        return @()
    }
    $cmd = "Remove-NetFirewallRule -Name $(@($names | ForEach-Object { "'$_'" }) -join ',') -ErrorAction SilentlyContinue"
    if (Test-Admin) { Invoke-Expression $cmd }
    else { $null = Start-Elevated 'powershell.exe' @('-NoProfile', '-EncodedCommand', (Get-EncodedCommand $cmd)) }
    $left = @($names | Where-Object { Test-FirewallRule $_ })
    $gone = @($names | Where-Object { $left -notcontains $_ })
    foreach ($n in $gone) { Ok "removed: firewall rule $n" }
    if ($left.Count) {
        Warn "firewall rules not removed: $($left -join ', ')"
        Add-Step 30 'Remove the firewall rules for trip (mtr):' @("In an administrator PowerShell:  Remove-NetFirewallRule -Name $(@($left | ForEach-Object { "'$_'" }) -join ',')")
    }
    $State.FirewallRules = $left; Save-State $State
    return @($gone | ForEach-Object { "firewall rule $_" })
}

# --- состояние: что добавил скрипт ------------------------------------------
function Get-State {
    $d = [ordered]@{ ScoopInstalledByUs = $false; Packages = @(); ExecPolicyBefore = $null; FirewallRules = @()
                     ProfileBlock = $false; CmdAutoRunSet = $false; SystemInstalled = @(); Shims = @()
                     FarTheme = $false; FarColorer = $false; FarVtBefore = $null
                     FarColorerBefore = $null; FarThemeBgr = $false; FarThemeRev = 0 }
    $s = if (Test-Path -LiteralPath $StateFile) { Get-Content -LiteralPath $StateFile -Raw | ConvertFrom-Json } else { [PSCustomObject]@{} }
    foreach ($k in $d.Keys) { if (-not $s.PSObject.Properties[$k]) { $s | Add-Member -NotePropertyName $k -NotePropertyValue $d[$k] } }
    return $s
}
function Save-State {
    param($State)
    if (-not (Test-Path $Home2)) { New-Item -ItemType Directory -Force -Path $Home2 | Out-Null }
    $State | ConvertTo-Json | Set-Content -LiteralPath $StateFile -Encoding UTF8
}

# --- Scoop -------------------------------------------------------------------
# Что стоит - по списку Scoop, а не по коду возврата: scoop - PowerShell-скрипт
# Что стоит в Scoop - по папкам apps\<имя>\current (для себя и для всех), не
# через scoop list: тот вызывает Update-FormatData, а -Uninstall к этому
# моменту уже удалил PSReadLine 2.4.5, загруженный в окно, - "Could not find
# file ...PSReadLine.format.ps1xml" (Win11, 2026-11-07), и список пустел.
# Сам scoop в apps тоже есть - как и в scoop list.
function Get-ScoopInstalled {
    $g = if ($env:SCOOP_GLOBAL) { $env:SCOOP_GLOBAL } else { Join-Path $env:ProgramData 'scoop' }
    return @(foreach ($root in $ScoopRoot, $g) {
        Get-ChildItem -LiteralPath (Join-Path $root 'apps') -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'current') } | ForEach-Object { $_.Name }
    }) | Sort-Object -Unique
}
function Install-ScoopPackage {
    param([string] $Name, [string] $Source, $State, [switch] $NoUpdateScoop)
    if ((Get-ScoopInstalled) -contains $Name) {
        if (@($State.Packages) -contains $Name) { Ok "$Name - installed" } else { Ok "$Name - already installed (left alone on -Uninstall)" }
        Repair-PackageDlls $Name $State; return
    }
    Write-Host "  ...  $Name"
    $before = Get-ScoopInstalled
    $what = if ($Source) { $Source } else { $Name }
    if ($NoUpdateScoop) { scoop install $what --no-update-scoop } else { scoop install $what }
    $after = Get-ScoopInstalled
    if ($after -contains $Name) {
        Ok $Name; $script:Changed = $true
        # Записать и зависимости, которые Scoop поставил вместе с пакетом (7zip для far)
        foreach ($n in @($after | Where-Object { $before -notcontains $_ })) {
            if (@($State.Packages) -notcontains $n) { $State.Packages = @($State.Packages) + $n }
            if ($n -ne $Name) { Ok "$n - installed by Scoop as a dependency of $Name" }
        }
        Save-State $State
        Repair-PackageDlls $Name $State -Hints
    } else { Warn "$Name - NOT installed, see the scoop messages above or in the log" }
}
# Каких библиотек не хватает утилитам - по самим .exe, сгруппировано:
# "<Visual C++>|<arch>" или "?|<arch>" -> @{ Redist; Arch; Tools; Dlls }
function Get-DllNeeds {
    param([string[]] $Tools)
    $need = @{}
    foreach ($t in $Tools) {
        $target = Get-ShimTarget $t
        $diag = if ($target -and (Test-Path -LiteralPath $target)) { Get-MissingDlls $target } else { $null }
        if (-not $diag -or -not $diag.Missing.Count) { continue }
        foreach ($dll in $diag.Missing) {
            $rd = $Redists | Where-Object { $dll -match $_.Re } | Select-Object -First 1
            $key = if ($rd) { "$($rd.Name)|$($diag.Arch)" } else { "?|$($diag.Arch)" }
            if (-not $need[$key]) { $need[$key] = @{ Redist = $rd; Arch = $diag.Arch; Tools = @(); Dlls = @() } }
            if ($need[$key].Tools -notcontains $t) { $need[$key].Tools += $t }
            if ($need[$key].Dlls -notcontains $dll) { $need[$key].Dlls += $dll }
        }
    }
    return $need
}
# Visual C++ 2015-2022, которой не хватает утилитам, - поставить сразу
function Install-NeededVc {
    param($Need, $State)
    foreach ($x in @($Need.Values | Where-Object { $_.Redist -and $_.Redist.Auto -and $script:VcFailed -notcontains $_.Arch })) {
        Write-Host "  ..   $($x.Tools -join ', ') ($($x.Arch)): missing $($x.Dlls -join ', ')"
        if (Install-VcRedist $x.Arch $State) { foreach ($t in $x.Tools) { $script:Fixed[$t] = "Visual C++ 2015-2022 $($x.Arch)" } }
    }
}
# Сразу после установки пакета: библиотеки его утилит, и разбор подсказок
# "... suggests installing ..." - прямо под строкой Scoop, а не в конце
function Repair-PackageDlls {
    param([string] $Pkg, $State, [switch] $Hints)
    $tools = @($ToolPkg.Keys | Where-Object { $ToolPkg[$_] -eq $Pkg })
    $need = Get-DllNeeds $tools
    Install-NeededVc $need $State
    if (-not $Hints) { return }
    $mf = Join-Path $ScoopRoot "apps\$Pkg\current\manifest.json"
    if (-not (Test-Path -LiteralPath $mf)) { return }
    $sug = (Get-Content -LiteralPath $mf -Raw | ConvertFrom-Json).suggest
    if (-not $sug) { return }
    $left  = @($need.Values | ForEach-Object { $_.Tools } | Where-Object { -not $script:Fixed[$_] })
    $fixed = @($tools | Where-Object { $script:Fixed[$_] } | ForEach-Object { $script:Fixed[$_] } | Select-Object -Unique)
    foreach ($v in @($sug.PSObject.Properties | ForEach-Object { @($_.Value) })) {
        if ($v -match 'vcredist') {
            $verdict = if ($left.Count) { 'libraries are still missing - see TO DO BY HAND at the end' }
                       elseif ($fixed.Count) { "the script installed what the programs load: $($fixed -join ', ')" }
                       else { 'not needed: the libraries that the programs load are present' }
            # nmap собран в Visual C++ 2019 и требует vc_redist.x86 (nmap.org/book/inst-windows.html);
            # подсказка vcredist2008 в манифесте Scoop устарела
            if ($Pkg -eq 'nmap' -and $v -match 'vcredist2008') { $verdict = "outdated hint, nmap needs Visual C++ 2015-2022 x86 (nmap.org/book/inst-windows.html); $verdict" }
        } else { $verdict = "not needed: an optional separate program (to install it: scoop install $v)" }
        Write-Host "  --   Scoop hint '$v' for ${Pkg}: $verdict" -ForegroundColor Cyan
    }
}

# mtr, nc, ll - ярлыки Scoop на trip, ncat и eza с ключами: работают в
# PowerShell, cmd и clink без -LinuxFirst. Чужой ярлык с тем же именем не
# трогается. Строку args скрипт пишет в .shim сам: так ключ с пробелом
# ("+%F %R:%S") доходит до программы одним аргументом, в кавычках.
function Add-AliasShims {
    param($State)
    foreach ($n in $Aliases.Keys) {
        $a = $Aliases[$n]
        $target = Get-ShimTarget $a.Tool
        if (-not $target) { continue }
        $shim = Join-Path $ShimDir "$n.shim"
        $ours = @($State.Shims) -contains $n
        if ((Test-Path -LiteralPath $shim) -and -not $ours) { Ok "$n - a shim with this name already exists, left alone"; continue }
        if (-not (Test-Path -LiteralPath $shim)) { scoop shim add $n $target 6>$null | Out-Null }
        if (-not (Test-Path -LiteralPath $shim)) { Warn "$n - could not create the shim for $($a.Tool)"; continue }
        $gs = if ($a.Elevate) { Get-GsudoExe } else { $null }
        Write-Shim $shim $target $a.Args $gs
        if (-not $ours) { $State.Shims = @($State.Shims) + $n; Save-State $State; $script:Changed = $true }
        Ok ("$n -> $(if ($gs) { 'gsudo ' })$($a.Tool) $($a.Args)").Trim()
        if ($a.Elevate -and -not $gs) { Warn "$n runs $($a.Tool) without gsudo (gsudo not found): start it in an administrator window" }
    }
    # Ярлыки пакетов (nmap, nping) - через gsudo, если пакет поставил скрипт.
    # scoop update nmap вернёт обычный ярлык; -Update скрипта повысит снова.
    $gs = Get-GsudoExe
    foreach ($n in $ElevateShims.Keys) {
        $shim = Join-Path $ShimDir "$n.shim"
        if (-not (Test-Path -LiteralPath $shim) -or @($State.Packages) -notcontains $ElevateShims[$n]) { continue }
        if (Test-ShimElevated $n) { Ok "$n -> gsudo $n"; continue }
        if (-not $gs) { Warn "$n runs without gsudo (gsudo not found): start it in an administrator window"; continue }
        $text = Get-Content -LiteralPath $shim -Raw
        $argLine = ([regex]::Match($text, 'args\s*=\s*([^\r\n]*)')).Groups[1].Value.Trim()
        Write-Shim $shim (Get-ShimTarget $n) $argLine $gs
        Ok "$n -> gsudo $n (asks for administrator rights itself)"
    }
    # far: всегда с "." - если Far поставил скрипт
    $shim = Join-Path $ShimDir 'far.shim'
    if ((Test-Path -LiteralPath $shim) -and @($State.Packages) -contains 'far') {
        if ((Get-Content -LiteralPath $shim -Raw) -match '(?m)^args\s*=\s*"\."\s*$') { Ok 'far -> opens in the current folder' }
        else { Write-Shim $shim (Get-ShimTarget 'far') '"."' $null; Ok 'far -> opens in the current folder (like mc)'; $script:Changed = $true }
    }
    # $ColorShims - с --color=auto: без ключа GNU grep (сборка
    # mbuilov/grep-windows: "enabled via '--color' option") не раскрашивает;
    # GREP_COLORS задаёт лишь цвет. auto - в конвейер и в файл без цветовых
    # кодов. Ключ - в конец args (у uutils первым шло бы имя утилиты).
    # scoop update вернёт обычный ярлык; -Update скрипта добавит ключ снова.
    # Только для пакетов, которые поставил скрипт.
    foreach ($n in $NoColorShims.Keys) {
        if (@($State.Packages) -notcontains $NoColorShims[$n]) { continue }
        $shim = Join-Path $ShimDir "$n.shim"
        if (-not (Test-Path -LiteralPath $shim)) { continue }
        $text = Get-Content -LiteralPath $shim -Raw
        if ($text -notmatch '(?m)^args\s*=.*\s--color=auto\s*$') { continue }
        $target = ([regex]::Match($text, '(?m)^path\s*=\s*"?([^"\r\n]+)"?')).Groups[1].Value.Trim()
        # Ключ может стоять и единственным (args = --color=auto: у ls.exe из
        # 64-битной сборки uutils имени утилиты в args нет) - пробела перед ним
        # тогда нет (73d322c искал "\s+--color" и молча не снимал его, Win11)
        $argLine = ([regex]::Match($text, '(?m)^args\s*=\s*([^\r\n]*)')).Groups[1].Value -replace '(^|\s+)--color=auto\s*$', ''
        if (-not $target) { continue }
        Write-Shim $shim $target $argLine.Trim() $null
        Ok "$n -> $n (no --color: the classic console shows its color codes as text)"; $script:Changed = $true
    }
    foreach ($n in $ColorShims.Keys) {
        if (@($State.Packages) -notcontains $ColorShims[$n]) { continue }
        $shim = Join-Path $ShimDir "$n.shim"
        if (-not (Test-Path -LiteralPath $shim)) { continue }
        $text = Get-Content -LiteralPath $shim -Raw
        if ($text -match '--colou?r') { Ok "$n -> $n --color=auto"; continue }
        $target = ([regex]::Match($text, '(?m)^path\s*=\s*"?([^"\r\n]+)"?')).Groups[1].Value.Trim()
        if (-not $target) { continue }
        $argLine = ([regex]::Match($text, '(?m)^args\s*=\s*([^\r\n]*)')).Groups[1].Value.Trim()
        Write-Shim $shim $target ("$argLine --color=auto").Trim() $null
        Ok "$n -> $n --color=auto"; $script:Changed = $true
    }
}

# --- Far Manager: плагины и тема -------------------------------------------------
# Папки Far из Scoop: профиль (Profile) Scoop сохраняет между обновлениями -
# туда и кладутся плагины: Far грузит и плагины из папки Plugins профиля
function Get-FarPaths {
    $dir = "$(scoop prefix far 6>$null)".Trim()
    if (-not $dir -or -not (Test-Path -LiteralPath (Join-Path $dir 'Far.exe'))) { return $null }
    return [PSCustomObject]@{ Exe = (Join-Path $dir 'Far.exe'); Plugins = (Join-Path $dir 'Profile\Plugins') }
}
function Test-FarRunning { return [bool](Get-Process -Name far -ErrorAction SilentlyContinue) }
# Far.exe -import/-export: ждать не дольше минуты
function Invoke-Far {
    param([string] $Exe, [string[]] $Arguments)
    $p = Start-Process -FilePath $Exe -ArgumentList $Arguments -PassThru -WindowStyle Hidden
    if (-not $p.WaitForExit(60000)) { try { $p.Kill() } catch { }; return -1 }
    return $p.ExitCode
}
function Expand-7z {
    param([string] $File, [string] $Dest)
    $7z = Join-Path $ShimDir '7z.exe'
    if (-not (Test-Path -LiteralPath $7z)) { return $false }
    & $7z x -y "-o$Dest" $File 2>&1 | Out-Null
    return ($LASTEXITCODE -eq 0)
}
function Get-GitBlobSha {
    param([string] $File)
    $b = [IO.File]::ReadAllBytes($File)
    $h = [Text.Encoding]::ASCII.GetBytes("blob $($b.Length)`0")
    $sha = [Security.Cryptography.SHA1]::Create()
    return (($sha.ComputeHash([byte[]]($h + $b)) | ForEach-Object { $_.ToString('x2') }) -join '')
}
# Плагин: последний релиз на GitHub, файл x64, проверка SHA-256, распаковка в
# Profile\Plugins\<имя>. Папку без метки скрипта (чужую) не трогает.
function Install-FarPlugin {
    param($Plugin, $Far)
    $dest = Join-Path $Far.Plugins $Plugin.Name
    $mark = Join-Path $dest $FarMarker
    if ((Test-Path -LiteralPath $dest) -and -not (Test-Path -LiteralPath $mark)) { Ok "Far plugin $($Plugin.Name) - already there, left alone"; return }
    try {
        $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$($Plugin.Repo)/releases/latest" -TimeoutSec 30
    } catch { Warn "Far plugin $($Plugin.Name): GitHub did not answer - $($_.Exception.Message)"; return }
    $asset = @($rel.assets | Where-Object { $_.name -match $Plugin.Asset }) | Select-Object -First 1
    if (-not $asset) { Warn "Far plugin $($Plugin.Name): no x64 file in release $($rel.tag_name)"; return }
    if ((Test-Path -LiteralPath $mark) -and (Get-Content -LiteralPath $mark -Raw).Trim() -eq $rel.tag_name) {
        Ok "Far plugin $($Plugin.Name) $($rel.tag_name) - up to date"; $script:FarDone += "$($Plugin.Name) $($rel.tag_name)"; return
    }
    if ("$($asset.digest)" -notmatch '^sha256:([0-9a-f]{64})$') { Warn "Far plugin $($Plugin.Name): GitHub gives no SHA-256 for $($asset.name) - not installed"; return }
    $want = $Matches[1]
    $tmp = Join-Path $env:TEMP "ilt-$($Plugin.Name)-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        $file = Join-Path $tmp $asset.name
        Write-Host "  ...  Far plugin $($Plugin.Name) $($rel.tag_name): $($asset.browser_download_url)"
        Invoke-WebRequest -UseBasicParsing -Uri $asset.browser_download_url -OutFile $file -TimeoutSec 300
        $got = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLower()
        if ($got -ne $want) { Warn "Far plugin $($Plugin.Name): SHA-256 does not match ($got, expected $want) - not installed"; return }
        $x = Join-Path $tmp 'x'
        if (-not (Expand-7z $file $x)) { Warn "Far plugin $($Plugin.Name): 7-Zip could not unpack $($asset.name)"; return }
        # Архив с одной папкой внутри - взять её содержимое
        $items = @(Get-ChildItem -LiteralPath $x -Force)
        $src = if ($items.Count -eq 1 -and $items[0].PSIsContainer) { $items[0].FullName } else { $x }
        if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        Copy-Item -Path (Join-Path $src '*') -Destination $dest -Recurse -Force
        Set-Content -LiteralPath $mark -Value $rel.tag_name -Encoding ASCII
        Ok "Far plugin $($Plugin.Name) $($rel.tag_name) -> $dest (SHA-256 checked)"
        $script:FarDone += "$($Plugin.Name) $($rel.tag_name)"
    } catch { Warn "Far plugin $($Plugin.Name): $($_.Exception.Message)" }
    finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
# Тема: один раз. Перед импортом - экспорт всех настроек Far в резервную
# копию: -Uninstall вернёт из неё прежние цвета и настройки.
# Far хранит цвет как COLORREF: AABBGGRR. Файлы темы записаны как AARRGGBB
# (FF4FC1FF - голубые папки #4FC1FF): Far показывал их оранжевыми (#FFC14F),
# синий акцент #0078D4 - оранжевым #D47800. Проверено на Windows 2026-10-30.
# Перед импортом красный и синий меняются местами; цвета с флагом
# fgindex/bgindex - номера палитры консоли, а не RGB, их не трогать.
function Convert-ThemeColors {
    param([string] $File)
    $doc = [xml](Get-Content -LiteralPath $File -Raw -Encoding UTF8)
    foreach ($n in @($doc.SelectNodes('//*[@foreground or @background]'))) {
        $flags = " $($n.GetAttribute('flags')) "
        foreach ($pair in @(@('foreground', 'fgindex'), @('background', 'bgindex'))) {
            $v = $n.GetAttribute($pair[0])
            if ($flags -match " $($pair[1]) ") { continue }
            if ($v -match '^([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})$') {
                $n.SetAttribute($pair[0], ($Matches[1] + $Matches[4] + $Matches[3] + $Matches[2]).ToUpper())
            }
        }
    }
    # Свои цвета ($FarColorOverrides) - в раздел цветов, там же, где Panel.Cursor
    $bgrOf = { param($rgb) if ($rgb -match '^#([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})$') { ('FF' + $Matches[3] + $Matches[2] + $Matches[1]).ToUpper() } }
    $anchor = $doc.SelectSingleNode("//object[@name='Panel.Cursor']")
    # $true - в файле есть раздел цветов и свои цвета вписаны (Install-FarTheme
    # предупреждает, если ни в одном файле темы его не нашлось)
    $script:OverridesApplied = $script:OverridesApplied -or [bool]$anchor
    if ($anchor) {
        foreach ($name in $FarColorOverrides.Keys) {
            $o = $FarColorOverrides[$name]
            $n = $doc.SelectSingleNode("//object[@name='$name']")
            if (-not $n) { $n = $doc.CreateElement('object'); $n.SetAttribute('name', $name); $n.SetAttribute('flags', 'inherit'); [void]$anchor.ParentNode.AppendChild($n) }
            $flags = " $($n.GetAttribute('flags')) "
            if ($o.Back) { $n.SetAttribute('background', (& $bgrOf $o.Back)); if ($flags -match ' bgindex ') { $n.SetAttribute('flags', ($flags -replace ' bgindex ', ' ').Trim()) } }
            if ($o.Text) { $flags = " $($n.GetAttribute('flags')) "; $n.SetAttribute('foreground', (& $bgrOf $o.Text)); if ($flags -match ' fgindex ') { $n.SetAttribute('flags', ($flags -replace ' fgindex ', ' ').Trim()) } }
        }
    }
    $doc.Save($File)
}
# Тема: один раз на версию. Перед первым импортом - экспорт всех настроек Far
# в резервную копию: -Uninstall вернёт из неё прежние цвета и настройки.
# Заново - когда у автора поменялись файлы темы ($State.FarThemeKey - их git
# хэши) или ревизия скрипта ($FarThemeRev); резервная копия не меняется. Свои
# правки цветов в Far между этими событиями -Update не трогает.
# Возвращает @{ Src = откуда файлы (или $null); Fresh = тема поставлена сейчас }
function Get-FarThemeUrl { param($Src, [string] $File) return "https://raw.githubusercontent.com/$($FarTheme.Repo)/$($Src.Ref)/$($FarTheme.Dir)/$File" }
function Install-FarTheme {
    param($Far, $State)
    $src = Get-FarThemeSource
    if (-not $src) {
        if ($State.FarTheme) { Ok "Far theme $($FarTheme.Name) - GitHub did not answer, the installed theme stays"; return @{ Src = $null; Fresh = $false } }
        $src = $FarTheme.Fallback
    }
    $key = Get-FarThemeKey $src
    # Тема от прежней версии скрипта, без записи о хэшах: та была закреплена на
    # Fallback - считать, что стоит она
    if ($State.FarTheme -and [int]$State.FarThemeRev -ge $FarThemeRev -and -not $State.FarThemeKey) {
        Set-JsonProp $State 'FarThemeKey' (Get-FarThemeKey $FarTheme.Fallback); Save-State $State
    }
    if ($State.FarTheme -and [int]$State.FarThemeRev -ge $FarThemeRev -and $State.FarThemeKey -eq $key) {
        Ok "Far theme $($FarTheme.Name) - already applied (the author's current version)"; $script:FarDone += "theme $($FarTheme.Name)"
        return @{ Src = $src; Fresh = $false }
    }
    $authorNew = $State.FarTheme -and $State.FarThemeKey -and $State.FarThemeKey -ne $key
    $tmp = Join-Path $env:TEMP "ilt-theme-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        $files = @()
        $script:OverridesApplied = $false
        foreach ($f in $FarTheme.Files) {
            $out = Join-Path $tmp $f
            Invoke-WebRequest -UseBasicParsing -Uri (Get-FarThemeUrl $src $f) -OutFile $out -TimeoutSec 60
            if ((Get-GitBlobSha $out) -ne $src.Sha[$f]) { Warn "Far theme: $f does not match its git hash - theme not applied"; return $null }
            Convert-ThemeColors $out
            $files += $out
        }
        if (-not $script:OverridesApplied) { Warn "Far theme: no Panel.Cursor in the author's files - own colors ($(@($FarColorOverrides.Keys) -join ', ')) not applied, the author's colors are used" }
        if (-not (Test-Path $Home2)) { New-Item -ItemType Directory -Force -Path $Home2 | Out-Null }
        $backup = Join-Path $Home2 'far-before.farconfig'
        if (-not $State.FarTheme) {
            if ((Invoke-Far $Far.Exe @('-export', "`"$backup`"")) -ne 0 -or -not (Test-Path -LiteralPath $backup)) {
                Warn 'Far theme: could not back up the current Far settings - theme not applied'; return $null
            }
        }
        foreach ($f in $files) {
            if ((Invoke-Far $Far.Exe @('-import', "`"$f`"")) -ne 0) { Warn "Far theme: Far did not import $(Split-Path -Leaf $f)"; return $null }
        }
        $fixOnly = [bool]$State.FarTheme
        $State.FarTheme = $true; $State.FarThemeBgr = $true; $State.FarThemeRev = $FarThemeRev
        Set-JsonProp $State 'FarThemeKey' $key; Save-State $State
        if ($authorNew) { Ok "Far theme $($FarTheme.Name): the author's new version applied, own colors on top ($(@($FarColorOverrides.Keys) -join ', '))" }
        elseif ($fixOnly) { Ok "Far theme $($FarTheme.Name): re-imported (colors in Far's order, own colors: $(@($FarColorOverrides.Keys) -join ', '))" }
        else { Ok "Far theme $($FarTheme.Name) applied (previous settings saved: $backup)" }
        $script:FarDone += "theme $($FarTheme.Name)"
        return @{ Src = $src; Fresh = $true }
    } catch { Warn "Far theme: $($_.Exception.Message)"; return $null }
    finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
# Схема FarColorer: .hrd в Plugins\FarColorer\base\hrd\rgb и запись в
# catalog.xml перед </hrd-sets>, между своими метками. FarColorer лежит в
# папке программы, а scoop update far её заменяет - поэтому ставится заново,
# когда файла или записи нет, и когда тема поставлена сейчас (новая версия
# автора); иначе не трогается - свои правки в .hrd живут до этого. Повторно
# запись не дублируется.
function Get-ColorerPaths {
    param($Far)
    $base = Join-Path (Split-Path -Parent $Far.Exe) 'Plugins\FarColorer\base'
    return [PSCustomObject]@{
        Catalog = (Join-Path $base 'catalog.xml')
        Hrd     = (Join-Path $base "hrd\rgb\$($FarTheme.Colorer.Scheme).hrd")
    }
}
function Remove-ColorerBlock {
    param([string] $Text)
    return [regex]::Replace($Text, "(?s)\r?\n[ \t]*$([regex]::Escape($ColorerBegin)).*?$([regex]::Escape($ColorerEnd))", '')
}
function Install-FarColorerScheme {
    param($Far, $State, $Theme)
    $c = Get-ColorerPaths $Far
    if (-not (Test-Path -LiteralPath $c.Catalog)) { Warn "FarColorer not found ($($c.Catalog)) - editor syntax colors not installed"; return }
    $fresh = $Theme -and $Theme.Fresh
    $registered = (Test-Path -LiteralPath $c.Hrd) -and ([IO.File]::ReadAllText($c.Catalog)).Contains($ColorerBegin)
    if (-not $fresh -and $registered -and $State.FarColorer) {
        Ok "FarColorer scheme $($FarTheme.Colorer.Scheme) - installed, left as is"
        # Включение - один раз; заново только вместе с новой темой
        if (-not $State.FarColorerBefore) { Enable-FarColorerScheme $Far $State }
        return
    }
    $src = if ($Theme -and $Theme.Src) { $Theme.Src } else { $FarTheme.Fallback }
    $f = $FarTheme.Colorer.File
    $tmp = Join-Path $env:TEMP "ilt-hrd-$([guid]::NewGuid().ToString('N')).hrd"
    try {
        Invoke-WebRequest -UseBasicParsing -Uri (Get-FarThemeUrl $src $f) -OutFile $tmp -TimeoutSec 60
        if ((Get-GitBlobSha $tmp) -ne $src.Sha[$f]) { Warn "FarColorer scheme: $f does not match its git hash - not installed"; return }
        $dir = Split-Path -Parent $c.Hrd
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        # Подсветка строки ярче: back у def:HorzCross и def:VertCross
        $hrd = [IO.File]::ReadAllText($tmp)
        $crossRx = '(<assign\s+name="def:(?:Horz|Vert)Cross"[^>]*?\bback=")#[0-9A-Fa-f]{6}'
        if (-not [regex]::IsMatch($hrd, $crossRx)) { Warn "FarColorer scheme: no def:HorzCross/VertCross with back=#... in the author's $f - current line color $ColorerCrossBack not applied" }
        $hrd = [regex]::Replace($hrd, $crossRx, "`${1}$ColorerCrossBack")
        # Фон текста в редакторе - как у панелей: back у def:Text
        $textRx = '(<assign\s+name="def:Text"[^>]*?\bback=")#[0-9A-Fa-f]{6}'
        if (-not [regex]::IsMatch($hrd, $textRx)) { Warn "FarColorer scheme: no def:Text with back=#... in the author's $f - editor background $FarPanelBack not applied" }
        $hrd = [regex]::Replace($hrd, $textRx, "`${1}$FarPanelBack")
        [IO.File]::WriteAllText($c.Hrd, $hrd)
        $name = $FarTheme.Colorer.Scheme
        $text = Remove-ColorerBlock ([IO.File]::ReadAllText($c.Catalog))
        if ($text -notmatch '(\s*)</hrd-sets>') { Warn "FarColorer scheme: no </hrd-sets> in $($c.Catalog) - not registered"; return }
        $block = @("        $ColorerBegin",
                   "        <hrd class=`"rgb`" name=`"$name`" description=`"$name (theming-far)`">",
                   "            <location link=`"hrd/rgb/$name.hrd`"/>",
                   '        </hrd>',
                   "        $ColorerEnd") -join "`r`n"
        $text = [regex]::Replace($text, '(\s*)</hrd-sets>', { param($m) "`r`n$block$($m.Groups[1].Value)</hrd-sets>" }, 1)
        [IO.File]::WriteAllText($c.Catalog, $text)
        Ok "FarColorer scheme $name -> $($c.Hrd) (git hash checked), registered in catalog.xml"
        $script:FarDone += "editor colors $name"
        if (-not $State.FarColorer) { $State.FarColorer = $true; Save-State $State }
        # Включение: новая тема или ещё не включали. После scoop update far
        # (файла не было) - нет: оно в профиле Far и не потерялось
        if ($fresh -or -not $State.FarColorerBefore) { Enable-FarColorerScheme $Far $State }
    } catch { Warn "FarColorer scheme: $($_.Exception.Message)" }
    finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
}
function Remove-FarColorerScheme {
    param($Far)
    $c = Get-ColorerPaths $Far
    $done = $false
    if (Test-Path -LiteralPath $c.Catalog) {
        $text = [IO.File]::ReadAllText($c.Catalog)
        $new = Remove-ColorerBlock $text
        if ($new -ne $text) { [IO.File]::WriteAllText($c.Catalog, $new); $done = $true }
    }
    if (Test-Path -LiteralPath $c.Hrd) { Remove-Item -LiteralPath $c.Hrd -Force -ErrorAction SilentlyContinue; $done = $true }
    if ($done) { Ok 'removed: FarColorer scheme'; return 'FarColorer scheme' }
    return $null
}
# Настройки Far из раздела generalconfig: Interface.VirtualTerminalRendering
# (VT-вывод: без него Far сводит 24-битные цвета темы к 16 цветам консоли) и
# System.AutoSaveSetup (по умолчанию false: без Shift+F9 настройки при выходе
# не сохраняются - far/config.cpp). Файл для -import собирается из выгрузки
# самого Far (-export): тот же корень и тот же раздел, в разделе - одна
# настройка. Формат строки проверен на Far 3.0.6699 (2026-10-30):
# <setting key="Interface" name="VirtualTerminalRendering" type="qword" value="0000000000000001"/>
function Get-FarSetting {
    param($Far, [string] $Key, [string] $Name)
    $exp = Join-Path $env:TEMP "ilt-far-$([guid]::NewGuid().ToString('N')).farconfig"
    try {
        if ((Invoke-Far $Far.Exe @('-export', "`"$exp`"")) -ne 0 -or -not (Test-Path -LiteralPath $exp)) { return $null }
        $doc = [xml](Get-Content -LiteralPath $exp -Raw -Encoding UTF8)
        $node = $doc.SelectSingleNode("//setting[@key='$Key' and @name='$Name']")
        return [PSCustomObject]@{ Doc = $doc; Node = $node; Value = $(if ($node) { $node.value } else { $null }) }
    } catch { return $null }
    finally { Remove-Item -LiteralPath $exp -Force -ErrorAction SilentlyContinue }
}
function Set-FarSetting {
    param($Far, $Current, [string] $Key, [string] $Name, [string] $Value, [string] $Type = 'qword')
    $doc = $Current.Doc
    $root = $doc.DocumentElement
    $sec = if ($Current.Node) { $Current.Node.ParentNode } else { $root.SelectSingleNode('generalconfig') }
    if (-not $sec) { return $false }
    foreach ($c in @($root.ChildNodes)) { if ($c -ne $sec) { [void]$root.RemoveChild($c) } }
    foreach ($c in @($sec.ChildNodes)) { [void]$sec.RemoveChild($c) }
    $n = $doc.CreateElement('setting')
    foreach ($a in @(@('key', $Key), @('name', $Name), @('type', $Type), @('value', $Value))) { $n.SetAttribute($a[0], $a[1]) }
    [void]$sec.AppendChild($n)
    $file = Join-Path $env:TEMP "ilt-far-set-$([guid]::NewGuid().ToString('N')).farconfig"
    try {
        $doc.Save($file)
        if ((Invoke-Far $Far.Exe @('-import', "`"$file`"")) -ne 0) { return $false }
    } finally { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
    $after = Get-FarSetting $Far $Key $Name
    return ($after -and $after.Value -eq $Value)
}
# Задать qword-настройку один раз; прежнее значение - в state.json для отката.
# Значения нет в выгрузке - у Far значение по умолчанию: Default (far/config.cpp).
$On = '0000000000000001'; $Off = '0000000000000000'
$FarSettings = [ordered]@{
    VT       = @{ Key = 'Interface'; Name = 'VirtualTerminalRendering'; Default = $Off; Value = $On
                  Manual = 'Turn on VT rendering in Far: F9 > Options > Interface settings > [x] Use Virtual Terminal for rendering > OK, then Shift+F9 to save' }
    AutoSave = @{ Key = 'System'; Name = 'AutoSaveSetup'; Default = $Off; Value = $On
                  Manual = 'Turn on saving settings on exit in Far: F9 > Options > System settings > [x] Auto save setup > OK, then Shift+F9' }
    # Редактор (F4); всё это - и в F9 > Options > Editor settings
    LineNumbers = @{ Key = 'Editor'; Name = 'ShowLineNumbers'; Default = $Off; Value = $On
                  Manual = 'Editor line numbers: F9 > Options > Editor settings > [x] Show line numbers' }
    ScrollBar   = @{ Key = 'Editor'; Name = 'ShowScrollBar'; Default = $Off; Value = $On
                  Manual = 'Editor scrollbar: F9 > Options > Editor settings > [x] Show scrollbar' }
    AutoIndent  = @{ Key = 'Editor'; Name = 'AutoIndent'; Default = $Off; Value = $On
                  Manual = 'Editor auto indent: F9 > Options > Editor settings > [x] Auto indent' }
    BeyondEOL   = @{ Key = 'Editor'; Name = 'EditorCursorBeyondEOL'; Default = $On; Value = $Off
                  Manual = 'Editor cursor stops at end of line: F9 > Options > Editor settings > [ ] Cursor beyond end of line' }
    # 1 = EXPAND_NEWTABS: новая табуляция - пробелами; старые табуляции в файле не трогаются
    ExpandTabs  = @{ Key = 'Editor'; Name = 'ExpandTabs'; Default = $Off; Value = $On
                  Manual = 'Editor Tab as spaces: F9 > Options > Editor settings > Expand tabs: Expand newly entered tabs to spaces' }
    # Меню дисков (Alt+F1/Alt+F2): метка тома рядом с буквой (просьба
    # пользователя 2026-11-21). DriveMenuMode - набор флагов (far/config.hpp,
    # DRIVE_SHOW_*), по умолчанию TYPE|PLUGINS|SIZE_FLOAT|CDROM = 0x1C1. Bit -
    # включить только этот флаг (DRIVE_SHOW_LABEL = 4), остальные столбцы
    # пользователя не трогать; откат снимает только его. В самом меню то же
    # даёт Ctrl+3 (ещё раз - имя из Проводника, третий раз - скрыть).
    DriveLabel  = @{ Key = 'System'; Name = 'DriveMenuMode'; Default = '00000000000001c1'; Bit = 4
                  Manual = 'Drive menu volume labels in Far: Alt+F1, then Ctrl+3 (or F9 there > [x] Show label), then Shift+F9' }
    # Метка тома в приглашении командной строки: "[MYDISK] C:\path>" (просьба
    # пользователя 2026-11-21). Своего кода для метки у Far нет (far/cmdline.cpp,
    # CommandLine::GetPrompt), но в формате он сначала подставляет переменные
    # окружения, потом коды $; цвета - из самого формата, до подстановки.
    # (TFFEA00) - ярко-жёлтый (Material Yellow A400, как "!" в oh-my-posh),
    # () - обычный цвет. Переменную задаёт макрос $FarPromptMacro. Type text -
    # строковая настройка. Свой формат пользователя (не $p$g по умолчанию) не
    # трогается - Keep; тогда и UsePromptFormat не включается (Needs).
    Prompt      = @{ Key = 'Cmdline'; Name = 'PromptFormat'; Type = 'text'; Default = '$p$g'; Value = '(TFFEA00)%WLT_FARLABEL%()$p$g'; Keep = $true
                  Manual = 'Volume label in the Far command line: F9 > Options > Command line settings > Set command line prompt format: (TFFEA00)%WLT_FARLABEL%()$p$g' }
    PromptOn    = @{ Key = 'Cmdline'; Name = 'UsePromptFormat'; Default = $Off; Value = $On; Needs = 'Prompt'
                  Manual = 'Volume label in the Far command line: F9 > Options > Command line settings > [x] Set command line prompt format' }
}
# Значение для сообщения: число для qword, как есть для text
function Format-FarValue { param($S, [string] $V) if ($S.Type -eq 'text') { return $V } else { return [Convert]::ToInt64($V, 16) } }
function Enable-FarSetting {
    param($Far, $State, [string] $Id)
    $s = $FarSettings[$Id]
    $prop = "Far${Id}Before"
    if (-not $State.PSObject.Properties[$prop]) { $State | Add-Member -NotePropertyName $prop -NotePropertyValue $null }
    if ($State.$prop) { Ok "Far $($s.Key).$($s.Name) - already handled"; return }
    if ($s.Needs -and -not $State."Far$($s.Needs)Before") { return }
    $type = if ($s.Type) { $s.Type } else { 'qword' }
    $cur = Get-FarSetting $Far $s.Key $s.Name
    if (-not $cur) { Add-Step 50 $s.Manual; return }
    $before = if ($cur.Value) { $cur.Value } else { $s.Default }
    if ($s.Keep -and $before -ne $s.Default -and $before -ne $s.Value) { Ok "Far $($s.Key).$($s.Name) - yours ($before), left alone"; return }
    $want = if ($s.Bit) { '{0:x16}' -f ([Convert]::ToInt64($before, 16) -bor $s.Bit) } else { $s.Value }
    if ($before -eq $want) {
        Ok "Far $($s.Key).$($s.Name) - already $(Format-FarValue $s $want)"
    } elseif (Set-FarSetting $Far $cur $s.Key $s.Name $want $type) {
        Ok "Far $($s.Key).$($s.Name) = $(Format-FarValue $s $want)"; $script:FarDone += "$($s.Key).$($s.Name)"
    } else { Add-Step 50 $s.Manual; return }
    $State.$prop = $before; Save-State $State
}
function Restore-FarSetting {
    param($Far, $State, [string] $Id)
    $s = $FarSettings[$Id]
    $before = $State."Far${Id}Before"
    if (-not $before) { return $null }
    if ($s.Bit) {
        # Флаг был у пользователя ещё до скрипта - не снимать
        if ([Convert]::ToInt64($before, 16) -band $s.Bit) { return $null }
    } elseif ($before -eq $s.Value) { return $null }
    $cur = Get-FarSetting $Far $s.Key $s.Name
    if (-not $cur) { return $null }
    $curV = if ($cur.Value) { $cur.Value } else { $s.Default }
    # Флаг - снять только его, прочие столбцы оставить как есть
    $back = if ($s.Bit) { '{0:x16}' -f ([Convert]::ToInt64($curV, 16) -band -bnot [int64]$s.Bit) } else { $before }
    if ($curV -eq $back) { return $null }
    $type = if ($s.Type) { $s.Type } else { 'qword' }
    if (Set-FarSetting $Far $cur $s.Key $s.Name $back $type) { Ok "Far $($s.Key).$($s.Name) set back to $(Format-FarValue $s $back)"; return "Far $($s.Key).$($s.Name)" }
    Warn "Far $($s.Key).$($s.Name): could not set it back to $(Format-FarValue $s $back)"
    return $null
}
# Настройки FarColorer тоже выгружаются Far (-export) - формат проверен на
# 3.0.6699 (2026-10-30):
#   <раздел><plugin guid="D2F36B62-..."><hierarchicalconfig>
#     <key name="D2F36B62-..." description="FarColorer">
#       <value name="TrueMod" type="qword" value="0000000000000001"/>
#       <value name="HrdNameTm" type="text" value="FarDark2026"/>
# Раздел(ы) с <plugin> берутся из выгрузки; в файле для -import остаются
# только они, а в них - один FarColorer с нужными значениями.
$ColorerGuid = 'D2F36B62-A470-418D-83A3-ED7A3710E5B5'
function Get-FarExport {
    param($Far)
    $exp = Join-Path $env:TEMP "ilt-far-$([guid]::NewGuid().ToString('N')).farconfig"
    try {
        if ((Invoke-Far $Far.Exe @('-export', "`"$exp`"")) -ne 0 -or -not (Test-Path -LiteralPath $exp)) { return $null }
        return [xml](Get-Content -LiteralPath $exp -Raw -Encoding UTF8)
    } catch { return $null }
    finally { Remove-Item -LiteralPath $exp -Force -ErrorAction SilentlyContinue }
}
# Что скрипт задаёт в FarColorer. CrossDraw/CrossStyle - подсветка текущей
# строки ("крест"), src/FarEditor.h: CrossDraw 0 выкл, 1 всегда, 2 если
# включено в схеме; CrossStyle 1 столбец, 2 строка, 3 оба
$ColorerWanted = [ordered]@{
    TrueMod    = @('qword', '0000000000000001')
    HrdNameTm  = @('text',  $FarTheme.Colorer.Scheme)
    CrossDraw  = @('qword', '0000000000000001')
    CrossStyle = @('qword', '0000000000000002')
}
function Get-ColorerValues {
    param($Doc)
    $out = @{}
    foreach ($n in $ColorerWanted.Keys) {
        $v = $Doc.DocumentElement.SelectSingleNode("pluginsconfig/plugin[@guid='$ColorerGuid']/hierarchicalconfig/key/value[@name='$n']")
        $out[$n] = if ($v) { $v.value } else { $null }
    }
    return $out
}
# $Values: имя -> @(тип, значение)
function Set-ColorerValues {
    param($Far, $Doc, [hashtable] $Values)
    # Far при -import читает настройки плагинов только из farconfig/pluginsconfig
    # (far/configdb.cpp, config_provider::Import). Узлы plugin есть и в
    # pluginhotkeys, а в свежем профиле pluginsconfig пуст - искать раздел по
    # //plugin нельзя: настройки уходили не туда. В файле импорта - только он.
    $root = $Doc.DocumentElement
    $pc = $root.SelectSingleNode('pluginsconfig')
    if (-not $pc) { $pc = $Doc.CreateElement('pluginsconfig') }
    foreach ($c in @($root.ChildNodes)) { [void]$root.RemoveChild($c) }
    [void]$root.AppendChild($pc)
    foreach ($c in @($pc.ChildNodes)) { [void]$pc.RemoveChild($c) }
    $pl = $Doc.CreateElement('plugin'); $pl.SetAttribute('guid', $ColorerGuid)
    $hc = $Doc.CreateElement('hierarchicalconfig')
    $k = $Doc.CreateElement('key'); $k.SetAttribute('name', $ColorerGuid); $k.SetAttribute('description', 'FarColorer')
    foreach ($name in $Values.Keys) {
        $v = $Doc.CreateElement('value')
        $v.SetAttribute('name', $name); $v.SetAttribute('type', $Values[$name][0]); $v.SetAttribute('value', $Values[$name][1])
        [void]$k.AppendChild($v)
    }
    [void]$hc.AppendChild($k); [void]$pl.AppendChild($hc); [void]$pc.AppendChild($pl)
    $file = Join-Path $env:TEMP "ilt-far-colorer-$([guid]::NewGuid().ToString('N')).farconfig"
    try {
        $Doc.Save($file)
        if ((Invoke-Far $Far.Exe @('-import', "`"$file`"")) -ne 0) { return $false }
    } finally { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
    $after = Get-FarExport $Far
    if (-not $after) { return $false }
    $got = Get-ColorerValues $after
    foreach ($name in $Values.Keys) { if ($got[$name] -ne $Values[$name][1]) { return $false } }
    return $true
}
function Enable-FarColorerScheme {
    param($Far, $State)
    $name = $FarTheme.Colorer.Scheme
    $manual = "Turn on the editor syntax colors: in Far press Alt+Shift+F9 > FarColorer, tick [x] TrueMod Enabled, in 'TrueMod color style' pick '$name (theming-far)', set [x] Cross with style 'horizontal', press OK"
    $doc = Get-FarExport $Far
    if (-not $doc) { Add-Step 50 $manual; return }
    $before = Get-ColorerValues $doc
    $todo = [ordered]@{}
    foreach ($k in $ColorerWanted.Keys) { if ($before[$k] -ne $ColorerWanted[$k][1]) { $todo[$k] = $ColorerWanted[$k] } }
    if (-not $todo.Count) {
        Ok "FarColorer: TrueMod, style $name, current line highlight - already on"
    } elseif (Set-ColorerValues $Far $doc $todo) {
        Ok "FarColorer: $(@($todo.Keys) -join ', ') set (TrueMod, style $name, current line highlight)"
        $script:FarDone += "editor style $name"
    } else { Add-Step 50 $manual; return }
    # Прежние значения для отката: по каждому ключу один раз
    if (-not $State.FarColorerBefore) { $State.FarColorerBefore = [PSCustomObject]@{} }
    foreach ($k in $ColorerWanted.Keys) {
        if (-not $State.FarColorerBefore.PSObject.Properties[$k]) {
            $State.FarColorerBefore | Add-Member -NotePropertyName $k -NotePropertyValue $before[$k]
        }
    }
    Save-State $State
}
# Режимы панелей Far: имя файла целиком, без расширения в отдельном столбике
# ("Set-LogonBackground.ps1", а не "Set-LogonBackground   ps1") - просьба
# пользователя 2026-12-10. Это флаг PVS_ALIGNEXTENSIONS = 2 (far/panel.hpp) в
# Flags каждого режима; F9 > Options > File panel modes > [ ] Align file
# extensions. Режимы лежат отдельно от generalconfig: farconfig/panelmodes/
# hierarchicalconfig/key name="0".."9"/value Flags (far/config.cpp,
# ReadPanelModes; far/configdb.cpp - -import дописывает ключи, а не заменяет
# раздел). Нет ключа - у режима флаги по умолчанию (ResetViewModes):
# 0 Alternative full, 1 Brief, 3 Full, 6 Descriptions, 8 File owners, 9 File
# links - 2; 5 Detailed, 7 Long descriptions - 3; 2 Medium, 4 Wide - 0. Режим
# с флагами не по умолчанию пользователь менял сам - его скрипт не трогает.
$FarPanelModeDefaults = @(2, 2, 0, 2, 0, 3, 2, 3, 2, 2)
$PvsAlignExtensions = 2
function Get-PanelModeFlags {
    param($Doc)
    $out = @{}
    for ($i = 0; $i -lt $FarPanelModeDefaults.Count; $i++) {
        $k = $Doc.DocumentElement.SelectSingleNode("panelmodes/hierarchicalconfig/key[@name='$i']")
        if (-not $k) { continue }
        $v = $k.SelectSingleNode("value[@name='Flags']")
        $out["$i"] = if ($v) { [Convert]::ToInt64($v.value, 16) } else { [int64]0 }
    }
    return $out
}
function Set-PanelModeFlags {
    param($Far, $Doc, [hashtable] $Flags)
    $root = $Doc.DocumentElement
    foreach ($c in @($root.ChildNodes)) { [void]$root.RemoveChild($c) }
    $pm = $Doc.CreateElement('panelmodes'); $hc = $Doc.CreateElement('hierarchicalconfig')
    foreach ($i in $Flags.Keys) {
        $k = $Doc.CreateElement('key'); $k.SetAttribute('name', $i)
        $v = $Doc.CreateElement('value')
        $v.SetAttribute('name', 'Flags'); $v.SetAttribute('type', 'qword'); $v.SetAttribute('value', ('{0:x16}' -f [int64]$Flags[$i]))
        [void]$k.AppendChild($v); [void]$hc.AppendChild($k)
    }
    [void]$pm.AppendChild($hc); [void]$root.AppendChild($pm)
    $file = Join-Path $env:TEMP "ilt-far-modes-$([guid]::NewGuid().ToString('N')).farconfig"
    try {
        $Doc.Save($file)
        if ((Invoke-Far $Far.Exe @('-import', "`"$file`"")) -ne 0) { return $false }
    } finally { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
    $after = Get-FarExport $Far
    if (-not $after) { return $false }
    $got = Get-PanelModeFlags $after
    foreach ($i in $Flags.Keys) { if ($got[$i] -ne [int64]$Flags[$i]) { return $false } }
    return $true
}
function Disable-FarAlignExtensions {
    param($Far, $State)
    if ($State.PSObject.Properties['FarPanelModesBefore'] -and $null -ne $State.FarPanelModesBefore) { Ok 'Far panel modes: full file names - already handled'; return }
    $manual = 'Far: full file names in the panels: F9 > Options > File panel modes > each mode > [ ] Align file extensions, then Shift+F9'
    $doc = Get-FarExport $Far
    if (-not $doc) { Add-Step 50 $manual; return }
    $cur = Get-PanelModeFlags $doc
    $before = [ordered]@{}; $want = @{}
    for ($i = 0; $i -lt $FarPanelModeDefaults.Count; $i++) {
        $f = if ($cur.ContainsKey("$i")) { $cur["$i"] } else { [int64]$FarPanelModeDefaults[$i] }
        if ($f -ne $FarPanelModeDefaults[$i]) { continue }      # свой режим пользователя
        if (-not ($f -band $PvsAlignExtensions)) { continue }
        $before["$i"] = $f; $want["$i"] = $f -band -bnot [int64]$PvsAlignExtensions
    }
    if ($want.Count -and -not (Set-PanelModeFlags $Far $doc $want)) { Add-Step 50 $manual; return }
    $State | Add-Member -NotePropertyName FarPanelModesBefore -NotePropertyValue ([pscustomobject]$before) -Force; Save-State $State
    if ($want.Count) { Ok "Far panel modes: full file names, extensions not aligned ($($want.Count) modes)"; $script:FarDone += 'panel modes' }
    else { Ok 'Far panel modes: full file names - already so' }
}
function Restore-FarAlignExtensions {
    param($Far, $State)
    if (-not $State.PSObject.Properties['FarPanelModesBefore'] -or $null -eq $State.FarPanelModesBefore) { return $null }
    $before = @{}
    foreach ($p in $State.FarPanelModesBefore.PSObject.Properties) { $before[$p.Name] = [int64]$p.Value }
    $State.PSObject.Properties.Remove('FarPanelModesBefore'); Save-State $State
    if (-not $before.Count) { return $null }
    $doc = Get-FarExport $Far
    if (-not $doc) { Warn 'Far panel modes: could not read them, not set back'; return $null }
    $cur = Get-PanelModeFlags $doc
    $back = @{}
    # Вернуть только режимы, которые остались такими, какими их сделал скрипт
    foreach ($i in $before.Keys) {
        $f = if ($cur.ContainsKey($i)) { $cur[$i] } else { [int64]$FarPanelModeDefaults[[int]$i] }
        if ($f -eq ($before[$i] -band -bnot [int64]$PvsAlignExtensions)) { $back[$i] = $before[$i] }
    }
    if (-not $back.Count) { return $null }
    if (Set-PanelModeFlags $Far $doc $back) { Ok 'Far panel modes: extensions aligned again'; return 'Far panel modes' }
    Warn 'Far panel modes: could not set them back'
    return $null
}
function Enable-FarVt {
    param($Far, $State)
    foreach ($id in $FarSettings.Keys) { Enable-FarSetting $Far $State $id }
    Disable-FarAlignExtensions $Far $State
}
function Install-FarExtras {
    param($State)
    $far = Get-FarPaths
    if (-not $far) { return }
    if (Test-FarRunning) {
        Warn 'Far Manager is running - plugins and theme are not installed. Close Far and run the script again.'
        # Ярлыкам запущенный Far не мешает
        if (@($State.Packages) -contains 'far') { Install-FarDesktopLink $State }
        return
    }
    foreach ($p in $FarPlugins) { Install-FarPlugin $p $far }
    $theme = Install-FarTheme $far $State
    Install-FarColorerScheme $far $State $theme
    Enable-FarVt $far $State
    if (@($State.Packages) -contains 'far') { Install-FarLastDir $far $State; Install-FarDesktopLink $State }
}
# Ярлыки Far на рабочем столе: Far4Pwsh (PowerShell) и Far4CMD (cmd). Оба
# запускают не Far.exe, а оболочку: после выхода из Far (F10) окно остаётся,
# и оболочка - в папке, где был Far. Far.exe напрямую закрыл бы окно вместе с
# собой. PowerShell зовёт функцию far из профиля. В cmd макрос doskey far
# срабатывает только на набранное руками, не на /k, поэтому ярлык cmd сам
# выполняет те же команды, что макрос (Set-CmdMacros). Значок - из
# scoop\apps\far\current\Far.exe: путь current Scoop переводит на новую
# версию. Ярлык с тем же именем, но не наш (нет в State.FarDesktopLinks), не
# трогается. "Far Manager.lnk" - имя до 2026-10-31 (State.FarDesktopLink).
$FarLegacyLink = 'Far Manager.lnk'
# Панели при старте (просьба пользователя 2026-11-27): левая (активная) - корень
# системного диска, правая - первый другой локальный диск (D:, E:...), если он
# есть. Ярлык стартует в корне системного диска, ярлык Scoop far сам даёт "."
# первым путём, второй путь - пассивная панель. Диски - на момент создания
# ярлыка. Rev в описании: -Update переписывает свой ярлык старой версии, если
# он на месте (удалённый не возвращает).
$FarLinkRev = 2
function Get-FarSecondDrive {
    $sys = "$env:SystemDrive\"
    $d = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady -and $_.RootDirectory.FullName -ne $sys } |
           Sort-Object { $_.Name } | Select-Object -First 1)
    if ($d.Count) { return $d[0].RootDirectory.FullName }
    return ''
}
function Get-FarDesktopLinks {
    $f = '%TEMP%\far-lastdir.txt'
    $second = Get-FarSecondDrive
    $farArg = if ($second) { " $second" } else { '' }
    $cmdArgs = "/k set `"FAR_LASTDIR_FILE=$f`" & del `"$f`" 2>nul & `"$ShimDir\far.exe`"$farArg & set `"FAR_LASTDIR_FILE=`" & if exist `"$f`" for /f `"usebackq delims=`" %d in (`"$f`") do cd /d `"%d`""
    return [ordered]@{
        'Far4Pwsh.lnk' = @{ Exe = 'System32\WindowsPowerShell\v1.0\powershell.exe'; Args = "-NoExit -Command far$farArg"; Desc = "Far Manager in PowerShell (Install-LinuxTools, rev $FarLinkRev)" }
        'Far4CMD.lnk'  = @{ Exe = 'System32\cmd.exe'; Args = $cmdArgs; Desc = "Far Manager in cmd (Install-LinuxTools, rev $FarLinkRev)" }
    }
}
function Install-FarDesktopLink {
    param($State)
    $far = Join-Path $ScoopRoot 'apps\far\current\Far.exe'
    if (-not (Test-Path -LiteralPath $far)) { return }
    $desk = [Environment]::GetFolderPath('Desktop')
    if (-not $State.PSObject.Properties['FarDesktopLinks']) { $State | Add-Member -NotePropertyName FarDesktopLinks -NotePropertyValue @() }
    # Старый ярлык скрипта - заменяется двумя новыми. Свой он, если так
    # записано в state.json или в его описании стоит метка скрипта
    # (Description 'Far Manager (Install-LinuxTools)'): запись могла пропасть
    # при -Uninstall -WithFar и повторной установке.
    $old = Join-Path $desk $FarLegacyLink
    if (Test-Path -LiteralPath $old) {
        $desc = try { (New-Object -ComObject WScript.Shell).CreateShortcut($old).Description } catch { '' }
        if ($State.FarDesktopLink -or $desc -like '*(Install-LinuxTools)*') {
            Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
            if (-not (Test-Path -LiteralPath $old)) { Ok "removed old desktop shortcut: $old" }
        }
    }
    if ($State.PSObject.Properties['FarDesktopLink']) { $State.PSObject.Properties.Remove('FarDesktopLink'); Save-State $State }
    $links = Get-FarDesktopLinks
    foreach ($name in $links.Keys) {
        $lnk = Join-Path $desk $name
        $ours = @($State.FarDesktopLinks) -contains $name
        # Ярлык создаётся один раз, при установке (просьба пользователя
        # 2026-11-27): -Update его не пересоздаёт и не переписывает, удалённый
        # пользователем не возвращает. Новый раз - после -Uninstall (-WithFar):
        # он вычёркивает ярлыки из State.FarDesktopLinks. Исключение - свой
        # ярлык старой версии ($FarLinkRev не в описании): переписывается.
        $l = $links[$name]
        $update = $false
        if ($ours) {
            if (-not (Test-Path -LiteralPath $lnk)) { Ok "desktop shortcut - you removed it, not created again: $lnk"; continue }
            $desc = try { (New-Object -ComObject WScript.Shell).CreateShortcut($lnk).Description } catch { '' }
            if ($desc -eq $l.Desc) { Ok "desktop shortcut - already there: $lnk"; continue }
            $update = $true
        } elseif (Test-Path -LiteralPath $lnk) { Ok "desktop shortcut - yours is there, left alone: $lnk"; continue }
        try {
            $sc = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
            $sc.TargetPath = Join-Path $env:SystemRoot $l.Exe
            $sc.Arguments = $l.Args
            $sc.WorkingDirectory = "$env:SystemDrive\"
            $sc.IconLocation = "$far,0"
            $sc.Description = $l.Desc
            $sc.Save()
        } catch { Warn "desktop shortcut $name not created: $($_.Exception.Message)"; continue }
        if (-not $ours) { $State.FarDesktopLinks = @($State.FarDesktopLinks) + $name; Save-State $State }
        if ($update) { Ok "desktop shortcut updated: $lnk" } else { Ok "desktop shortcut: $lnk" }
    }
}
function Remove-FarDesktopLink {
    param($State)
    $desk = [Environment]::GetFolderPath('Desktop')
    $names = @($State.FarDesktopLinks | Where-Object { $_ })
    $old = Join-Path $desk $FarLegacyLink
    if (Test-Path -LiteralPath $old) {
        $desc = try { (New-Object -ComObject WScript.Shell).CreateShortcut($old).Description } catch { '' }
        if ($State.FarDesktopLink -or $desc -like '*(Install-LinuxTools)*') { $names += $FarLegacyLink }
    }
    $done = @()
    foreach ($name in $names) {
        $lnk = Join-Path $desk $name
        if (Test-Path -LiteralPath $lnk) { Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $lnk) { Warn "could not remove $lnk"; continue }
        Ok "removed: $lnk"; $done += "desktop shortcut $name"
    }
    # Вычеркнуть удалённые: после -Uninstall -WithFar новая установка Far
    # создаёт ярлыки заново (Install-FarDesktopLink не трогает записанные)
    if ($State.PSObject.Properties['FarDesktopLinks']) {
        $State.FarDesktopLinks = @($State.FarDesktopLinks | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $desk $_)) })
        Save-State $State
    }
    return $done
}
# Выход из Far - в папку, где закрылся Far (как mc-wrapper в Linux). Программа
# не может сменить папку оболочки, из которой её запустили, поэтому:
# 1) макрос Far на событие exitfar (EventGroups в plugins/luamacro/utils.lua)
#    пишет путь активной панели в файл из переменной FAR_LASTDIR_FILE;
# 2) обёртка far - функция в профиле PowerShell и макрос doskey в cmd -
#    задаёт эту переменную, запускает Far и после выхода делает cd.
# Панель плагина (архив, SFTP) не настоящая папка - тогда ничего не пишется.
# В том же файле - Backspace на панели при пустой командной строке: на папку
# вверх, как в mc (CmdLine.Empty - plugins/luamacro/api.lua). Набранная
# команда стирается, как обычно.
$FarLastDirMacro = @'
-- Install-LinuxTools: on exit write the active panel folder for the shell wrapper "far"
Event {
  group = "ExitFAR";
  description = "Install-LinuxTools: save the last folder for the shell";
  action = function()
    local f = win.GetEnv("FAR_LASTDIR_FILE")
    if not f or f == "" or APanel.Plugin then return end
    local h = io.open(f, "w")
    if h then h:write(APanel.Path); h:close() end
  end;
}

-- Install-LinuxTools: Backspace in a panel with an empty command line goes one folder up, like mc
Macro {
  area = "Shell"; key = "BS";
  description = "Install-LinuxTools: one folder up (Ctrl+PgUp)";
  condition = function() return CmdLine.Empty end;
  action = function() Keys("CtrlPgUp") end;
}
'@
# Метка тома в приглашении командной строки Far - отдельный файл макросов: ошибка
# в нём не ломает Backspace и выход в папку (LuaMacro грузит файлы по одному).
$FarPromptMacro = @'
-- Install-LinuxTools: the volume label in the Far command line prompt, "[MYDISK] C:\path>",
-- the label in bright yellow. The Far setting Cmdline.PromptFormat is
-- (TFFEA00)%WLT_FARLABEL%()$p$g: Far takes the colors from the format, then expands
-- environment variables, then the $ codes. No label, or a plugin panel: " $H" - a space
-- and Far's backspace code, so nothing is shown and %WLT_FARLABEL% never stays unexpanded.
local WltVar, WltNone = "WLT_FARLABEL", " $H"
win.SetEnv(WltVar, WltNone)
local WltFfiOk, ffi = pcall(require, "ffi")
if WltFfiOk then
  pcall(ffi.cdef, [[
int GetVolumeInformationW(const uint16_t* root, uint16_t* name, unsigned long nameSize,
  unsigned long* serial, unsigned long* maxLen, unsigned long* flags, uint16_t* fs, unsigned long fsSize);
]])
end
local WltLabels, WltLast = {}, nil
local function WltVolumeLabel(root)
  if WltLabels[root] == nil then
    WltLabels[root] = ""
    local w = win.Utf8ToUtf16(root) .. "\0\0"
    local buf = ffi.new("uint16_t[261]")
    if ffi.C.GetVolumeInformationW(ffi.cast("const uint16_t*", w), buf, 261, nil, nil, nil, nil, 0) ~= 0 then
      local n = 0
      while buf[n] ~= 0 do n = n + 1 end
      WltLabels[root] = win.Utf16ToUtf8(ffi.string(ffi.cast("const char*", buf), n * 2))
    end
  end
  return WltLabels[root]
end
local function WltPathRoot(path)
  local d = path:match("^(%a:)")
  if d then return d .. "\\" end
  local u = path:match("^(\\\\[^\\]+\\[^\\]+)")
  if u then return u .. "\\" end
end
local function WltUpdate()
  if not WltFfiOk or not Area.Shell then return end
  local label = ""
  if not APanel.Plugin then
    local root = WltPathRoot(APanel.Path)
    if root then
      local ok, l = pcall(WltVolumeLabel, root)
      if ok and l then label = l end
    end
  end
  -- $ in a label would be read as a Far prompt code: $$ is not one, so drop it
  local v = (label ~= "") and ("[" .. label:gsub("%$", "") .. "] ") or WltNone
  if v ~= WltLast then
    WltLast = v
    win.SetEnv(WltVar, v)
    far.AdvControl(far.Flags.ACTL_REDRAWALL)
  end
end
Event {
  group = "FolderChanged";
  description = "Install-LinuxTools: volume label in the command line prompt";
  action = WltUpdate;
}
-- Tab or a mouse click to the other panel changes no folder; the next key or mouse
-- event (the Tab key going up, a mouse move) puts the right label in.
Event {
  group = "ConsoleInput";
  description = "Install-LinuxTools: volume label after a panel switch";
  action = function() WltUpdate() end;
}
'@
$FarBegin = '# >>> Install-LinuxTools: far opens and leaves in the current folder >>>'
$FarEnd   = '# <<< Install-LinuxTools: far <<<'
function Get-FarMacroFile { param($Far, [string] $Name = 'Install-LinuxTools.lua') return (Join-Path (Split-Path -Parent $Far.Plugins) "Macros\scripts\$Name") }
$FarPromptMacroName = 'Install-LinuxTools-prompt.lua'
function Remove-FarProfileBlock {
    foreach ($p in $Profiles) {
        if (-not (Test-Path -LiteralPath $p)) { continue }
        $text = Get-Content -LiteralPath $p -Raw
        $new = [regex]::Replace($text, "(?s)\r?\n*$([regex]::Escape($FarBegin)).*?$([regex]::Escape($FarEnd))\r?\n?", "`r`n")
        if ($new -ne $text) { Set-Content -LiteralPath $p -Value $new.TrimEnd() -Encoding UTF8; Ok "PowerShell far function removed: $p" }
    }
}
function Install-FarLastDir {
    param($Far, $State)
    $mf = Get-FarMacroFile $Far
    $dir = Split-Path -Parent $mf
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [IO.File]::WriteAllText($mf, $FarLastDirMacro.Replace("`r`n", "`n"))
    [IO.File]::WriteAllText((Get-FarMacroFile $Far $FarPromptMacroName), $FarPromptMacro.Replace("`r`n", "`n"))
    $lines = @($FarBegin,
        'function far {',
        '    $f = Join-Path $env:TEMP "far-lastdir-$PID.txt"',
        '    Remove-Item -LiteralPath $f -ErrorAction SilentlyContinue',
        '    $env:FAR_LASTDIR_FILE = $f',
        "    try { & '$ShimDir\far.exe' @args } finally { Remove-Item Env:FAR_LASTDIR_FILE -ErrorAction SilentlyContinue }",
        '    if (Test-Path -LiteralPath $f) {',
        '        $d = (Get-Content -LiteralPath $f -Raw -Encoding UTF8).Trim(); Remove-Item -LiteralPath $f',
        '        if ($d -and (Test-Path -LiteralPath $d)) { Set-Location -LiteralPath $d }',
        '    }',
        '}',
        $FarEnd)
    Remove-FarProfileBlock
    foreach ($p in $Profiles) {
        $pd = Split-Path -Parent $p
        if (-not (Test-Path $pd)) { New-Item -ItemType Directory -Force -Path $pd | Out-Null }
        $text = if (Test-Path -LiteralPath $p) { Get-Content -LiteralPath $p -Raw } else { '' }
        Set-Content -LiteralPath $p -Value (("$text".TrimEnd() + "`r`n`r`n" + ($lines -join "`r`n")).TrimStart() + "`r`n") -Encoding UTF8
    }
    if (-not $State.FarLastDir) { $State | Add-Member -NotePropertyName FarLastDir -NotePropertyValue $true -Force; Save-State $State; $script:Changed = $true }
    Ok 'far: after you quit Far, the shell stays in the folder Far was in (PowerShell and cmd)'
}
function Remove-FarLastDir {
    param($Far, $State)
    if (-not $State.FarLastDir) { return $null }
    if ($Far) {
        Remove-Item -LiteralPath (Get-FarMacroFile $Far) -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath (Get-FarMacroFile $Far $FarPromptMacroName) -Force -ErrorAction SilentlyContinue
    }
    Remove-FarProfileBlock
    Ok 'removed: far folder hand-over (Far macro, PowerShell function)'
    return 'far folder hand-over'
}

# Откат: свои папки плагинов (с меткой) и прежние настройки из резервной копии
function Remove-FarExtras {
    param($State)
    $far = Get-FarPaths
    if (-not $far) { return @() }
    if (Test-FarRunning) { Warn 'Far Manager is running - its plugins and theme are not rolled back. Close Far and run -Uninstall again.'; return @() }
    $done = @()
    $r = Remove-FarLastDir $far $State; if ($r) { $done += $r }
    foreach ($p in $FarPlugins) {
        $dest = Join-Path $far.Plugins $p.Name
        if (Test-Path -LiteralPath (Join-Path $dest $FarMarker)) {
            Remove-Item -LiteralPath $dest -Recurse -Force -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $dest) { Warn "Far plugin $($p.Name) - could not remove $dest" } else { Ok "removed: Far plugin $($p.Name)"; $done += "Far plugin $($p.Name)" }
        }
    }
    if ($State.FarColorer) { $done += @(Remove-FarColorerScheme $far | Where-Object { $_ }) }
    $backup = Join-Path $Home2 'far-before.farconfig'
    if ($State.FarTheme -and (Test-Path -LiteralPath $backup)) {
        if ((Invoke-Far $far.Exe @('-import', "`"$backup`"")) -eq 0) { Ok 'Far settings restored from the backup made before the theme'; $done += 'Far theme' }
        else { Warn "Far did not import the backup $backup - colors stay as they are" }
    }
    # FarColorer: вернуть прежние TrueMod и стиль, если они были заданы до скрипта
    if ($State.FarColorerBefore) {
        $vals = @{}
        foreach ($k in $ColorerWanted.Keys) {
            $v = $State.FarColorerBefore.$k
            if ($v) { $vals[$k] = @($ColorerWanted[$k][0], $v) }
        }
        $doc = if ($vals.Count) { Get-FarExport $far } else { $null }
        if ($doc -and (Set-ColorerValues $far $doc $vals)) { Ok 'FarColorer: previous TrueMod, style and cross restored'; $done += 'FarColorer style' }
        elseif ($vals.Count) { Warn 'FarColorer: could not restore the previous style - pick it in Alt+Shift+F9 > FarColorer' }
    }
    # VT и автосохранение: вернуть значения, которые были до скрипта
    foreach ($id in $FarSettings.Keys) { $r = Restore-FarSetting $far $State $id; if ($r) { $done += $r } }
    $r = Restore-FarAlignExtensions $far $State; if ($r) { $done += $r }
    return $done
}

# Все команды из пакетов этого скрипта - по полю bin манифестов Scoop
# (у части пакетов оно внутри architecture.64bit). Элемент bin - строка
# "путь" или список "путь, имя[, ключи]": имя команды - второе.
function Get-InstalledList {
    # Версии - из manifest.json пакета, не через scoop list (см. Get-ScoopInstalled)
    $ver = @{}
    foreach ($n in Get-ScoopInstalled) { $v = Get-ScoopAppVersion $ScoopRoot $n; if ($v) { $ver[$n] = $v } }
    $out = @()
    foreach ($pkg in $AllPkgs) {
        if (-not $ver.ContainsKey($pkg)) { continue }
        $mf = Join-Path $ScoopRoot "apps\$pkg\current\manifest.json"
        if (-not (Test-Path -LiteralPath $mf)) { continue }
        $m = Get-Content -LiteralPath $mf -Raw | ConvertFrom-Json
        $bins = @($m.bin) + @($m.architecture.'64bit'.bin) | Where-Object { $_ }
        $names = @(foreach ($b in $bins) {
            $b = @($b)
            if ($b.Count -ge 2) { $b[1] } else { ("$($b[0])" -split '[\\/]')[-1] -replace '\.[^.]+$', '' }
        }) | Sort-Object -Unique
        if ($names.Count) { $out += [PSCustomObject]@{ Package = "$pkg $($ver[$pkg])"; Commands = $names } }
    }
    return $out
}

# Пакеты, которых в Scoop нет: свой манифест на релиз GitHub. Хеш - из
# .sha256, опубликованного рядом с архивом. Манифест лежит в $Home2 постоянно:
# -Update берёт последний релиз, переписывает манифест, scoop update ставит
# новую версию. Pin - версия и хеш на случай, когда GitHub не ответил при
# первой установке (проверены вручную: архив совпал с опубликованным .sha256).
# whois (2026-10-29); edamame - редактор Markdown, просьба пользователя
# 2026-12-21, Windows у автора "по возможности", нужен Windows Terminal.
$OwnPkgs = [ordered]@{
    whois   = @{ Repo = 'likexian/whois'; Asset = 'whois-windows-amd64.zip'; ExtractDir = 'whois'; Bin = 'whois.exe'
                 Desc = 'Go whois client (likexian/whois)'
                 Pin = @('1.15.7', 'd310306fe99f2cf742fcbd7f4645de7827656597daee929e0e3ee9e3eda817bb') }
    edamame = @{ Repo = 'mijowi/edamame'; Asset = 'edamame-x86_64-pc-windows-msvc.zip'; ExtractDir = $null; Bin = 'edamame.exe'
                 Desc = 'Terminal Markdown editor (mijowi/edamame)'
                 Pin = @('0.1.9', '1b089cd790cb212dd45a70327f7e9b6026b8145d3064ae436be1dcf49bb3ca13') }
}
function Get-OwnManifestPath { param([string] $Name) return (Join-Path $Home2 "$Name.json") }
function Write-OwnManifest {
    param([string] $Name, [string] $Version, [string] $Hash)
    $p = $OwnPkgs[$Name]
    if (-not (Test-Path $Home2)) { New-Item -ItemType Directory -Force -Path $Home2 | Out-Null }
    $m = [ordered]@{
        version = $Version; description = $p.Desc
        homepage = "https://github.com/$($p.Repo)"; license = 'Apache-2.0'
        url = "https://github.com/$($p.Repo)/releases/download/v$Version/$($p.Asset)"
        hash = $Hash
    }
    if ($p.ExtractDir) { $m.extract_dir = $p.ExtractDir }
    $m.bin = $p.Bin
    $m | ConvertTo-Json | Set-Content -LiteralPath (Get-OwnManifestPath $Name) -Encoding ASCII
}
function Get-OwnLatest {
    param([string] $Name)
    $p = $OwnPkgs[$Name]
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$($p.Repo)/releases/latest" -TimeoutSec 20
    $sumUrl = ($rel.assets | Where-Object { $_.name -eq "$($p.Asset).sha256" }).browser_download_url
    if (-not $sumUrl) { throw "no $($p.Asset).sha256 in release $($rel.tag_name)" }
    $hash = ((Invoke-RestMethod -Uri $sumUrl -TimeoutSec 20) -split '\s+')[0].Trim()
    if ($hash -notmatch '^[0-9a-fA-F]{64}$') { throw "bad SHA-256 in $($p.Asset).sha256" }
    return [PSCustomObject]@{ Version = $rel.tag_name.TrimStart('v'); Hash = $hash.ToLower() }
}
function Install-OwnPackage {
    param([string] $Name, $State)
    $json = Get-OwnManifestPath $Name
    if (-not (Test-Path -LiteralPath $json)) { Write-OwnManifest $Name $OwnPkgs[$Name].Pin[0] $OwnPkgs[$Name].Pin[1] }
    Install-ScoopPackage $Name $json $State
}

# --- Nerd Font и Windows Terminal (просьба пользователя 2026-11-07) ------------
# Два пакета из bucket nerd-fonts (matthewjberger/scoop-nerd-fonts):
# JetBrainsMono-NF - для Windows Terminal (themes\settings.json: "JetBrainsMono
# Nerd Font"), JetBrainsMono-NF-Mono - для классической консоли (conhost): все
# значки в одну клетку. Выбор пользователя 2026-11-07: оба, для всех
# пользователей, а без прав администратора - для себя.
# Классическая консоль показывает шрифт в своих свойствах, только если он
# стоит для всех (C:\Windows\Fonts, HKLM), записан в
# HKLM\...\Console\TrueTypeFont и он Mono - проверено пользователем на Win11:
# шрифт для одного пользователя и обычный (не Mono) там не видны.
# Для всех - scoop install -g и запись TrueTypeFont одним запуском с правами
# администратора (окно UAC, если окно скрипта без них). Отказ в UAC или нет
# прав - те же пакеты для себя (файлы в %LOCALAPPDATA%\Microsoft\Windows\Fonts,
# HKCU): Windows Terminal их видит, консоль - нет. -Update обновляет шрифты
# для всех, только когда в bucket новая версия (иначе UAC при каждом запуске).
# Шрифт, поставленный не скриптом (Scoop, руками), и чужая запись
# TrueTypeFont не трогаются. scoop uninstall не удалит шрифт, пока он занят
# (открытый Windows Terminal или окно консоли с ним).
$NerdFonts      = [ordered]@{ 'JetBrainsMono-NF' = 'JetBrainsMonoNerdFont-'; 'JetBrainsMono-NF-Mono' = 'JetBrainsMonoNerdFontMono-' }
$NerdFontBucket = 'nerd-fonts'
$ConsoleFont    = 'JetBrainsMono Nerd Font Mono'
$ConsoleFontKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Console\TrueTypeFont'
$ScoopGlobal    = if ($env:SCOOP_GLOBAL) { $env:SCOOP_GLOBAL } else { Join-Path $env:ProgramData 'scoop' }
function Get-ScoopAppVersion {
    param([string] $Root, [string] $App)
    $m = Join-Path $Root "apps\$App\current\manifest.json"
    if (-not (Test-Path -LiteralPath $m)) { return $null }
    return "$((Get-Content -LiteralPath $m -Raw | ConvertFrom-Json).version)"
}
function Get-BucketVersion {
    param([string] $App)
    $m = Join-Path $ScoopRoot "buckets\$NerdFontBucket\bucket\$App.json"
    if (-not (Test-Path -LiteralPath $m)) { return $null }
    return "$((Get-Content -LiteralPath $m -Raw | ConvertFrom-Json).version)"
}
# Шрифт пакета, поставленный не через Scoop: файлы <префикс>*.ttf (v3) в
# C:\Windows\Fonts или %LOCALAPPDATA%\Microsoft\Windows\Fonts, записи в
# HKLM/HKCU ...\Fonts. Поверх такого не ставить: манифест скопировал бы файлы
# с теми же именами, и scoop uninstall удалил бы шрифт пользователя.
function Find-OwnNerdFont {
    param([string] $Prefix)
    foreach ($d in (Join-Path $env:windir 'Fonts'), (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts')) {
        $f = Get-ChildItem -LiteralPath $d -File -Filter "$Prefix*" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($f) { return $f.FullName }
    }
    foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts', 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts') {
        $p = Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue
        if (-not $p) { continue }
        $hit = $p.PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' -and "$($_.Value)" -like "*$Prefix*" } | Select-Object -First 1
        if ($hit) { return "$k\$($hit.Name)" }
    }
    return $null
}
function Get-ConsoleFontEntry {
    $p = Get-ItemProperty -LiteralPath $ConsoleFontKey -ErrorAction SilentlyContinue
    if (-not $p) { return $null }
    return ($p.PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' -and "$($_.Value)" -eq $ConsoleFont } | Select-Object -First 1)
}
# Одна команда с правами администратора: из окна администратора - сразу,
# иначе через UAC (Start-Elevated). $false - не запустилась (отказ в UAC)
function Invoke-AsAdmin {
    param([string] $Command)
    if (Test-Admin) { try { Invoke-Expression $Command; return $true } catch { Warn $_.Exception.Message; return $false } }
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Command))
    return [bool](Start-Elevated 'powershell.exe' @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $enc))
}
function Install-NerdFont {
    param($State)
    $global = @($State.FontsGlobal | Where-Object { $_ })
    $installed = Get-ScoopInstalled
    # Записан как поставленный для себя, а копии для себя нет (удалили руками)
    # - вычеркнуть: иначе -Uninstall звал бы scoop uninstall впустую
    foreach ($pkg in $NerdFonts.Keys) {
        if (@($State.Packages) -contains $pkg -and -not (Get-ScoopAppVersion $ScoopRoot $pkg)) {
            $State.Packages = @($State.Packages | Where-Object { $_ -ne $pkg }); Save-State $State
        }
    }
    $todo = @(); $update = @()
    foreach ($pkg in $NerdFonts.Keys) {
        $gv = Get-ScoopAppVersion $ScoopGlobal $pkg
        if ($global -contains $pkg -and $gv) {
            $bv = Get-BucketVersion $pkg
            if ($bv -and $bv -ne $gv) { $update += $pkg } else { Ok "$pkg - installed for all users" }
            continue
        }
        if (@($State.Packages) -contains $pkg -and (Get-ScoopAppVersion $ScoopRoot $pkg)) { $todo += $pkg; continue }  # для себя - перевести на всех
        if ($gv -or $installed -contains $pkg) { Ok "$pkg - already installed with Scoop (left alone on -Uninstall)"; continue }
        $own = Find-OwnNerdFont $NerdFonts[$pkg]
        if ($own) { Ok "$pkg - font already installed ($own), left alone"; continue }
        $todo += $pkg
    }
    $entry = Get-ConsoleFontEntry
    $needEntry = -not $entry
    if (-not ($todo.Count -or $update.Count -or $needEntry)) { return }
    if ($todo.Count -or $update.Count) {
        if (@(scoop bucket list 6>$null | ForEach-Object { $_.Name }) -notcontains $NerdFontBucket) {
            scoop bucket add $NerdFontBucket 6>$null | Out-Null
            if (@(scoop bucket list 6>$null | ForEach-Object { $_.Name }) -notcontains $NerdFontBucket) {
                Warn "Scoop bucket $NerdFontBucket not added - Nerd Fonts not installed"; return
            }
            $State | Add-Member -NotePropertyName NerdFontBucket -NotePropertyValue $true -Force; Save-State $State
            Ok "Scoop bucket $NerdFontBucket added"
        }
    }
    # Имя записи TrueTypeFont - следующее свободное из нулей: 0, 00, 000...
    $entryName = $null
    if ($needEntry) {
        $p = Get-ItemProperty -LiteralPath $ConsoleFontKey -ErrorAction SilentlyContinue
        $entryName = '0'; while ($p -and $p.PSObject.Properties[$entryName]) { $entryName += '0' }
    }
    $cmd = @()
    foreach ($pkg in $todo)   { $cmd += "scoop install -g $NerdFontBucket/$pkg" }
    foreach ($pkg in $update) { $cmd += "scoop update -g $pkg" }
    if ($entryName) { $cmd += "New-ItemProperty -LiteralPath '$ConsoleFontKey' -Name '$entryName' -Value '$ConsoleFont' -PropertyType String -Force | Out-Null" }
    Write-Host "  ...  Nerd Fonts for all users and in the console font list (Windows may ask for administrator rights)"
    $null = Invoke-AsAdmin ($cmd -join '; ')
    # Что вышло
    foreach ($pkg in @($todo + $update)) {
        if (Get-ScoopAppVersion $ScoopGlobal $pkg) {
            if ($global -notcontains $pkg) { $global += $pkg }
            Ok "$pkg - installed for all users"; $script:Changed = $true
            # Был поставлен скриптом для себя - убрать ту копию
            if (@($State.Packages) -contains $pkg -and (Get-ScoopAppVersion $ScoopRoot $pkg)) {
                scoop uninstall $pkg | Out-Host
                if (-not (Get-ScoopAppVersion $ScoopRoot $pkg)) { $State.Packages = @($State.Packages | Where-Object { $_ -ne $pkg }) }
                else { Warn "$pkg - the copy for your user is still there (close Windows Terminal, run -Update)" }
            }
        } elseif ($update -contains $pkg) {
            Warn "$pkg - not updated (no administrator rights)"
        } else {
            # Без прав - для себя: Windows Terminal шрифт увидит, консоль - нет
            Install-ScoopPackage $pkg "$NerdFontBucket/$pkg" $State
            if ($pkg -eq 'JetBrainsMono-NF-Mono') { Add-Note 'The console font list (window Properties > Font) shows JetBrainsMono Nerd Font Mono only when it is installed for all users: run -Update in an administrator window' }
        }
    }
    Set-JsonProp $State 'FontsGlobal' $global; Save-State $State
    if ($entryName) {
        $e = Get-ConsoleFontEntry
        if ($e) {
            Set-JsonProp $State 'ConsoleFontEntry' $e.Name; Save-State $State
            Ok "console font list: $ConsoleFont (window Properties > Font; new windows)"
        } else { Warn "$ConsoleFont not added to the console font list (no administrator rights)" }
    }
}
function Remove-NerdFonts {
    param($State)
    $global = @($State.FontsGlobal | Where-Object { $_ })
    $entry = Get-ConsoleFontEntry
    $ourEntry = $State.ConsoleFontEntry -and $entry -and $entry.Name -eq $State.ConsoleFontEntry
    if (-not ($global.Count -or $ourEntry)) { return @() }
    $cmd = @(foreach ($pkg in $global) { "scoop uninstall -g $pkg" })
    if ($ourEntry) { $cmd += "Remove-ItemProperty -LiteralPath '$ConsoleFontKey' -Name '$($entry.Name)'" }
    Write-Host '  ...  Nerd Fonts for all users (Windows may ask for administrator rights)'
    $null = Invoke-AsAdmin ($cmd -join '; ')
    $done = @(); $left = @()
    foreach ($pkg in $global) {
        if (Get-ScoopAppVersion $ScoopGlobal $pkg) { $left += $pkg; Warn "$pkg - not removed (close Windows Terminal and console windows that use it)" }
        else { Ok "removed: $pkg (all users)"; $done += $pkg }
    }
    Set-JsonProp $State 'FontsGlobal' $left
    if ($ourEntry) {
        if (Get-ConsoleFontEntry) { Warn "$ConsoleFont is still in the console font list" }
        else { Ok "removed: $ConsoleFont from the console font list"; $done += 'console font list entry'; $State.PSObject.Properties.Remove('ConsoleFontEntry') }
    }
    Save-State $State
    return $done
}
function Remove-NerdFontBucket {
    param($State)
    if (-not $State.NerdFontBucket) { return @() }
    $dir = Join-Path $ScoopRoot "buckets\$NerdFontBucket"
    # Пакеты из bucket - и для себя, и для всех (их обновляет тот же bucket)
    $fromIt = @(foreach ($root in $ScoopRoot, $ScoopGlobal) {
        Get-ChildItem -LiteralPath (Join-Path $root 'apps') -Directory -ErrorAction SilentlyContinue | Where-Object {
            $m = Join-Path $_.FullName 'current\install.json'
            (Test-Path -LiteralPath $m) -and ((Get-Content -LiteralPath $m -Raw | ConvertFrom-Json).bucket -eq $NerdFontBucket)
        } | ForEach-Object { $_.Name }
    })
    if ($fromIt.Count) { Ok "Scoop bucket $NerdFontBucket kept: $(@($fromIt | Select-Object -Unique) -join ', ') still from it"; return @() }
    scoop bucket rm $NerdFontBucket 6>$null | Out-Null
    if (Test-Path -LiteralPath $dir) { Warn "Scoop bucket $NerdFontBucket not removed"; return @() }
    Ok "removed: Scoop bucket $NerdFontBucket"
    return @("Scoop bucket $NerdFontBucket")
}

# Windows Terminal: настройки из themes\settings.json (рядом со скриптом или с
# GitHub) сливаются с его settings.json, а не заменяют его: свои профили и
# клавиши пользователя остаются. Слияние - верхние настройки (кроме actions),
# profiles.defaults по полям, профиль с тем же guid по полям (иначе - в
# конец списка), schemes и themes по name, keybindings по keys. Перед первым
# слиянием - копия settings.json.install-linuxtools.bak рядом с ним (вне
# %LOCALAPPDATA%\Install-LinuxTools: -Uninstall удаляет ту папку). -Uninstall
# возвращает копию, только если файл с тех пор не менялся (хэш), иначе
# оставляет оба файла.
# Только Terminal, установленный в систему: пакет из Microsoft Store (winget
# и встроенный в Windows 11 - тот же пакет) и Preview, его LocalState есть
# после первого запуска. Переносной (.portable рядом с WindowsTerminal.exe:
# из Scoop, из своей папки) и без пакета (%LOCALAPPDATA%\Microsoft\Windows
# Terminal) - не трогать: требование пользователя 2026-11-07 ("если он
# портативный - ничего не менять"). 0dbdcf2 переносной находил и сливал;
# такую запись Install-TerminalSettings откатывает из копии.
# Windows PowerShell 5.1: ConvertFrom-Json не читает комментарии // - такой
# settings.json скрипт не трогает и пишет шаг руками.
$WtTemplateName = 'settings.json'
$WtTemplateUrl  = "https://raw.githubusercontent.com/vadbosh/win-linux-tools/main/themes/$WtTemplateName"
$WtBakSuffix    = '.install-linuxtools.bak'
function Get-WtSettingsFiles {
    $files = @(
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'))
    # Папка LocalState есть - пакет установлен и запускался
    return @($files | Where-Object { Test-Path -LiteralPath (Split-Path -Parent $_) })
}
# Вернуть settings.json, как был до скрипта: копию на место или удалить файл,
# которого не было. $false - файл с тех пор менялся, оставлены оба
function Restore-WtRecord {
    param($Rec)
    if (-not (Test-Path -LiteralPath $Rec.Path)) { return $true }
    if ((Get-TextHash $Rec.Path) -ne $Rec.Hash) {
        Warn "Windows Terminal settings changed since the script wrote them - kept: $($Rec.Path)$(if ($Rec.Backup) { "; yours before: $($Rec.Backup)" })"
        return $false
    }
    if ($Rec.Backup -and (Test-Path -LiteralPath $Rec.Backup)) { Move-Item -LiteralPath $Rec.Backup -Destination $Rec.Path -Force; Ok "restored: $($Rec.Path)" }
    else { Remove-Item -LiteralPath $Rec.Path -Force; Ok "removed: $($Rec.Path) (there was none before)" }
    return $true
}
function Set-JsonProp { param($Obj, [string] $Name, $Value) $Obj | Add-Member -NotePropertyName $Name -NotePropertyValue $Value -Force }
function Merge-WtSettings {
    param($Cur, $Our)
    foreach ($p in $Our.PSObject.Properties) {
        if (@('profiles', 'schemes', 'themes', 'keybindings', 'actions') -notcontains $p.Name) { Set-JsonProp $Cur $p.Name $p.Value }
    }
    # keybindings: та же клавиша - наша, остальные - как были
    $ourKeys = @($Our.keybindings | ForEach-Object { $_.keys })
    Set-JsonProp $Cur 'keybindings' @(@($Cur.keybindings | Where-Object { $_ -and $ourKeys -notcontains $_.keys }) + @($Our.keybindings))
    foreach ($k in 'schemes', 'themes') {
        $names = @($Our.$k | ForEach-Object { $_.name })
        Set-JsonProp $Cur $k @(@($Cur.$k | Where-Object { $_ -and $names -notcontains $_.name }) + @($Our.$k))
    }
    # profiles: старый формат - просто массив профилей
    if (-not $Cur.profiles) { Set-JsonProp $Cur 'profiles' ([PSCustomObject]@{}) }
    elseif ($Cur.profiles -is [array]) { Set-JsonProp $Cur 'profiles' ([PSCustomObject]@{ list = @($Cur.profiles) }) }
    if (-not $Cur.profiles.defaults) { Set-JsonProp $Cur.profiles 'defaults' ([PSCustomObject]@{}) }
    foreach ($p in $Our.profiles.defaults.PSObject.Properties) { Set-JsonProp $Cur.profiles.defaults $p.Name $p.Value }
    $list = @($Cur.profiles.list | Where-Object { $_ })
    foreach ($op in @($Our.profiles.list)) {
        $cp = $list | Where-Object { $_.guid -eq $op.guid } | Select-Object -First 1
        if ($cp) { foreach ($p in $op.PSObject.Properties) { Set-JsonProp $cp $p.Name $p.Value } }
        else { $list += $op }
    }
    Set-JsonProp $Cur.profiles 'list' $list
    return $Cur
}
function Get-TextHash { param([string] $Path) return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }
function Install-TerminalSettings {
    param($State)
    $files = Get-WtSettingsFiles
    # Записанное раньше в переносной или безпакетный Terminal - вернуть
    $keep = @()
    foreach ($rec in @($State.TerminalSettings | Where-Object { $_ })) {
        if ($files -contains $rec.Path) { $keep += $rec; continue }
        Write-Host "  ...  Windows Terminal settings: $($rec.Path) is not an installed Windows Terminal - putting yours back"
        $null = Restore-WtRecord $rec
    }
    if (@($State.TerminalSettings | Where-Object { $_ }).Count -ne $keep.Count) { Set-JsonProp $State 'TerminalSettings' $keep; Save-State $State }
    if (-not $files.Count) {
        # Пакет стоит (Windows 11 ставит его всем), но этот пользователь
        # Terminal ещё не открывал - папки LocalState нет (пользователь test,
        # Win11, 2026-11-07). Сказать, что сделать, а не "не установлен"
        $pkg = $null
        try { $pkg = Get-AppxPackage -Name 'Microsoft.WindowsTerminal*' -ErrorAction Stop | Select-Object -First 1 } catch { }
        if ($pkg) {
            Warn "Windows Terminal settings not applied: $($pkg.Name) is installed but was never started by $env:USERNAME"
            Add-Step 75 'Apply the Windows Terminal settings:' @('Open Windows Terminal once (wt), close it, then run:  .\Install-LinuxTools.ps1 -Update')
        } else {
            Write-Host '  --   Windows Terminal settings: no Windows Terminal from Microsoft Store; a portable one is left alone'
        }
        return
    }
    $local = Join-Path (Join-Path (Split-Path -Parent $LogFile) 'themes') $WtTemplateName
    try {
        $tpl = if (Test-Path -LiteralPath $local) { [IO.File]::ReadAllText($local) }
               else { (Invoke-WebRequest -UseBasicParsing -Uri $WtTemplateUrl -TimeoutSec 30).Content }
        $null = $tpl | ConvertFrom-Json
    } catch { Warn "Windows Terminal settings: themes\$WtTemplateName not found next to the script and not downloaded: $($_.Exception.Message)"; return }
    $recs = @($State.TerminalSettings | Where-Object { $_ })
    $tplHash = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($tpl))) -replace '-', ''
    foreach ($f in $files) {
        $rec = $recs | Where-Object { $_.Path -eq $f } | Select-Object -First 1
        # Уже слито с этой же версией themes\settings.json - не трогать: свои
        # правки пользователя в Terminal (размер шрифта и т.п.) -Update не затирает
        if ($rec -and $rec.Template -eq $tplHash -and (Test-Path -LiteralPath $f)) { Ok "Windows Terminal settings - set: $f"; continue }
        $text = if (Test-Path -LiteralPath $f) { [IO.File]::ReadAllText($f) } else { '' }
        try { $cur = if ($text.Trim()) { $text | ConvertFrom-Json } else { [PSCustomObject]@{} } }
        catch {
            Warn "Windows Terminal settings not changed: $f is not plain JSON (comments?)"
            Add-Step 70 'Apply the Windows Terminal settings by hand:' @("Open $f and copy in what you need from themes\$WtTemplateName")
            continue
        }
        if (-not $rec) {
            $bak = "$f$WtBakSuffix"
            if (Test-Path -LiteralPath $f) { Copy-Item -LiteralPath $f -Destination $bak -Force }
            $rec = [PSCustomObject]@{ Path = $f; Backup = $(if (Test-Path -LiteralPath $f) { $bak } else { $null }); Hash = $null; Template = $null }
            $recs += $rec
        }
        $new = (Merge-WtSettings $cur ($tpl | ConvertFrom-Json)) | ConvertTo-Json -Depth 32
        $dir = Split-Path -Parent $f
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        [IO.File]::WriteAllText($f, $new, (New-Object Text.UTF8Encoding $false))     # без BOM
        $rec.Hash = Get-TextHash $f
        Set-JsonProp $rec 'Template' $tplHash
        Set-JsonProp $State 'TerminalSettings' $recs; Save-State $State
        $script:Changed = $true
        Ok "Windows Terminal settings: $f (yours before: $(if ($rec.Backup) { $rec.Backup } else { 'none' }))"
    }
}
function Remove-TerminalSettings {
    param($State)
    $done = @()
    foreach ($rec in @($State.TerminalSettings | Where-Object { $_ })) {
        if ((Test-Path -LiteralPath $rec.Path) -and (Restore-WtRecord $rec)) { $done += 'Windows Terminal settings' }
    }
    if ($State.PSObject.Properties['TerminalSettings']) { $State.PSObject.Properties.Remove('TerminalSettings'); Save-State $State }
    return @($done | Select-Object -Unique)
}

# --- PowerShell-профиль и cmd -------------------------------------------------
function Remove-ProfileBlock {
    foreach ($p in $Profiles) {
        if (-not (Test-Path -LiteralPath $p)) { continue }
        $text = Get-Content -LiteralPath $p -Raw
        $new = [regex]::Replace($text, "(?s)\r?\n*$([regex]::Escape($Begin)).*?$([regex]::Escape($End))\r?\n?", "`r`n")
        if ($new -ne $text) { Set-Content -LiteralPath $p -Value $new.TrimEnd() -Encoding UTF8; Ok "PowerShell profile block removed: $p" }
    }
}
# Linux-имена в профиле - только для набранного в строке. Раньше здесь был
# Set-Alias -Scope Global: псевдоним действовал во всём окне, в том числе в
# скриптах, запущенных из него, и внутри модулей Windows. Get-NetIPConfiguration
# зовёт sort (= Sort-Object) и падал на sort.exe: "unexpected argument '-D'"
# (Win11, 2026-11-01). Теперь каждое имя - функция: набрано в строке
# ($MyInvocation.CommandOrigin = Runspace) - Linux-утилита; из скрипта или
# модуля (Internal) - то, на что имя вело до профиля: команда PowerShell
# (sort -> Sort-Object), функция (mkdir, more) или программа Windows
# (find.exe). Вызов - через steppable pipeline: конвейер идёт построчно, ключи
# (-Descending) доходят. Имя меняется, только если Linux-замена установлена:
# иначе команда (например diff) пропала бы совсем.
function Get-LinuxNameLines {
    $names = ($PsNames | ForEach-Object { "'$_'" }) -join ', '
    $body = @'
begin {
    $wltTo = $global:WltOrig['__NAME__']
    if ($MyInvocation.CommandOrigin -eq 'Runspace' -or -not $wltTo) { $wltTo = Join-Path $global:WltShims '__NAME__.exe' }
    $wltArgs = $args
    $wltPipe = { & $wltTo @wltArgs }.GetSteppablePipeline($MyInvocation.CommandOrigin)
    $wltPipe.Begin($MyInvocation.ExpectingInput)
}
process { if ($MyInvocation.ExpectingInput) { $wltPipe.Process($_) } }
end { $wltPipe.End() }
'@
    $lines = @(
        "`$global:WltShims = '$ShimDir'"
        "`$global:WltBody = @'"
        $body
        "'@"
        @'
# Что было за именем до профиля - один раз за окно: повторный . $PROFILE не
# должен записать сюда нашу же функцию
if (-not $global:WltOrig) { $global:WltOrig = @{} }
'@
        "foreach (`$n in @($names)) {"
        @'
    if (-not (Test-Path -LiteralPath (Join-Path $global:WltShims "$n.exe"))) { continue }
    if (-not $global:WltOrig.ContainsKey($n)) {
        $c = Get-Command $n -ErrorAction SilentlyContinue | Select-Object -First 1
        $global:WltOrig[$n] = if (-not $c) { $null }
            elseif ($c.CommandType -eq 'Alias') { $c.Definition }
            elseif ($c.CommandType -eq 'Function') { Set-Item "function:global:WltOrig-$n" $c.ScriptBlock; "WltOrig-$n" }
            else { $c.Source }
    }
    if (Test-Path "Alias:$n") { Remove-Item "Alias:$n" -Force }
    Set-Item "function:global:$n" ([scriptblock]::Create($global:WltBody.Replace('__NAME__', $n)))
}
'@
    )
    return $lines
}
function Add-ProfileBlock {
    $lines = @($Begin) + @(Get-LinuxNameLines)
    # Серая подсказка из истории, Right - принять (PSReadLine 2.1+)
    $lines += "if ((Get-Module PSReadLine).Version -ge [version]'2.1') { try { Set-PSReadLineOption -PredictionSource History; Set-PSReadLineOption -PredictionViewStyle InlineView } catch { } }"
    # История как в bash (просьба пользователя 2026-11-03): HISTSIZE=999999,
    # ignorespace, HISTIGNORE='ls:ll:la:pwd:exit:history:clear' - как в bash,
    # по всей строке ("ls -la" сохраняется). Повторы при листании прячет
    # -HistoryNoDuplicates; в файле они остаются (сверять каждую строку с
    # историей на 999999 строк - дорого).
    # Строки с паролями и т.п. по-прежнему только в памяти -
    # GetDefaultAddToHistoryOption (PSReadLine 2.2+).
    # Время (HISTTIMEFORMAT "%F %T"): PSReadLine его не хранит, поэтому свой
    # журнал рядом с его историей - $TimesName, строка "дата время<Tab>команда",
    # пишется там же, где PSReadLine пишет строку в файл (MemoryAndFile), а не
    # для строк "только в памяти". Перевод строки в команде - как \n.
    # history - вся сохранённая история (файл PSReadLine) с номерами и
    # временем, как в bash; "history 20" - последние 20. Время сопоставляется
    # с конца по тексту команды; у команд до журнала - пусто. Из скриптов -
    # прежний Get-History.
    # Tab как в bash (просьба пользователя 2026-11-10): Complete дописывает
    # общее начало вариантов, второй Tab показывает их все списком под
    # строкой. Shift+Tab - прежний перебор по одному (TabCompletePrevious).
    # В этом списке папки - с \ в конце, как в clink (просьба пользователя
    # 2026-11-10): обёртка над TabExpansion2 (через неё варианты берёт
    # PSReadLine) меняет только ListItemText у ProviderContainer, вставляется
    # прежний CompletionText. Прежняя TabExpansion2 сохраняется один раз -
    # повторная загрузка профиля не зацикливает.
    $lines += "`$global:WltTimesName = '$TimesName'"
    $lines += @'
# wlt-profile-rev 5
if ((Get-Module PSReadLine).Version -ge [version]'2.1') {
    try {
        Set-PSReadLineKeyHandler -Key Tab -Function Complete
        Set-PSReadLineOption -MaximumHistoryCount 999999 -HistoryNoDuplicates
        $global:WltTimes = Join-Path (Split-Path -Parent (Get-PSReadLineOption).HistorySavePath) $global:WltTimesName
        Set-PSReadLineOption -AddToHistoryHandler {
            param([string]$line)
            if ($line -match '^\s' -or @('ls', 'll', 'la', 'pwd', 'exit', 'history', 'clear') -contains $line.Trim()) { return $false }
            $r = $true
            if ([Microsoft.PowerShell.PSConsoleReadLine].GetMethod('GetDefaultAddToHistoryOption')) {
                $r = [Microsoft.PowerShell.PSConsoleReadLine]::GetDefaultAddToHistoryOption($line)
            }
            if ($global:WltTimes -and (($r -is [bool] -and $r) -or "$r" -eq 'MemoryAndFile')) {
                try { [IO.File]::AppendAllText($global:WltTimes, (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + "`t" + ($line -replace "`r?`n", '\n') + "`n") } catch { }
            }
            return $r
        }
    } catch { }
}
if (-not $global:WltTabExpansion2) { $global:WltTabExpansion2 = (Get-Command TabExpansion2 -CommandType Function).ScriptBlock }
function global:TabExpansion2 {
    [CmdletBinding(DefaultParameterSetName = 'ScriptInputSet')]
    param(
        [Parameter(ParameterSetName = 'ScriptInputSet', Mandatory = $true, Position = 0)] [string] $inputScript,
        [Parameter(ParameterSetName = 'ScriptInputSet', Position = 1)] [int] $cursorColumn = $inputScript.Length,
        [Parameter(ParameterSetName = 'AstInputSet', Mandatory = $true, Position = 0)] [System.Management.Automation.Language.Ast] $ast,
        [Parameter(ParameterSetName = 'AstInputSet', Mandatory = $true, Position = 1)] [System.Management.Automation.Language.Token[]] $tokens,
        [Parameter(ParameterSetName = 'AstInputSet', Mandatory = $true, Position = 2)] [System.Management.Automation.Language.IScriptPosition] $positionOfCursor,
        [Parameter(ParameterSetName = 'ScriptInputSet', Position = 2)] [Parameter(ParameterSetName = 'AstInputSet', Position = 3)] [Hashtable] $options = $null
    )
    $r = & $global:WltTabExpansion2 @PSBoundParameters
    if ($r -and $r.CompletionMatches) {
        $m = $r.CompletionMatches
        for ($i = 0; $i -lt $m.Count; $i++) {
            $c = $m[$i]
            if ("$($c.ResultType)" -eq 'ProviderContainer' -and $c.ListItemText -notmatch '[\\/]$') {
                $m[$i] = [System.Management.Automation.CompletionResult]::new($c.CompletionText, $c.ListItemText + '\', $c.ResultType, $c.ToolTip)
            }
        }
    }
    return $r
}
if (Test-Path Alias:history) { Remove-Item Alias:history -Force }
function global:history {
    if ($MyInvocation.CommandOrigin -ne 'Runspace') { Get-History @args; return }
    $f = (Get-PSReadLineOption).HistorySavePath
    if (-not $f -or -not (Test-Path -LiteralPath $f)) { return }
    $all = [IO.File]::ReadAllLines($f)
    $times = @{}
    if ($global:WltTimes -and (Test-Path -LiteralPath $global:WltTimes)) {
        $log = [IO.File]::ReadAllLines($global:WltTimes)
        $j = $log.Count - 1
        for ($i = $all.Count - 1; $i -ge 0 -and $j -ge 0; $i--) {
            $k = $log[$j].IndexOf("`t")
            if ($k -gt 0 -and $log[$j].Substring($k + 1) -eq $all[$i]) { $times[$i] = $log[$j].Substring(0, $k); $j-- }
        }
    }
    $from = 0
    if ($args.Count -and "$($args[0])" -match '^\d+$') { $from = [Math]::Max(0, $all.Count - [int]$args[0]) }
    for ($i = $from; $i -lt $all.Count; $i++) {
        $t = if ($times.ContainsKey($i)) { $times[$i] } else { ' ' * 19 }
        '{0,6}  {1}  {2}' -f ($i + 1), $t, $all[$i]
    }
}
'@
    # posh-git: ветка и изменения git в приглашении; PSFzf: Ctrl+R - история,
    # Ctrl+T - файлы, через fzf
    $lines += "Import-Module posh-git -ErrorAction SilentlyContinue"
    $lines += "if (Get-Command fzf -ErrorAction SilentlyContinue) { Import-Module PSFzf -ErrorAction SilentlyContinue; if (Get-Command Set-PsFzfOption -ErrorAction SilentlyContinue) { Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r' } }"
    $lines += $End
    Remove-ProfileBlock
    foreach ($p in $Profiles) {
        $dir = Split-Path -Parent $p
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        $text = if (Test-Path -LiteralPath $p) { Get-Content -LiteralPath $p -Raw } else { '' }
        if ($text) { Copy-Item -LiteralPath $p -Destination "$p.bak.$(Get-Date -Format yyyyMMdd-HHmmss)" }
        Set-Content -LiteralPath $p -Value (("$text".TrimEnd() + "`r`n`r`n" + ($lines -join "`r`n")).TrimStart() + "`r`n") -Encoding UTF8
        Ok "PowerShell profile: $p"
    }
    $script:Changed = $true
}

# cmd: псевдонимов нет, есть макросы doskey. AutoRun в реестре загружает их
# при каждом запуске cmd. Через тот же AutoRun обычно запускается и clink
# ("clink.bat inject --autorun"): наша часть ставится перед ним, через " & ",
# его часть не трогается. Откат вырезает из ТЕКУЩЕГО значения только нашу
# часть - clink мог переписать AutoRun после нас, и "вернуть как было"
# затёрло бы его. С clink макросы раскрываются и после | и & (doskey.enhanced).
$CmdOurs = "doskey /macrofile=`"$MacroFile`""
function Set-CmdMacros {
    param($State)
    $m = @()
    if ($State.ProfileBlock) {
        foreach ($n in $CmdNames) { if (Test-Path (Join-Path $ShimDir "$n.exe")) { $m += "$n=`"$ShimDir\$n.exe`" `$*" } }
    }
    # far: после выхода - cd в папку, где закрылся Far (её пишет макрос Far)
    if ($State.FarLastDir) {
        $f = '%TEMP%\far-lastdir.txt'
        $m += "far=set `"FAR_LASTDIR_FILE=$f`" `$T del `"$f`" 2`$Gnul `$T `"$ShimDir\far.exe`" `$* `$T set `"FAR_LASTDIR_FILE=`" `$T if exist `"$f`" for /f `"usebackq delims=`" %d in (`"$f`") do cd /d `"%d`""
    }
    if (-not (Test-Path $Home2)) { New-Item -ItemType Directory -Force -Path $Home2 | Out-Null }
    Set-Content -LiteralPath $MacroFile -Value $m -Encoding ASCII
    if (-not (Test-Path $CmdKey)) { New-Item -Path $CmdKey -Force | Out-Null }
    $cur = "$((Get-ItemProperty -Path $CmdKey -Name AutoRun -ErrorAction SilentlyContinue).AutoRun)"
    if ($cur -notlike "*$CmdOurs*") {
        $value = if ($cur.Trim()) { "$CmdOurs & $cur" } else { $CmdOurs }
        Set-ItemProperty -Path $CmdKey -Name AutoRun -Value $value
        $script:Changed = $true
    }
    $State.CmdAutoRunSet = $true; Save-State $State
    Ok "cmd macros ($($m.Count)): $MacroFile, loaded by AutoRun"
    if ($cur -match 'clink') { Ok 'clink found in AutoRun: kept, runs after the macros' }
}
# AutoRun без одной команды. clink дописывает себя через "&" без пробелов
# (clink/app/src/loader/autorun.cpp: <было>&"...\clink.bat" inject --autorun),
# скрипт - через " & ". Вырезать только строку Part нельзя: если clink стоит
# после неё, остаётся "&..." в начале, и cmd при каждом запуске пишет "& was
# unexpected at this time" (у пользователя после -Uninstall, 2026-11-30).
# Поэтому: убрать Part, сдвоенные разделители свести к одному, разделители и
# пробелы по краям срезать. "&&" (условное "и") остаётся как есть.
function Get-AutoRunWithout {
    param([string] $Cur, [string] $Part)
    $v = if ($Part) { $Cur.Replace($Part, '') } else { $Cur }
    $v = [regex]::Replace($v, '(?>\s*&+)(?>\s*&+)+\s*', ' & ')
    return ($v -replace '^[\s&]+', '' -replace '[\s&]+$', '')
}
# Разделители по краям AutoRun - после clink autorun uninstall тоже: пустое
# значение удаляется, остальное пишется обратно без "&" по краям
function Repair-CmdAutoRun {
    $cur = "$((Get-ItemProperty -Path $CmdKey -Name AutoRun -ErrorAction SilentlyContinue).AutoRun)"
    if (-not $cur) { return }
    $fixed = Get-AutoRunWithout $cur ''
    if ($fixed -eq $cur) { return }
    if ($fixed) { Set-ItemProperty -Path $CmdKey -Name AutoRun -Value $fixed; Ok "cmd AutoRun: stray & removed, kept: $fixed" }
    else { Remove-ItemProperty -Path $CmdKey -Name AutoRun -ErrorAction SilentlyContinue; Ok 'cmd AutoRun removed (nothing but separators was left)' }
}
function Remove-CmdMacros {
    param($State)
    if (-not $State.CmdAutoRunSet) { return }
    $cur = "$((Get-ItemProperty -Path $CmdKey -Name AutoRun -ErrorAction SilentlyContinue).AutoRun)"
    $rest = Get-AutoRunWithout $cur $CmdOurs
    if ($rest -ne $cur.Trim()) {
        if ($rest) { Set-ItemProperty -Path $CmdKey -Name AutoRun -Value $rest; Ok "cmd AutoRun: our part removed, kept: $rest" }
        else { Remove-ItemProperty -Path $CmdKey -Name AutoRun -ErrorAction SilentlyContinue; Ok 'cmd AutoRun removed (it held only our macros)' }
    }
    Remove-Item -LiteralPath $MacroFile -Force -ErrorAction SilentlyContinue
}

# --- проверка ----------------------------------------------------------------
# Запуск утилиты с ключом версии. 0xC0000135 (-1073741515) - Windows не нашла
# DLL, 0xC000007B (-1073741701) - DLL не той разрядности.
function Test-Tool {
    param([string] $Name)
    $exe = Join-Path $ShimDir "$Name.exe"
    if (-not (Test-Path $exe)) { return [PSCustomObject]@{ Command = $Name; Status = 'MISSING'; Version = '' } }
    # Через gsudo проверка вызвала бы окно UAC - запускается сама программа
    if (Test-ShimElevated $Name) { $real = Get-ShimTarget $Name; if ($real -and (Test-Path -LiteralPath $real)) { $exe = $real } }
    $out = @(& $exe $Checks[$Name] 2>&1 | ForEach-Object { "$_" } | Where-Object { $_.Trim() })
    if (@(-1073741515, -1073741701) -contains $LASTEXITCODE) { return [PSCustomObject]@{ Command = $Name; Status = 'NO DLL'; Version = '' } }
    $ver = "$($out | Select-Object -First 1)".Trim(); if ($ver.Length -gt 70) { $ver = $ver.Substring(0, 70) }
    return [PSCustomObject]@{ Command = $Name; Status = 'ok'; Version = $ver }
}
# Проверка всех утилит. Не запускается из-за DLL - выяснить по самому .exe,
# каких DLL нет; Visual C++ 2015-2022 поставить и проверить ещё раз; что
# поставить не вышло - в шаги руками.
function Invoke-Check {
    param($State, [string[]] $Skip = @())
    $rows = @(foreach ($n in $Checks.Keys) { if ($Skip -notcontains $n) { Test-Tool $n } })
    # Страховка: что не поставилось сразу после пакетов
    $need = Get-DllNeeds @($rows | Where-Object Status -eq 'NO DLL' | ForEach-Object Command)
    Install-NeededVc $need $State
    if ($script:Fixed.Count) {
        $rows = @($rows | ForEach-Object { if ($script:Fixed[$_.Command]) { Test-Tool $_.Command } else { $_ } })
    }
    # Шаги руками - только для того, что так и не запустилось
    $still = @($rows | Where-Object Status -eq 'NO DLL' | ForEach-Object Command)
    $explained = @()
    foreach ($x in @($need.Values)) {
        $tools = @($x.Tools | Where-Object { $still -contains $_ })
        if (-not $tools.Count) { continue }
        $explained += $tools
        $list = $tools -join ', '
        if (-not $x.Redist) {
            Add-Step 30 "${list}: $($x.Dlls -join ', ') missing. It is not part of Visual C++, so the script cannot install it." @('Send the log. Its path is in the last line.')
        } elseif ($x.Redist.Auto) {
            Add-VcStep $x.Arch $tools
        } else {
            $file = if ($x.Arch -eq 'x86') { 'vcredist_x86.exe' } else { 'vcredist_x64.exe' }
            Add-Step 10 "Install $($x.Redist.Name) $($x.Arch). Without it, these do not start: $list" @(
                "Download page:      $($x.Redist.Page)", "File on that page:  $file")
        }
    }
    $unknown = @($still | Where-Object { $explained -notcontains $_ })
    if ($unknown.Count) {
        Add-Step 30 "$($unknown -join ', ') do not start, and the script could not find which DLL is missing" @('Send the log. Its path is in the last line.')
    }
    $rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
    return $rows
}
function Get-CheckSections {
    param($Rows)
    return @(
        @{ Title = 'Working';         Color = 'Green'; Items = @($Rows | Where-Object Status -eq 'ok'      | ForEach-Object Command) }
        @{ Title = 'Do not start';    Color = 'Red';   Items = @($Rows | Where-Object Status -eq 'NO DLL'  | ForEach-Object Command); Tail = ' - libraries are missing, see the steps below' }
        @{ Title = 'Far Manager';     Color = 'Green'; Items = @($script:FarDone | Select-Object -Unique) }
        @{ Title = 'Not installed';   Color = 'Red';   Items = @($Rows | Where-Object Status -eq 'MISSING' | ForEach-Object Command); Tail = ' - the reason is in the warnings' }
    )
}
function Add-UsageNotes {
    param($Rows, $State)
    # Far и nmap ставятся только по -WithFar/-WithNmap: чего нет - как добавить
    $have = Get-ScoopInstalled
    if ($have -notcontains 'far')  { Add-Note 'Far Manager is not installed. To add it:  .\Install-LinuxTools.ps1 -WithFar' }
    if ($have -notcontains 'nmap') { Add-Note 'nmap, ncat are not installed. To add them:  .\Install-LinuxTools.ps1 -WithNmap' }
    if (@($Rows | Where-Object { @('trip', 'nmap') -contains $_.Command -and $_.Status -eq 'ok' }).Count) {
        Add-Note 'mtr, nmap and nping ask for administrator rights themselves (through gsudo): they need raw network access. trip without "mtr" does not.'
    }
    if ($have -contains 'curl' -and -not $State.ProfileBlock) {
        Add-Note 'curl and wget from Scoop: without -LinuxFirst "curl" is still Windows'' own (C:\Windows\System32\curl.exe), and in PowerShell 5.1 "curl"/"wget" are Invoke-WebRequest. Run with -LinuxFirst to make them open the new ones.'
    }
    if ($have -contains 'gsudo') {
        # Scoop даёт gsudo ярлык 'sudo'; на Windows 11 со включённым своим sudo
        # тот стоит в системном PATH раньше - надёжное имя gsudo
        Add-Note 'Run a command as administrator in the same window:  gsudo <command>  (on Windows 11 "sudo" may open Windows'' own sudo)'
    }
    Add-Note 'Update later:  .\Install-LinuxTools.ps1 -Update'
    Add-Note 'Remove all:    .\Install-LinuxTools.ps1 -Uninstall'
    if ($script:Changed) { Add-Step 90 'Open a new PowerShell or cmd window: old windows do not see the new commands' }
}

# Шаги 2 и 3: все пакеты скрипта. Уже стоящие пропускаются, поэтому -Update
# через эту же функцию доставляет пакеты, добавленные в скрипт позже.
# git нужен самому Scoop. `scoop install` перед каждым пакетом проверяет, не
# устарел ли Scoop, и запускает scoop-update.ps1, а тот без git обрывается:
# "Scoop uses Git to update itself. Run 'scoop install git' and try again." -
# сообщение перед каждой утилитой, и -Update ничего не обновляет. Поэтому git
# ставится сразу после Scoop, до первой утилиты. Bucket main, скачанный без
# git архивом, Scoop при первом `scoop update` сам переводит на git.
function Assert-Git {
    param($State)
    $g = Get-Command git -ErrorAction SilentlyContinue
    if ($g) { Ok "git: $($g.Source) (Scoop needs it for updates)"; return }
    Write-Host '  ...  git - Scoop needs it to update itself and the package lists'
    # --no-update-scoop: иначе scoop install сначала пробует обновить Scoop -
    # а без git это и есть то самое сообщение
    Install-ScoopPackage 'git' $null $State -NoUpdateScoop
    Update-SessionPath
}

# Цвета имён файлов для eza (ll), lsd, ls (uutils), fd - переменная
# LS_COLORS, колонки eza - EZA_COLORS. Без LS_COLORS типы файлов идут цветами
# палитры консоли, а синий там - тёмный #0037DA: папки почти не видны. На
# Windows lsd читает именно LS_COLORS (README lsd, "custom color schemes for
# Windows"). Цвета - из палитры Linux-машины пользователя
# (~/.config/lscolors.sh, 2026-10-30), но не вся она: переменная окружения
# пользователя длиннее 2047 знаков до новых окон не доходит - Проводник
# пересобирает окружение с расчётом на 2048 знаков (статья Microsoft "Error
# messages after you change the 2047 character limit in an environment
# variable"). Полная палитра - 16 000 знаков; здесь типы файлов и частые
# расширения Windows (1835 знаков), плюс exe/cmd/ps1/msi цветом программ.
# Ссылки (ln) - не подчёркнутый зелёный, как на Linux, а плашка: тёмный текст
# на бирюзовом фоне. В Windows ссылки-папки (C:\Users\All Users и т.п.) иначе
# не отличить: ll на них показывает саму ссылку, а не содержимое.
$LsColorsValue = 'di=1;38;2;127;187;179:ln=1;38;2;30;30;30;48;2;78;201;176:or=1;38;2;230;126;128:ex=1;38;2;167;192;128:pi=38;2;230;152;117:so=38;2;230;152;117:bd=38;2;219;188;127:cd=38;2;219;188;127;1:ow=38;2;219;188;127;1:tw=38;2;127;187;179:st=38;2;127;187;179:fi=0:no=0:*.7z=38;2;230;152;117:*.zip=38;2;230;152;117:*.rar=38;2;230;152;117:*.tar=38;2;230;152;117:*.gz=38;2;230;152;117:*.tgz=38;2;230;152;117:*.xz=38;2;230;152;117:*.bz2=38;2;230;152;117:*.zst=38;2;230;152;117:*.cab=38;2;230;152;117:*.iso=38;2;230;152;117:*.jar=38;2;230;152;117:*.png=38;2;214;153;182:*.jpg=38;2;214;153;182:*.jpeg=38;2;214;153;182:*.gif=38;2;214;153;182:*.bmp=38;2;214;153;182:*.svg=38;2;214;153;182:*.ico=38;2;214;153;182:*.webp=38;2;214;153;182:*.mp4=38;2;127;187;179:*.mkv=38;2;127;187;179:*.avi=38;2;127;187;179:*.mov=38;2;127;187;179:*.mp3=38;2;131;192;146;1:*.wav=38;2;131;192;146;1:*.flac=38;2;131;192;146;1:*.ogg=38;2;131;192;146;1:*.pdf=38;2;127;187;179:*.doc=38;2;127;187;179:*.docx=38;2;127;187;179:*.xls=38;2;127;187;179:*.xlsx=38;2;127;187;179:*.ppt=38;2;127;187;179:*.pptx=38;2;127;187;179:*.md=38;2;255;95;215:*.txt=38;2;211;198;170:*.csv=38;2;127;187;179:*.py=38;2;131;192;146:*.js=38;2;131;192;146;1:*.ts=38;2;131;192;146;1:*.go=38;2;131;192;146:*.rs=38;2;131;192;146:*.c=38;2;131;192;146:*.cpp=38;2;131;192;146:*.h=38;2;131;192;146:*.cs=38;2;131;192;146:*.java=38;2;131;192;146;1:*.sql=38;2;131;192;146:*.html=38;2;230;152;117;1:*.css=38;2;131;192;146;1:*.json=38;2;95;175;255:*.yaml=38;2;95;215;215:*.yml=38;2;95;215;215:*.toml=38;2;219;188;127:*.xml=38;2;219;188;127:*.ini=1:*.sh=38;2;167;192;128:*.bat=38;2;167;192;128:*.pem=38;2;230;126;128;3:*.p12=38;2;230;126;128;3:*.log=38;2;122;132;120:*.tmp=38;2;122;132;120:*.bak=38;2;122;132;120:*.dll=38;2;122;132;120:*.exe=1;38;2;167;192;128:*.cmd=1;38;2;167;192;128:*.ps1=1;38;2;167;192;128:*.msi=1;38;2;167;192;128'
$EzaColorsValue = 'oc=38;2;122;132;120:ur=38;2;219;188;127:uw=38;2;230;126;128:ux=38;2;167;192;128:ue=38;2;167;192;128:gr=38;2;219;188;127:gw=38;2;230;126;128:gx=38;2;167;192;128:tr=38;2;219;188;127:tw=38;2;230;126;128:tx=38;2;167;192;128:su=38;2;214;153;182:sf=38;2;214;153;182:xa=38;2;133;146;137:nb=38;2;157;169;160:nk=38;2;131;192;146:nm=38;2;219;188;127:ng=38;2;230;152;117:nt=38;2;230;126;128:sb=38;2;133;146;137:uu=38;2;219;188;127:uR=38;2;230;152;117:un=38;2;157;169;160:gu=38;2;157;169;160:gR=38;2;157;169;160:gn=38;2;157;169;160:da=38;2;127;187;179:ga=38;2;167;192;128:gm=38;2;219;188;127:gd=38;2;230;126;128:gv=38;2;214;153;182:gt=38;2;131;192;146:gi=38;2;122;132;120:gc=1;38;2;230;126;128:lc=38;2;133;146;137:lm=38;2;133;146;137:in=38;2;133;146;137:bl=38;2;133;146;137:df=38;2;133;146;137:ds=38;2;133;146;137:hd=38;2;157;169;160:lp=38;2;131;192;146:xx=38;2;122;132;120'
# Переменная окружения пользователя: ставится, только если своей нет;
# State.<Name>Set - что её поставил скрипт (для отката)
function Set-UserEnvColors {
    param($State, [string] $Name, [string] $Value)
    $flag = "${Name}Set" -replace '_', ''
    if ($Value.Length -gt 2047) { Warn "$Name not set: $($Value.Length) characters, Windows passes at most 2047 to new windows"; return }
    $cur = [Environment]::GetEnvironmentVariable($Name, 'User')
    if ($cur -and -not $State.$flag) { Ok "$Name - your own value is set, left alone"; return }
    if ($cur -eq $Value) { Ok "$Name - set"; return }
    [Environment]::SetEnvironmentVariable($Name, $Value, 'User')
    Set-Item -Path "Env:$Name" -Value $Value
    $State | Add-Member -NotePropertyName $flag -NotePropertyValue $true -Force; Save-State $State
    $script:Changed = $true
    Ok "$Name set (new windows)"
}
# lsd: подпись у ссылки - '.\'  ⇒ link to  C:\ProgramData. Параметр
# symlink-arrow (doc/samples/config-sample.yaml lsd). lsd ищет config.yaml в
# %USERPROFILE%\.config\lsd, потом в %APPDATA%\lsd; есть свой - не трогать.
$LsdConfigFile = Join-Path $env:APPDATA 'lsd\config.yaml'
$LsdConfigText = "# Install-LinuxTools: lsd settings`nsymlink-arrow: `"$([char]0x21D2) link to`"`n"
# gdu: цвета в %USERPROFILE%\.gdu.yaml (style, configuration.md gdu 5.38).
# Не стандартные цвета gdu (#2479D0, #E67100, #3498DB - их пишет
# gdu --write-config), а палитра приглашения oh-my-posh и курсора Far:
# только раздел style - остальное gdu берёт по умолчанию. Свой файл не трогать.
$GduConfigFile = Join-Path $env:USERPROFILE '.gdu.yaml'
$GduConfigText = @'
# Install-LinuxTools: gdu colors (Material, as the oh-my-posh prompt and Far)
# top-level key, not under style (configuration.md of gdu)
show-relative-size: true
style:
  # size bar from # instead of the partial blocks: Consolas in the classic
  # console has no such characters and shows boxes with ?
  use-old-size-bar: true
  # число процентов рядом с полоской (61.4%)
  show-bar-percentage: true
  selected-row:
    text-color: "#FFFFFF"
    background-color: "#4B5263"
  marked:
    text-color: "#000000"
    background-color: "#3DDC84"
  header:
    text-color: "#000000"
    background-color: "#3DDC84"
  footer:
    text-color: "#EEEEEE"
    background-color: "#124B55"
    number-color: "#FFD54F"
  result-row:
    number-color: "#FFD54F"
    directory-color: "#42A5F5"
'@
function Set-GduConfig {
    param($State)
    if ((Test-Path -LiteralPath $GduConfigFile) -and -not $State.GduConfig) { Ok "gdu config - your own file is there, left alone: $GduConfigFile"; return }
    [IO.File]::WriteAllText($GduConfigFile, $GduConfigText.Replace("`r`n", "`n"))     # без BOM
    if (-not $State.GduConfig) { $State | Add-Member -NotePropertyName GduConfig -NotePropertyValue $true -Force; Save-State $State }
    Ok "gdu colors: $GduConfigFile"
}
# rustscan: по умолчанию после скана сам запускает nmap (--scripts default), если
# nmap есть. Пользователю нужен только скан (2026-12-21) - scripts = "None" в
# %USERPROFILE%\.rustscan.toml. Значение из файла rustscan ставит ПОВЕРХ
# командной строки (src/input.rs, merge_required), поэтому --scripts default
# его не перебьёт; nmap - ключом -n (--no-config: без этого файла). Через
# ярлык Scoop нельзя: ключ, повторённый в ярлыке и в команде, rustscan
# отвергает. Свой файл не трогать.
$RustscanConfigFile = Join-Path $env:USERPROFILE '.rustscan.toml'
$RustscanConfigText = @'
# Install-LinuxTools: port scan only, no nmap afterwards.
# rustscan -n ... ignores this file and runs nmap on the open ports.
scripts = "None"
'@
function Set-RustscanConfig {
    param($State)
    if ((Test-Path -LiteralPath $RustscanConfigFile) -and -not $State.RustscanConfig) { Ok "rustscan config - your own file is there, left alone: $RustscanConfigFile"; return }
    [IO.File]::WriteAllText($RustscanConfigFile, $RustscanConfigText.Replace("`r`n", "`n"))     # без BOM
    if (-not $State.RustscanConfig) { $State | Add-Member -NotePropertyName RustscanConfig -NotePropertyValue $true -Force; Save-State $State }
    Ok "rustscan: port scan only, no nmap (rustscan -n runs nmap): $RustscanConfigFile"
}
function Set-LsdConfig {
    param($State)
    $own = @((Join-Path $env:USERPROFILE '.config\lsd\config.yaml'), $LsdConfigFile) | Where-Object { Test-Path -LiteralPath $_ }
    if ($own -and -not $State.LsdConfig) { Ok "lsd config - your own file is there, left alone: $($own[0])"; return }
    $dir = Split-Path -Parent $LsdConfigFile
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [IO.File]::WriteAllText($LsdConfigFile, $LsdConfigText)     # UTF-8 без BOM
    if (-not $State.LsdConfig) { $State | Add-Member -NotePropertyName LsdConfig -NotePropertyValue $true -Force; Save-State $State }
    Ok "lsd: links shown as  name $([char]0x21D2) link to target"
}
function Set-LsColors {
    param($State)
    Set-UserEnvColors $State 'LS_COLORS' $LsColorsValue
    Set-UserEnvColors $State 'EZA_COLORS' $EzaColorsValue
    # Найденное grep - жирным зелёным, как export GREP_COLORS='mt=1;32'
    # (просьба пользователя 2026-11-03); подсветку включает --color=auto в ярлыке
    if ((Get-ScoopInstalled) -contains 'grep') { Set-UserEnvColors $State 'GREP_COLORS' 'mt=1;32' }
    # less: R - цвет из конвейера (grep --color=always ... | less) цветом, а не
    # кодами ESC[. F и X - как git ставит сам, пока LESS не задана: короткий
    # вывод без листалки, экран после выхода не чистится; с одним -R git log
    # всегда открывался бы в листалке (выбор пользователя 2026-11-03).
    # -Da - "SGR mode" сборки для Windows: коды цвета идут в консоль как есть
    # (output.c, win_flush). Без него less переводит их в цвета консоли сам, и
    # с -FRX короткий вывод на Win11 выходил без цвета; с -Da - зелёный
    # (проверено пользователем 2026-11-03). -FRX без -Da было в 9a12eb2.
    if ((Get-ScoopInstalled) -contains 'less') { Set-UserEnvColors $State 'LESS' '-FRX -Da' }
    if ((Get-ScoopInstalled) -contains 'lsd') { Set-LsdConfig $State }
    if ((Get-ScoopInstalled) -contains 'gdu') { Set-GduConfig $State }
    if ((Get-ScoopInstalled) -contains 'rustscan') { Set-RustscanConfig $State }
}
function Remove-LsColors {
    param($State)
    $done = @()
    foreach ($n in 'LS_COLORS', 'EZA_COLORS', 'GREP_COLORS', 'LESS') {
        $flag = "${n}Set" -replace '_', ''
        if (-not $State.$flag) { continue }
        [Environment]::SetEnvironmentVariable($n, $null, 'User')
        Ok "removed: $n"; $done += $n
    }
    if ($State.GduConfig -and (Test-Path -LiteralPath $GduConfigFile)) {
        Remove-Item -LiteralPath $GduConfigFile -Force -ErrorAction SilentlyContinue
        Ok "removed: $GduConfigFile"; $done += 'gdu config'
    }
    if ($State.RustscanConfig -and (Test-Path -LiteralPath $RustscanConfigFile)) {
        Remove-Item -LiteralPath $RustscanConfigFile -Force -ErrorAction SilentlyContinue
        Ok "removed: $RustscanConfigFile"; $done += 'rustscan config'
    }
    if ($State.LsdConfig -and (Test-Path -LiteralPath $LsdConfigFile)) {
        Remove-Item -LiteralPath $LsdConfigFile -Force -ErrorAction SilentlyContinue
        Ok "removed: $LsdConfigFile"; $done += 'lsd config'
    }
    return $done
}

# Серая подсказка из истории в PowerShell (-LinuxFirst): PSReadLine
# PredictionSource History - с версии 2.1, а Windows PowerShell 5.1 приходит
# с 2.0.0. Свежий PSReadLine - с PSGallery для текущего пользователя
# (Documents\WindowsPowerShell\Modules, в PSModulePath раньше встроенного),
# как велит README PSReadLine. Ставит отдельный powershell.exe -NoProfile:
# скрипт мог быть запущен из pwsh 7 со своей папкой модулей. Свой PSReadLine
# 2.1+ не трогается. State.PSReadLine - поставленные скриптом версии.
$WinPs   = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$PsModDir = Join-Path $Docs 'WindowsPowerShell\Modules'
# Модули PSGallery для -LinuxFirst: имя -> минимальная версия, которой
# достаточно (свой модуль не ниже неё не трогается). posh-git - ветка и
# изменения git в приглашении, Tab по командам git; PSFzf - Ctrl+R (история)
# и Ctrl+T (файлы) через fzf (пакет Scoop fzf).
$GalleryModules = [ordered]@{ 'PSReadLine' = '2.1'; 'posh-git' = '1.0'; 'PSFzf' = '2.0' }
function Get-ModVersions {
    param([string] $Name)
    $d = Join-Path $PsModDir $Name
    if (-not (Test-Path -LiteralPath $d)) { return @() }
    return @(Get-ChildItem -LiteralPath $d -Directory | ForEach-Object { try { [version]$_.Name } catch { } } | Sort-Object -Descending)
}
# Свои версии модуля: State.GalleryModules ("Имя/версия"), для PSReadLine
# ещё State.PSReadLine (так записывали версии до 2026-10-31)
function Get-OurModVersions {
    param($State, [string] $Name)
    $v = @($State.GalleryModules | Where-Object { $_ -like "$Name/*" } | ForEach-Object { $_.Split('/')[1] })
    if ($Name -eq 'PSReadLine') { $v += @($State.PSReadLine | Where-Object { $_ }) }
    return $v
}
function Install-GalleryModule {
    param($State, [string] $Name, [version] $Min)
    if (-not $State.PSObject.Properties['GalleryModules']) { $State | Add-Member -NotePropertyName GalleryModules -NotePropertyValue @() }
    $before = Get-ModVersions $Name
    if ($before.Count -and $before[0] -ge $Min -and -not (Get-OurModVersions $State $Name).Count) { Ok "$Name $($before[0]) - yours, left alone"; return }
    $dir = (Join-Path $PsModDir $Name).Replace("'", "''")
    $cmd = "[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072; `$ProgressPreference = 'SilentlyContinue'; " +
           "Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null; " +
           "`$v = (Find-Module $Name -Repository PSGallery -ErrorAction Stop).Version; " +
           "if (-not (Test-Path (Join-Path '$dir' `$v))) { Install-Module $Name -RequiredVersion `$v -Repository PSGallery -Scope CurrentUser -Force -AllowClobber -ErrorAction Stop }"
    Write-Host "  ...  $Name from PSGallery"
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $out = (& $WinPs -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command $cmd 2>&1 | Out-String).Trim() }
    finally { $ErrorActionPreference = $eap }
    $after = Get-ModVersions $Name
    if (-not $after.Count -or $after[0] -lt $Min) {
        Warn "$Name not installed: $out"
        Add-Step 60 "$Name for PowerShell: in Windows PowerShell run  Install-Module $Name -Repository PSGallery -Scope CurrentUser -Force  then open a new window"
        return
    }
    $new = @($after | Where-Object { $before -notcontains $_ } | ForEach-Object { "$Name/$_" })
    if ($new.Count) { $State.GalleryModules = @(@($State.GalleryModules | Where-Object { $_ }) + $new); Save-State $State; $script:Changed = $true; Ok "$Name $($after[0]) installed (new windows)" }
    else { Ok "$Name $($after[0]) - up to date" }
}
# Серая подсказка из истории (PSReadLine 2.1+: Windows PowerShell 5.1
# приходит с 2.0.0), posh-git, fzf + PSFzf - для -LinuxFirst. Модули ставит
# отдельный powershell.exe -NoProfile в Documents\WindowsPowerShell\Modules
# (как велят README PSReadLine и posh-git): скрипт мог быть запущен из pwsh 7.
function Install-ShellModules {
    param($State)
    Install-ScoopPackage 'fzf' $null $State
    foreach ($n in $GalleryModules.Keys) { Install-GalleryModule $State $n ([version]$GalleryModules[$n]) }
}
# Удаление модулей. Окно PowerShell, в котором идёт -Uninstall, само держит
# PSReadLine и PSFzf (DLL загружены) - их папки удаляет скрытый
# powershell -NoProfile после закрытия этого окна (Wait-Process). Держит их
# ещё и другое окно Windows PowerShell - тогда шаг вручную.
function Remove-ShellModules {
    param($State)
    $done = @(); $locked = @()
    foreach ($n in $GalleryModules.Keys) {
        foreach ($v in @(Get-OurModVersions $State $n)) {
            $d = Join-Path (Join-Path $PsModDir $n) $v
            if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue }
            if (Test-Path -LiteralPath $d) { $locked += [PSCustomObject]@{ Name = "$n $v"; Dir = $d } }
            else { Ok "removed: $n $v"; $done += "$n $v" }
        }
        $md = Join-Path $PsModDir $n
        if ((Test-Path -LiteralPath $md) -and -not @(Get-ChildItem -LiteralPath $md -Force).Count) { Remove-Item -LiteralPath $md -Force -ErrorAction SilentlyContinue }
    }
    if (-not $locked.Count) { return $done }
    $others = @(Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID } |
        Where-Object { try { @($_.Modules | Where-Object { $_.FileName -like "$PsModDir*" }).Count } catch { $false } })
    if ($others.Count) {
        foreach ($l in $locked) {
            Warn "$($l.Name) is in use by another open PowerShell window"
            Add-Step 85 "Close all PowerShell windows, then in cmd:  rmdir /s /q `"$($l.Dir)`""
        }
        return $done
    }
    $list = ($locked | ForEach-Object { "'" + $_.Dir.Replace("'", "''") + "'" }) -join ','
    $cmd = "Wait-Process -Id $PID -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2; " +
           "foreach (`$d in @($list)) { Remove-Item -LiteralPath `$d -Recurse -Force -ErrorAction SilentlyContinue; " +
           "`$p = Split-Path -Parent `$d; if ((Test-Path -LiteralPath `$p) -and -not @(Get-ChildItem -LiteralPath `$p -Force).Count) { Remove-Item -LiteralPath `$p -Force -ErrorAction SilentlyContinue } }"
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
    try {
        Start-Process -FilePath $WinPs -WindowStyle Hidden -ArgumentList @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $enc) | Out-Null
        foreach ($l in $locked) {
            Write-Host "  ...  $($l.Name) is in use by this PowerShell window - it will be removed when you close the window"
            $done += "$($l.Name) (after this window closes)"
        }
        Add-Step 85 "Close this PowerShell window: $(@($locked | ForEach-Object { $_.Name.Split(' ')[0] }) -join ' and ') are removed after that"
    } catch {
        foreach ($l in $locked) {
            Warn "$($l.Name) is in use by this PowerShell window"
            Add-Step 85 "Close all PowerShell windows, then in cmd:  rmdir /s /q `"$($l.Dir)`""
        }
    }
    return $done
}
# oh-my-posh (-WithOhMyPosh): приглашение PowerShell - папка, ветка и
# изменения git, время долгой команды, > красным после ошибки. Тема своя, без
# значков Nerd Font: обычные символы, шрифт терминала менять не нужно. Свой
# блок в профиле (после блока -LinuxFirst или до - не важно: posh-git не
# трогает чужое приглашение). Свой oh-my-posh не из пакета скрипта - не трогать.
$OmpConfig = Join-Path $env:USERPROFILE '.config\oh-my-posh\install-linuxtools.omp.json'
$OmpBegin  = '# >>> Install-LinuxTools: oh-my-posh prompt >>>'
$OmpEnd    = '# <<< Install-LinuxTools: oh-my-posh <<<'
# Тема - файл репозитория themes\install-linuxtools.omp.json. Скрипт берёт
# его из папки themes рядом с собой (клон репозитория), а если скрипт скачан
# один - из репозитория на GitHub.
$OmpThemeName = 'install-linuxtools.omp.json'
$OmpThemeUrl  = "https://raw.githubusercontent.com/vadbosh/win-linux-tools/main/themes/$OmpThemeName"
# oh-my-posh в cmd: если стоят и clink, и oh-my-posh скрипта - Lua-скрипт
# themes\oh-my-posh.lua в папку clink (её state directory: clink грузит оттуда
# *.lua). Чужой oh-my-posh.lua там не трогается.
$ClinkOmpLua = Join-Path $env:LOCALAPPDATA 'clink\oh-my-posh.lua'
function Set-ClinkOmp {
    param($State)
    if (-not ($State.OhMyPosh -and @($State.Packages) -contains 'clink' -and @($State.Packages) -contains 'oh-my-posh')) { return }
    if ((Test-Path -LiteralPath $ClinkOmpLua) -and -not $State.ClinkOmp) { Ok "oh-my-posh in cmd - your $ClinkOmpLua is there, left alone"; return }
    $local = Join-Path (Join-Path (Split-Path -Parent $LogFile) 'themes') 'oh-my-posh.lua'
    try {
        $lua = if (Test-Path -LiteralPath $local) { [IO.File]::ReadAllText($local) }
               else { (Invoke-WebRequest -UseBasicParsing -Uri ($OmpThemeUrl -replace '[^/]+$', 'oh-my-posh.lua') -TimeoutSec 30).Content }
    } catch { Warn "oh-my-posh in cmd: themes\oh-my-posh.lua not found next to the script and not downloaded: $($_.Exception.Message)"; return }
    $dir = Split-Path -Parent $ClinkOmpLua
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [IO.File]::WriteAllText($ClinkOmpLua, $lua.Replace("`r`n", "`n"))
    if (-not $State.ClinkOmp) { $State | Add-Member -NotePropertyName ClinkOmp -NotePropertyValue $true -Force; Save-State $State }
    Ok 'oh-my-posh in cmd (clink): the same prompt as in PowerShell (new cmd windows)'
}
function Remove-ClinkOmp {
    param($State)
    if (-not $State.ClinkOmp) { return @() }
    Remove-Item -LiteralPath $ClinkOmpLua -Force -ErrorAction SilentlyContinue
    $State.PSObject.Properties.Remove('ClinkOmp'); Save-State $State
    Ok "removed: $ClinkOmpLua"
    return @('oh-my-posh in cmd')
}
function Remove-OmpBlock {
    foreach ($p in $Profiles) {
        if (-not (Test-Path -LiteralPath $p)) { continue }
        $text = Get-Content -LiteralPath $p -Raw
        $new = [regex]::Replace($text, "(?s)\r?\n*$([regex]::Escape($OmpBegin)).*?$([regex]::Escape($OmpEnd))\r?\n?", "`r`n")
        if ($new -ne $text) { Set-Content -LiteralPath $p -Value $new.TrimEnd() -Encoding UTF8 }
    }
}
function Install-OhMyPosh {
    param($State)
    if ((Get-Command oh-my-posh -ErrorAction SilentlyContinue) -and @($State.Packages) -notcontains 'oh-my-posh') { Ok 'oh-my-posh - yours, left alone'; return }
    Install-ScoopPackage 'oh-my-posh' $null $State
    if ((Get-ScoopInstalled) -notcontains 'oh-my-posh') { return }
    $dir = Split-Path -Parent $OmpConfig
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $local = Join-Path (Join-Path (Split-Path -Parent $LogFile) 'themes') $OmpThemeName
    try {
        if (Test-Path -LiteralPath $local) { $theme = [IO.File]::ReadAllText($local) }
        else { $theme = (Invoke-WebRequest -UseBasicParsing -Uri $OmpThemeUrl -TimeoutSec 30).Content }
        $null = $theme | ConvertFrom-Json
    } catch { Warn "oh-my-posh theme not found next to the script (themes\$OmpThemeName) and not downloaded: $($_.Exception.Message)"; return }
    [IO.File]::WriteAllText($OmpConfig, $theme.Replace("`r`n", "`n"))     # без BOM
    $cfg = $OmpConfig.Replace("'", "''")
    # Набираемая команда ярче: цвета PSReadLine (по умолчанию ключи и операторы
    # тёмно-серые). Цвет - escape-последовательность 24 бит, как в теме
    $psrl = "if ((Get-Module PSReadLine).Version -ge [version]'2.1') { `$e = [char]27; try { Set-PSReadLineOption -Colors @{ " +
            "Command = `"`$e[38;2;255;213;79m`"; Parameter = `"`$e[38;2;176;190;197m`"; Operator = `"`$e[38;2;176;190;197m`"; " +
            "String = `"`$e[38;2;128;203;196m`"; Variable = `"`$e[38;2;105;240;174m`"; Number = `"`$e[38;2;244;143;177m`"; " +
            "Keyword = `"`$e[38;2;100;181;246m`"; Type = `"`$e[38;2;206;147;216m`"; Member = `"`$e[38;2;224;224;224m`"; " +
            "Comment = `"`$e[38;2;129;199;132m`"; Default = `"`$e[38;2;238;238;238m`"; InlinePrediction = `"`$e[38;2;120;144;156m`" } } catch { } }"
    # Метка тома в приглашении, "[MYDISK D:\]" (просьба пользователя
    # 2026-11-21): oh-my-posh перед каждым приглашением зовёт Set-PoshContext
    # (docs: configuration/templates), тема берёт .Env.WLT_VOLLABEL. Метка -
    # из DriveInfo, один раз на диск за окно; UNC и не файловые пути - без
    # метки. Пустое значение убирает переменную, тема тогда метку не пишет.
    $ctx = @(
        '$global:WltVolLabels = @{}',
        'function global:Set-WltPoshContext([bool] $originalStatus) {',
        '    $l = ''''',
        '    if ($PWD.Provider.Name -eq ''FileSystem'') {',
        '        $r = [IO.Path]::GetPathRoot($PWD.ProviderPath)',
        '        if ($r -match ''^[A-Za-z]:\\$'') {',
        '            if (-not $global:WltVolLabels.ContainsKey($r)) { try { $global:WltVolLabels[$r] = ([IO.DriveInfo]::new($r)).VolumeLabel } catch { $global:WltVolLabels[$r] = '''' } }',
        '            $l = $global:WltVolLabels[$r]',
        '        }',
        '    }',
        '    $env:WLT_VOLLABEL = $l',
        '}',
        'New-Alias -Name Set-PoshContext -Value Set-WltPoshContext -Scope Global -Force')
    $lines = @($OmpBegin, "if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) { oh-my-posh init pwsh --config '$cfg' | Invoke-Expression }") + $ctx + @($psrl, $OmpEnd)
    Remove-OmpBlock
    foreach ($p in $Profiles) {
        $pd = Split-Path -Parent $p
        if (-not (Test-Path $pd)) { New-Item -ItemType Directory -Force -Path $pd | Out-Null }
        $text = if (Test-Path -LiteralPath $p) { Get-Content -LiteralPath $p -Raw } else { '' }
        Set-Content -LiteralPath $p -Value (("$text".TrimEnd() + "`r`n`r`n" + ($lines -join "`r`n")).TrimStart() + "`r`n") -Encoding UTF8
    }
    if (-not $State.OhMyPosh) { $State | Add-Member -NotePropertyName OhMyPosh -NotePropertyValue $true -Force; Save-State $State; $script:Changed = $true }
    Ok 'oh-my-posh: PowerShell prompt with folder, git branch and changes, slow command time (new windows)'
    Set-ClinkOmp $State
    # Шрифт с иконками скрипт ставит сам (Install-NerdFont), Windows Terminal
    # получает его из themes\settings.json - не предупреждение, а подсказка
    Write-Host '  --   oh-my-posh: the script theme uses plain characters. Other themes draw icons:' -ForegroundColor Gray
    Write-Host '       they need JetBrainsMono Nerd Font (the script installs it). Windows Terminal' -ForegroundColor Gray
    Write-Host '       gets it from the script; in another terminal, choose it in its settings.' -ForegroundColor Gray
}
function Remove-OhMyPosh {
    param($State)
    if (-not $State.OhMyPosh) { return @() }
    $gone = @(Remove-ClinkOmp $State)
    Remove-OmpBlock
    Remove-Item -LiteralPath $OmpConfig -Force -ErrorAction SilentlyContinue
    $State.PSObject.Properties.Remove('OhMyPosh'); Save-State $State
    Ok 'removed: oh-my-posh prompt (profile block, theme)'
    return $gone + @('oh-my-posh prompt')
}

# clink (-WithClink): bash-подобная строка в cmd - серая подсказка из
# истории (autosuggest.enable), Tab-меню, поиск, и макросы doskey работают
# после | и &. Запуск с cmd - clink autorun install (AutoRun в HKCU) из
# apps\clink\current: путь current Scoop переводит на новую версию. Свой
# clink в AutoRun (не из пакета скрипта) не трогается.
# Окна cmd, в которые встроен clink: держат его DLL, настройки и историю
# пакета скрипта (DLL из $ScoopRoot\apps\clink; clink другого пользователя
# или свой не мешает удалению).
function Get-ClinkCmdWindows {
    $dir = (Join-Path $ScoopRoot 'apps\clink') + '\'
    return @(Get-Process cmd -ErrorAction SilentlyContinue | Where-Object { try { @($_.Modules | Where-Object { $_.ModuleName -like 'clink*' -and "$($_.FileName)".StartsWith($dir, [StringComparison]::OrdinalIgnoreCase) }).Count } catch { $false } })
}
# Предки этого процесса: PowerShell, запущенный из cmd с clink, сам держит
# этот cmd открытым - закрыть «все окна cmd» тогда нельзя, нужно отдельное
# окно PowerShell.
function Get-AncestorPids {
    $ids = @(); $cur = $PID
    for ($i = 0; $i -lt 16; $i++) {
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$cur" -ErrorAction SilentlyContinue
        if (-not $p -or -not $p.ParentProcessId -or $ids -contains [int]$p.ParentProcessId) { break }
        $cur = [int]$p.ParentProcessId; $ids += $cur
    }
    return $ids
}
# Перед удалением: Far и окна cmd с clink держат файлы. Тогда ничего не
# менять и попросить закрыть - иначе часть останется, а полный -Uninstall
# удалит state.json, и повторный запуск уже не будет знать, что доделать.
function Assert-NothingBusy {
    param($State, [switch] $Far, [switch] $Clink)
    $busy = @()
    if ($Far -and @($State.Packages) -contains 'far' -and (Test-FarRunning)) { $busy += 'Far Manager' }
    if ($Clink -and @($State.Packages) -contains 'clink') {
        $cmds = @(Get-ClinkCmdWindows)
        if ($cmds.Count) {
            $mine = @(Get-AncestorPids)
            if (@($cmds | Where-Object { $mine -contains $_.Id }).Count) {
                Warn ('This PowerShell was started from cmd with clink (it keeps clink in use). ' +
                    'Close it, open PowerShell itself (Start menu or Win+R powershell; in Windows Terminal a PowerShell tab), run the same command again - nothing was changed')
                Finish 1
            }
            $busy += "all cmd windows (clink runs in them; cmd PID $(@($cmds | ForEach-Object { $_.Id }) -join ', '))"
        }
    }
    if (-not $busy.Count) { return }
    Warn "Close $($busy -join ' and '), then run the same command again from PowerShell - nothing was changed"
    Finish 1
}
function Get-ClinkBat { return (Join-Path $ScoopRoot 'apps\clink\current\clink.bat') }
function Get-CmdAutoRun { return "$((Get-ItemProperty -Path $CmdKey -Name AutoRun -ErrorAction SilentlyContinue).AutoRun)" }
function Install-Clink {
    param($State)
    if ((Get-CmdAutoRun) -match 'clink' -and @($State.Packages) -notcontains 'clink') { Ok 'clink - yours is already in cmd AutoRun, left alone'; return }
    Install-ScoopPackage 'clink' $null $State
    $bat = Get-ClinkBat
    if (-not (Test-Path -LiteralPath $bat)) { return }
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try {
        if ((Get-CmdAutoRun) -notmatch 'clink') { & $bat autorun install 2>&1 | Out-Null }
        & $bat set autosuggest.enable true 2>&1 | Out-Null
        # Клавиши Windows (Tab, Ctrl+F, Ctrl+M...) - как ставит установщик clink
        # с enhanced default settings
        & $bat set clink.default_bindings windows 2>&1 | Out-Null
        # Заставка при старте cmd: одна строка с версией вместо copyright на
        # четыре строки (выбор пользователя, 2026-11-02)
        & $bat set clink.logo short 2>&1 | Out-Null
        # История как в bash (2026-11-03): HISTSIZE=999999, ignoreboth и
        # erasedups (у clink это и так по умолчанию - ставится явно), время
        # команд в history (формат clink по умолчанию "%F %T", как
        # HISTTIMEFORMAT). HISTIGNORE: clink сверяет первое слово, не всю
        # строку, как bash, - "ls -la" тоже не сохранится.
        & $bat set history.max_lines 999999 2>&1 | Out-Null
        & $bat set history.ignore_space true 2>&1 | Out-Null
        & $bat set history.dupe_mode erase_prev 2>&1 | Out-Null
        & $bat set history.time_stamp show 2>&1 | Out-Null
        & $bat set history.dont_add_to_history_cmds 'ls ll la pwd exit history clear' 2>&1 | Out-Null
        # Tab показывает все файлы и папки, как PowerShell: скрытые clink и так
        # показывает (files.hidden), а скрытые системные (Cookies, NetHood,
        # Application Data...) - только с files.system (просьба пользователя
        # 2026-11-10)
        & $bat set files.system true 2>&1 | Out-Null
    } finally { $ErrorActionPreference = $eap }
    if ((Get-CmdAutoRun) -notmatch 'clink') {
        Warn 'clink is installed but not started with cmd'
        Add-Step 60 "Start clink with every cmd window: in cmd run  `"$bat`" autorun install"
        return
    }
    # Свои макросы - первыми в AutoRun (clink мог переписать значение)
    if ($State.CmdAutoRunSet) { Set-CmdMacros $State }
    Set-ClinkInputrc $State
    Set-ClinkOmp $State
    Ok 'clink: starts with every cmd window, grey hints from history (Right arrow accepts)'
}
# Стрелки вверх/вниз в clink - история по набранному началу (как PgUp/PgDn;
# пустая строка - вся история). Tab - как в bash (просьба пользователя
# 2026-11-10; раньше - перебор в строке): complete дописывает общее начало,
# второй Tab показывает все варианты списком. Shift+Tab - перебор по одному
# с конца, как в PowerShell. Блок с метками - в первом найденном
# .inputrc/_inputrc из порядка поиска clink (%CLINK_INPUTRC%, %USERPROFILE%,
# %LOCALAPPDATA%, %APPDATA%), нет такого - в %USERPROFILE%\.inputrc.
# Метка не меняется: по ней находится блок, записанный прошлыми версиями
$InputrcBegin = '# >>> Install-LinuxTools: Up/Down search history by the typed start >>>'
$InputrcEnd   = '# <<< Install-LinuxTools <<<'
function Get-InputrcFile {
    foreach ($d in @($env:CLINK_INPUTRC, $env:USERPROFILE, $env:LOCALAPPDATA, $env:APPDATA) | Where-Object { $_ }) {
        foreach ($n in '.inputrc', '_inputrc') { $f = Join-Path $d $n; if (Test-Path -LiteralPath $f) { return $f } }
    }
    return (Join-Path $env:USERPROFILE '.inputrc')
}
function Remove-InputrcBlock {
    param([string] $File)
    if (-not $File -or -not (Test-Path -LiteralPath $File)) { return }
    $text = [IO.File]::ReadAllText($File)
    $new = [regex]::Replace($text, "(?s)\r?\n*$([regex]::Escape($InputrcBegin)).*?$([regex]::Escape($InputrcEnd))\r?\n?", "`n").Trim()
    if (-not $new) { Remove-Item -LiteralPath $File -Force } else { [IO.File]::WriteAllText($File, $new + "`n") }
}
function Set-ClinkInputrc {
    param($State)
    $file = if ($State.ClinkInputrc) { $State.ClinkInputrc } else { Get-InputrcFile }
    Remove-InputrcBlock $file
    $block = @($InputrcBegin, '$if clink', '"\e[A": history-search-backward', '"\e[B": history-search-forward',
               '"\t": complete', '"\e[Z": old-menu-complete-backward', '$endif', $InputrcEnd) -join "`n"
    $text = if (Test-Path -LiteralPath $file) { [IO.File]::ReadAllText($file).TrimEnd() + "`n`n" } else { '' }
    [IO.File]::WriteAllText($file, $text + $block + "`n")     # без BOM
    if ($State.ClinkInputrc -ne $file) { $State | Add-Member -NotePropertyName ClinkInputrc -NotePropertyValue $file -Force; Save-State $State }
    Ok "clink: Up/Down search history by the typed start, Tab completes as in bash ($file)"
}
function Remove-Clink {
    param($State)
    if (@($State.Packages) -notcontains 'clink') { return @() }
    $keys = @(Remove-ClinkOmp $State)
    if ($State.ClinkInputrc) { Remove-InputrcBlock $State.ClinkInputrc; Ok "removed: clink keys in $($State.ClinkInputrc)"; $keys += 'clink keys'; $State.PSObject.Properties.Remove('ClinkInputrc'); Save-State $State }
    $bat = Get-ClinkBat
    if ((Test-Path -LiteralPath $bat) -and (Get-CmdAutoRun) -match 'clink') {
        $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try { & $bat autorun uninstall 2>&1 | Out-Null } finally { $ErrorActionPreference = $eap }
    }
    # clink autorun uninstall запись не убрал (у пользователя 2026-11-30 она
    # осталась, а папку clink потом удалил scoop uninstall - каждый cmd
    # спотыкался о несуществующий clink.bat). Запись clink из пакета скрипта
    # ($ScoopRoot\apps\clink\...) вырезается сама; чужой clink не трогается.
    $cur = Get-CmdAutoRun
    $m = [regex]::Match($cur, '"?' + [regex]::Escape((Join-Path $ScoopRoot 'apps\clink') + '\') + '[^"&]*"?\s+inject[^&]*', 'IgnoreCase')
    if ($m.Success) {
        $rest = Get-AutoRunWithout $cur $m.Value
        if ($rest) { Set-ItemProperty -Path $CmdKey -Name AutoRun -Value $rest } else { Remove-ItemProperty -Path $CmdKey -Name AutoRun -ErrorAction SilentlyContinue }
    }
    Repair-CmdAutoRun
    if ((Get-CmdAutoRun) -match 'clink') { Warn 'clink is still in cmd AutoRun'; Add-Step 80 'Remove clink from cmd: in cmd run  clink autorun uninstall' ; return @() }
    Ok 'removed: clink from cmd AutoRun'
    $done = $keys + @('clink autorun')
    # Настройки и история clink (state directory из clink info): clink ставил
    # скрипт - удаляются вместе с ним. Открытые окна cmd держат файлы. Перед
    # удалением - копия в backup\clink_<дата-время> рядом со скриптом (папка
    # только для чтения - в %TEMP%); в истории могут быть пароли из команд,
    # поэтому backup\ в .gitignore.
    $data = Join-Path $env:LOCALAPPDATA 'clink'
    if (Test-Path -LiteralPath $data) {
        $copy = $null
        foreach ($root in @((Join-Path (Split-Path -Parent $LogFile) 'backup'), (Join-Path $env:TEMP 'Install-LinuxTools-backup'))) {
            $dest = Join-Path $root "clink_$(Get-Date -Format yyyyMMdd-HHmmss)"
            try {
                New-Item -ItemType Directory -Force -Path $dest -ErrorAction Stop | Out-Null
                Copy-Item -Path (Join-Path $data '*') -Destination $dest -Recurse -Force -ErrorAction Stop
                $copy = $dest; break
            } catch { Remove-Item -LiteralPath $dest -Recurse -Force -ErrorAction SilentlyContinue }
        }
        if (-not $copy) { Warn "clink settings and history not removed: could not back them up ($data)"; return $done }
        Ok "clink settings and history backed up: $copy"
        Remove-Item -LiteralPath $data -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $data) {
            Warn "clink settings and history are in use: $data"
            Add-Step 85 "Close all cmd windows, then in PowerShell:  Remove-Item -Recurse -Force `"$data`""
        } else { Ok "removed: clink settings and history ($data)"; $done += 'clink settings and history' }
    }
    Add-Step 90 'cmd windows that are open now keep clink until you close them'
    return $done
}

# Far и nmap - по выбору: ставятся по -WithFar/-WithNmap; уже стоящие
# (выбраны раньше или поставлены не скриптом) обслуживаются как остальные.
function Install-AllPackages {
    param($State, [string] $N2 = '', [string] $N3 = '', [switch] $AddFar, [switch] $AddNmap, [switch] $AddClink, [switch] $AddOhMyPosh)
    $have = Get-ScoopInstalled
    Say "${N2}Text and file tools"
    foreach ($p in @('uutils-coreutils', 'uutils-findutils', 'grep', 'gawk', 'sed', 'less', 'jq', 'which', 'ripgrep', 'fd', 'lsd',
                     'ugrep', 'bat', 'eza', 'dust', 'gdu', 'duf', 'bottom', 'procs', 'gsudo')) {
        Install-ScoopPackage $p $null $State
    }
    Install-OwnPackage 'edamame' $State
    if ($AddFar -or $have -contains 'far') { Install-ScoopPackage 'far' $null $State; Install-FarExtras $State }
    else { Write-Host '  --   far not installed (add it with -WithFar)' }

    Say "${N3}Network tools"
    foreach ($p in @('bind', 'doggo', 'rustscan', 'trippy', 'xh', 'curl', 'wget')) { Install-ScoopPackage $p $null $State }
    Install-TripFirewall $State
    Install-OwnPackage 'whois' $State
    if ($AddNmap -or $have -contains 'nmap') {
        Install-ScoopPackage 'nmap' $null $State
        if ((Get-ScoopInstalled) -contains 'nmap') { Install-Npcap $State }
    } else { Write-Host '  --   nmap not installed (add it with -WithNmap)' }
    if ($AddClink -or $have -contains 'clink') { Install-Clink $State }
    else { Write-Host '  --   clink not installed (add it with -WithClink)' }
    if ($AddOhMyPosh -or $have -contains 'oh-my-posh') { Install-OhMyPosh $State }
    else { Write-Host '  --   oh-my-posh not installed (add it with -WithOhMyPosh)' }
    Install-NerdFont $State
    Install-TerminalSettings $State
    Add-AliasShims $State
    Set-LsColors $State
    Update-SessionPath
}

Start-Log
Show-RightsNotice
# Окно, где уже был -Uninstall: PSReadLine/PSFzf ещё в памяти, а их файлы
# (*.format.ps1xml) удалены - каждая команда Scoop с Update-FormatData
# пишет "Could not find file ...PSReadLine.format.ps1xml" (Win11,
# 2026-11-07, установка сразу после -Uninstall в том же окне). Модуль,
# загруженный из папки, где его файлов уже нет, - стоп до любых изменений.
$gone = @(Get-Module | Where-Object { $_.ModuleBase -and $_.ModuleBase.StartsWith($PsModDir, [StringComparison]::OrdinalIgnoreCase) } | Where-Object {
    -not (Test-Path -LiteralPath $_.Path) -or @($_.ExportedFormatFiles | Where-Object { -not (Test-Path -LiteralPath $_) }).Count
})
if ($gone.Count) {
    Write-Host "`nSTOP: this PowerShell window still uses $(@($gone | ForEach-Object { "$($_.Name) $($_.Version)" }) -join ', '), whose files were removed (by -Uninstall?)." -ForegroundColor Red
    Write-Host 'Close this window, open a new PowerShell window and run the script there. Nothing was changed.' -ForegroundColor Red
    Finish 2
}

# =============================================================================
#  -Uninstall
# =============================================================================
# -Uninstall -WithFar / -WithNmap: убрать только это дополнение, остальное
# остаётся. Far - с откатом его настроек, плагинов, темы, ярлыка и обёртки far;
# nmap - с ярлыком nc. Npcap остаётся, как и при полном удалении.
if ($Uninstall -and ($WithFar -or $WithNmap -or $WithClink -or $WithOhMyPosh)) {
    $ErrorActionPreference = 'Continue'
    if (-not (Test-Path -LiteralPath $StateFile)) { Warn "Nothing recorded in $StateFile - nothing to roll back."; Finish 0 }
    $st = Get-State
    $removed = @(); $kept = @()
    Say 'Rollback'
    if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) { Warn 'Scoop not found - nothing to remove.'; Finish 1 }
    Assert-NothingBusy $st -Far:$WithFar -Clink:$WithClink
    # Список - по одному элементу: выражение @($(if ...), ... | Where-Object)
    # в Windows PowerShell 5.1 дало пустой список при -Uninstall -WithClink
    $parts = @()
    if ($WithFar)   { $parts += 'far' }
    if ($WithNmap)  { $parts += 'nmap' }
    if ($WithClink) { $parts += 'clink' }
    if ($WithOhMyPosh) { $parts += 'oh-my-posh' }
    Write-Host "  ...  remove only: $($parts -join ', ')"
    foreach ($p in $parts) {
        if (@($st.Packages) -notcontains $p) { Ok "$p - not installed by this script, left alone"; $kept += "$p (not installed by this script)"; continue }
        if ($p -eq 'far') {
            if (Test-FarRunning) { Warn 'far not removed: Far Manager is running. Close it and run the command again.'; continue }
            $removed += @(Remove-FarExtras $st)
            $removed += @(Remove-FarDesktopLink $st)
            if ($st.FarLastDir) { Remove-FarProfileBlock }
            # Записи о Far - прочь: следующий -WithFar поставит всё заново
            foreach ($n in @($st.PSObject.Properties.Name | Where-Object { $_ -like 'Far*' })) { $st.PSObject.Properties.Remove($n) }
            Remove-Item -LiteralPath (Join-Path $Home2 'far-before.farconfig') -Force -ErrorAction SilentlyContinue
            Save-State $st
            # Макрос far в cmd больше не нужен
            if ($st.CmdAutoRunSet) {
                if ($st.ProfileBlock) { Set-CmdMacros $st }
                else { Remove-CmdMacros $st; $st.CmdAutoRunSet = $false; Save-State $st; $removed += 'cmd macros' }
            }
        }
        if ($p -eq 'clink') { $removed += @(Remove-Clink $st) }
        if ($p -eq 'oh-my-posh') { $removed += @(Remove-OhMyPosh $st) }
        if ($p -eq 'nmap' -and @($st.Shims) -contains 'nc') {
            if (Test-Path -LiteralPath (Join-Path $ShimDir 'nc.shim')) { scoop shim rm nc 6>$null | Out-Null }
            if (Test-Path -LiteralPath (Join-Path $ShimDir 'nc.shim')) { Warn 'nc - could not remove the shim' }
            else { Ok 'removed: nc'; $removed += 'nc'; $st.Shims = @($st.Shims | Where-Object { $_ -ne 'nc' }); Save-State $st }
        }
        if ((Get-ScoopInstalled) -contains $p) { scoop uninstall $p | Out-Host }
        if ((Get-ScoopInstalled) -contains $p) { Warn "$p - could not be removed, see the scoop messages above"; continue }
        Ok "removed: $p"; $removed += $p
        $st.Packages = @($st.Packages | Where-Object { $_ -ne $p }); Save-State $st
        if ($p -eq 'far' -and (Test-Path -LiteralPath (Join-Path $ScoopRoot 'persist\far'))) {
            $kept += "Far settings in $(Join-Path $ScoopRoot 'persist\far') (delete the folder to remove them)"
        }
        if ($p -eq 'nmap' -and @($st.SystemInstalled) -contains 'Npcap') { $kept += 'Npcap (system component; remove it in Windows Settings > Apps if needed)' }
    }
    Add-Step 90 'Open a new PowerShell or cmd window: old windows still have the old aliases'
    Finish 0 @(
        @{ Title = 'Removed'; Color = 'Green'; Items = $removed }
        @{ Title = 'Kept';    Color = 'Gray';  Items = $kept }
    )
}
if ($Uninstall) {
    $ErrorActionPreference = 'Continue'
    if (-not (Test-Path -LiteralPath $StateFile)) { Warn "Nothing recorded in $StateFile - nothing to roll back."; Finish 0 }
    $st = Get-State
    $removed = @(); $kept = @()
    Say 'Rollback'
    Assert-NothingBusy $st -Far -Clink
    if ($st.ProfileBlock) { Remove-ProfileBlock; $removed += 'PowerShell profile block' }
    if (Test-Path -LiteralPath $TimesFile) {
        Remove-Item -LiteralPath $TimesFile -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $TimesFile) { Warn "not removed: $TimesFile" } else { Ok "removed: $TimesFile"; $removed += 'PowerShell history times' }
    }
    if ($st.CmdAutoRunSet) { Remove-CmdMacros $st; $removed += 'cmd macros' }
    if ($st.FarLastDir) { Remove-FarProfileBlock }
    $removed += @(Remove-FarDesktopLink $st)
    $removed += @(Remove-LsColors $st)
    $removed += @(Remove-TripFirewall $st)
    $removed += @(Remove-OhMyPosh $st)
    # Настройки Terminal - до шрифта: они на него ссылаются
    $removed += @(Remove-TerminalSettings $st)
    if (Get-Command scoop -ErrorAction SilentlyContinue) {
        $removed += @(Remove-Clink $st)
        $removed += @(Remove-FarExtras $st)
        foreach ($n in @($st.Shims)) {
            if (Test-Path -LiteralPath (Join-Path $ShimDir "$n.shim")) { scoop shim rm $n 6>$null | Out-Null }
            if (Test-Path -LiteralPath (Join-Path $ShimDir "$n.shim")) { Warn "$n - could not remove the shim" } else { Ok "removed: $n"; $removed += $n }
        }
        # git остаётся: им могут пользоваться и для своих репозиториев
        $keepGit = @($st.Packages) -contains 'git' -and (Get-ScoopInstalled) -contains 'git'
        if ($keepGit) { Ok 'git kept'; $kept += 'git (remove it with: scoop uninstall git)' }
        foreach ($p in @($st.Packages | Where-Object { $_ -ne 'git' })) {
            if ((Get-ScoopInstalled) -contains $p) { scoop uninstall $p | Out-Host }
            if ((Get-ScoopInstalled) -contains $p) { Warn "$p - could not be removed, see the scoop messages above$(if ($NerdFonts.Contains($p)) { ' (close Windows Terminal: it holds the font)' })" }
            else { Ok "removed: $p"; $removed += $p }
        }
        $removed += @(Remove-NerdFonts $st)
        $removed += @(Remove-NerdFontBucket $st)
        $left = @(Get-ScoopInstalled | Where-Object { $_ -ne 'scoop' })
        if ($st.ScoopInstalledByUs -and -not $left.Count) {
            Write-Host '  ...  Scoop itself - answer y to "Are you sure? (yN)"' -ForegroundColor Magenta
            scoop uninstall scoop -p | Out-Host
            Ok 'Scoop removed (it was installed by this script and has no other packages)'; $removed += 'Scoop'
        } elseif ($st.ScoopInstalledByUs -and $keepGit -and $left.Count -eq 1) {
            # Остался только оставленный git: Scoop нужен ему
            $kept += 'Scoop (git lives in it; to remove both: scoop uninstall git, then scoop uninstall scoop)'
        } elseif ($st.ScoopInstalledByUs) {
            Warn "Scoop kept: it has other packages now: $($left -join ', ')"; $kept += 'Scoop (it has other packages)'
        } else { $kept += 'Scoop (it was there before this script)' }
    }
    # Модули PowerShell - после всех команд Scoop. Загруженный в это окно
    # PSReadLine 2.4.5 целиком не удалить (DLL занята), а его
    # PSReadLine.format.ps1xml удаляется - и каждая команда Scoop, которая
    # вызывает Update-FormatData (scoop list, scoop shim, ...), писала
    # "Could not find file ...PSReadLine.format.ps1xml" (Win11, 2026-11-07)
    $removed += @(Remove-ShellModules $st)
    # Системные компоненты (Visual C++, Npcap) остаются: откат убирает только
    # утилиты и связи с ними, а библиотеками и драйвером пользуются и другие программы
    foreach ($s in @($st.SystemInstalled)) { $kept += "$s (system component; remove it in Windows Settings > Apps if needed)" }
    # Scoop оставляет сохранённые данные пакетов (persist): у far там профиль с настройками
    if (@($st.Packages) -contains 'far' -and (Test-Path -LiteralPath (Join-Path $ScoopRoot 'persist\far'))) {
        $kept += "Far settings in $(Join-Path $ScoopRoot 'persist\far') (delete the folder to remove them)"
    }
    # Политика RemoteSigned для пользователя остаётся (решение пользователя
    # 2026-11-30): с прежней Undefined в Windows действует Restricted, и после
    # -Uninstall не запускался ни один .ps1, даже сам этот скрипт. Как вернуть -
    # в итоге.
    if ($st.ExecPolicyBefore) {
        $kept += "execution policy RemoteSigned for this user (it was $($st.ExecPolicyBefore); to set it back: Set-ExecutionPolicy $($st.ExecPolicyBefore) -Scope CurrentUser)"
    }
    Remove-Item -LiteralPath $Home2 -Recurse -Force -ErrorAction SilentlyContinue
    Add-Step 90 'Open a new PowerShell or cmd window: old windows still have the old PATH and aliases'
    Finish 0 @(
        @{ Title = 'Removed'; Color = 'Green'; Items = $removed }
        @{ Title = 'Kept';    Color = 'Gray';  Items = $kept }
    )
}

# =============================================================================
#  -Update
# =============================================================================
if ($Update) {
    $ErrorActionPreference = 'Continue'
    $st = Get-State
    if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
        Add-Step 10 'Install first:' @('.\Install-LinuxTools.ps1')
        Finish 1
    }
    Say 'Update'
    Assert-Git $st
    scoop update 6>$null | Out-Null; Ok 'Scoop and its package lists'
    foreach ($n in $OwnPkgs.Keys) {
        if (@($st.Packages) -notcontains $n) { continue }
        try {
            $w = Get-OwnLatest $n
            Write-OwnManifest $n $w.Version $w.Hash
            Ok "$n manifest: $($w.Version)"
        } catch { Warn "${n}: could not check the latest release - $($_.Exception.Message)" }
    }
    foreach ($p in @($st.Packages)) {
        # Запущенный Far Scoop не обновит: файлы заняты
        if ($p -eq 'far' -and (Test-FarRunning)) { Warn 'far not updated: Far Manager is running. Close it and run -Update again.'; continue }
        # В списке, а в Scoop пользователя нет (удалили руками, или шрифт теперь
        # для всех): scoop update дал бы "isn't installed locally" - пропустить.
        # Недостающее доставит Install-AllPackages ниже, шрифты для всех
        # обновит Install-NerdFont (scoop update -g)
        if (-not (Test-Path -LiteralPath (Join-Path $ScoopRoot "apps\$p\current"))) { continue }
        scoop update $p | Out-Host; Ok "checked: $p"
    }
    # Пакеты, которых ещё нет (добавлены в скрипт после установки), - доставить
    Install-AllPackages $st
    if ($st.CmdAutoRunSet -or $st.FarLastDir) { Set-CmdMacros $st }   # новые утилиты могли добавить имена
    if ($st.ProfileBlock) {
        # Блок профиля из прошлых версий скрипта - переписать. Метка ревизии
        # стоит в самом блоке (Add-ProfileBlock); новая правка блока - новый
        # номер здесь и там. rev 2: история как в bash; rev 3: время команд;
        # rev 4: Tab как в bash; rev 5: \ у папок в списке Tab
        if (-not (Select-String -LiteralPath $Profiles[0] -SimpleMatch '# wlt-profile-rev 5' -Quiet -ErrorAction SilentlyContinue)) { Add-ProfileBlock }
        Install-ShellModules $st
    }
    Say 'Check'
    $rows = Invoke-Check $st $(if ((Get-ScoopInstalled) -notcontains 'nmap') { @('nmap', 'ncat', 'nc') } else { @() })
    Add-UsageNotes $rows $st
    $clean = -not $script:Warnings.Count -and -not @($rows | Where-Object Status -ne 'ok').Count
    Finish 0 (Get-CheckSections $rows) $(if ($clean) { Get-InstalledList } else { @() })
}

# =============================================================================
#  Установка
# =============================================================================
$st = Get-State

Say '1/5 Visual C++ 2015-2022 x64 (uutils needs it), Scoop and git'
# Без неё не запустится большая часть утилит - ставится первой; не вышло -
# остановка до любых других изменений
if (Test-VcRuntime 'x64') { Ok "Visual C++ 2015-2022 x64: $(Join-Path (Get-SysDir 'x64') 'vcruntime140.dll')" }
elseif (-not (Install-VcRedist 'x64' $st)) {
    Write-Host "`nSTOP: Visual C++ 2015-2022 x64 could not be installed automatically. Nothing else was changed." -ForegroundColor Red
    Add-VcStep 'x64' @('ls', 'cat', 'find', '... (uutils)')
    Add-Step 80 'Then run this script again:' @('.\Install-LinuxTools.ps1')
    Finish 2
}
if (Get-Command scoop -ErrorAction SilentlyContinue) {
    Ok 'Scoop already installed (left alone on -Uninstall)'
} else {
    # Установщику Scoop нужна политика RemoteSigned для текущего пользователя -
    # так велит его документация. Политика всего компьютера не меняется.
    $pol = [string](Get-ExecutionPolicy -Scope CurrentUser)
    if ($pol -notin @('RemoteSigned', 'Unrestricted', 'Bypass')) {
        Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
        $st.ExecPolicyBefore = $pol; Save-State $st
        Ok "execution policy for this user: $pol -> RemoteSigned"
    }
    # Из окна администратора установщик по умолчанию отказывается. При
    # выключенном UAC администратор всегда с правами - тогда -RunAsAdmin,
    # как велит документация Scoop
    try {
        if (Test-Admin) {
            Write-Host '  ...  administrator window: installing Scoop with -RunAsAdmin'
            Invoke-Expression "& {$(Invoke-RestMethod -Uri 'https://get.scoop.sh')} -RunAsAdmin"
        } else {
            Invoke-RestMethod -Uri 'https://get.scoop.sh' | Invoke-Expression
        }
    } catch { Warn "Scoop installer failed: $($_.Exception.Message)" }
    Update-SessionPath
    if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
        Add-Step 10 'Scoop did not install. Check that this address opens in a browser:' @('https://get.scoop.sh')
        Add-Step 80 'Then run this script again:' @('.\Install-LinuxTools.ps1')
        Finish 1
    }
    $st.ScoopInstalledByUs = $true; Save-State $st; $script:Changed = $true
    Ok 'Scoop installed'
}
Assert-Git $st

# Дальше - мягкий режим ошибок: в Windows PowerShell 5.1 при 'Stop' любая
# строка программы в stderr становится ошибкой и обрывает скрипт
$ErrorActionPreference = 'Continue'

Install-AllPackages $st '2/5 ' '3/5 ' -AddFar:$WithFar -AddNmap:$WithNmap -AddClink:$WithClink -AddOhMyPosh:$WithOhMyPosh

Say '4/5 Linux names first (PowerShell and cmd)'
if ($LinuxFirst) {
    Add-ProfileBlock; $st.ProfileBlock = $true; Save-State $st
    Install-ShellModules $st
} else {
    Write-Host '  --   skipped (run with -LinuxFirst to make ls, cat, find, sort, mtr, nc... open the Linux tools)'
}
# Макросы cmd: Linux-имена (-LinuxFirst) и обёртка far
if ($st.ProfileBlock -or $st.FarLastDir) { Set-CmdMacros $st }

Say '5/5 Check (missing libraries are installed here)'
$rows = Invoke-Check $st $(if ((Get-ScoopInstalled) -notcontains 'nmap') { @('nmap', 'ncat', 'nc') } else { @() })
Add-UsageNotes $rows $st
$clean = -not $script:Warnings.Count -and -not @($rows | Where-Object Status -ne 'ok').Count
Finish 0 (Get-CheckSections $rows) $(if ($clean) { Get-InstalledList } else { @() })
