# environment variables
$env:EDITOR = "nvim"
$env:NVIM_FULL_CONFIG = "true"
$env:TERM = 'xterm-256color'
$env:FZF_DEFAULT_OPTS="--info=inline --height=~50% --reverse --bind=ctrl-bspace:backward-kill-word,ctrl-h:backward-kill-word"
$env:FZF_DEFAULT_COMMAND="fd --type f --hidden --exclude .git --exclude .venv"
$env:XDG_DATA_HOME = "$env:LOCALAPPDATA"
$env:TIME_STYLE="+%b %d %I:%M %p"
(Get-PSProvider FileSystem).Home = 'D:\home' # sets ~ = D:\home\ ($HOME = C:\Users\{user} still)

# functions
# Run a command with NO_COLOR cleared (some hosts, e.g. T3 Code, export NO_COLOR=1)
function Invoke-WithColor([scriptblock]$Block)
{ $saved = $env:NO_COLOR
  Remove-Item Env:NO_COLOR -ErrorAction SilentlyContinue
  try
  { & $Block
  } finally
  { if ($null -ne $saved)
    { $env:NO_COLOR = $saved
    }
  }
}

function ch {
  cd C:/Users/nicol/
}

function lg
{ $a = $args
  Invoke-WithColor { lazygit @a }
}
function gg
{ Invoke-WithColor { wt --title "wt-floating" -d "$($PWD.ProviderPath)" lazygit }
}

function n
{ nvim @args
}
function ns
{ nvim -c 'lua require("persistence").load()'
}
function g
{ git @args
}
function n.
{ nvim .
}
function q
{ exit
}
function d
{ Set-Location D:\
}
function gp
{ git pull
}
function so
{ . $PROFILE.CurrentUserAllHosts
}
function gs
{ git status
}
function tt
{ ttyper
}
function eza_short
{ eza --icons=always --group-directories-first --color=always @args
}
function eza_alh
{ eza -Alh --group-directories-first --color=always @args
}
function eza_l
{ eza -l --icons=always --group-directories-first --color=always -a @args
}
function ltt
{ eza --tree @args
}
function cenv
{ python -m venv .venv
}
function senv
{ .venv\Scripts\activate
}

function o
{
  $selection = Invoke-Fzf
  if ($selection)
  { nvim $selection
  }
}

function e
{
  $tmp = New-TemporaryFile
  yazi --cwd-file $tmp.FullName
  $cwd = Get-Content $tmp.FullName
  if ($cwd -ne $PWD.Path)
  { Set-Location $cwd
  }
  Remove-Item $tmp.FullName
}

# initialize miniforge's conda in this session (like the Miniforge Prompt)
function condai
{
  $root = Join-Path $HOME "miniforge3"
  $exe  = Join-Path $root "Scripts\conda.exe"
  if (-not (Test-Path $exe))
  { Write-Error "conda not found at $exe"; return
  }

  $env:CONDA_EXE = $exe
  $env:_CE_M = ""
  $env:_CE_CONDA = ""
  $env:_CONDA_ROOT = $root
  $env:_CONDA_EXE = $exe

  (& $exe "shell.powershell" "hook") | Out-String | Where-Object { $_ } | Invoke-Expression

  # activate base, as the Miniforge Prompt does
  conda activate base
}

# prompt (already optimized via .NET calls)
# D:\home\a -> ~\a, everything else shown as-is
function global:prompt
{
  $p = $pwd.ProviderPath
  $d = $p
  if ($p -eq 'D:\home' -or $p.StartsWith('D:\home\', 'OrdinalIgnoreCase'))
  { $d = '~' + $p.Substring(7)
  }

  # tell windows terminal what dir we are in for duplication
  if ($pwd.Provider.Name -eq "FileSystem")
  { [Console]::Write("$([char]27)]9;9;`"$p`"$([char]27)\")
  }

  $cwd = [IO.Path]::GetFileName($p)
  if (-not $cwd)
  { $cwd = $p
  }
  $Host.UI.RawUI.WindowTitle = "$cwd - pwsh"

  [Console]::Write("$d »")
  return " "
}

# paste clipboard image to current directory
# named {first-arg}.png
function imgp
{
  param (
    [string]$Filename = "snippet.png"
  )

  # force .png extension if missing
  if ($Filename -notlike "*.png" -and $Filename -notlike "*.jpg" -and $Filename -notlike "*.jpeg")
  {
    $Filename = "$Filename.png"
  }

  # resolve the true absolute path based on your current terminal location
  $AbsolutePath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Filename)

  Add-Type -AssemblyName System.Windows.Forms
  $img = [System.Windows.Forms.Clipboard]::GetImage()

  if ($img -ne $null)
  {
    $img.Save($AbsolutePath, [System.Drawing.Imaging.ImageFormat]::Png)
    Write-Host "Saved clipboard image to $AbsolutePath"
  } else
  {
    Write-Warning "No image found in clipboard."
  }
}

function script:SetPsFzfAlias
{
  param($Name, $Function)
  New-Alias -Name $Name -Scope Global -Value $Function -ErrorAction Ignore
}

# aliases
Set-Alias whereis where.exe
Set-Alias which Get-Command
Set-Alias ls eza_short
Set-Alias la eza_alh
Set-Alias l eza_l
Set-Alias lt ltt
Set-Alias ff fastfetch
Set-Alias open start
Set-Alias c cls
Set-Alias s sfsu
# Set-Alias p pipes-rs

Set-PSReadlineOption -EditMode Emacs
Set-PSReadLineOption -BellStyle None # shut up
# works now that wt supports kitty terminal protocol!
Set-PSReadLineKeyHandler -Chord Ctrl+Backspace -Function BackwardKillWord
Set-PSReadLineKeyHandler -Chord Ctrl+Enter -Function AcceptSuggestion
# <C-p>/<C-n> only cycle through history matching what's already typed
Set-PSReadLineKeyHandler -Chord Ctrl+p -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Chord Ctrl+n -Function HistorySearchForward
Set-PSReadLineOption -HistorySearchCursorMovesToEnd

# keep trivial commands out of the history file (still recallable this session)
# and drop lines starting with a space entirely
Set-PSReadLineOption -AddToHistoryHandler {
  param([string]$line)
  if ($line -match '^\s')
  { return [Microsoft.PowerShell.AddToHistoryOption]::SkipAdding
  }
  if ($line.Length -le 3 -or $line -match '^(exit|cls|clear)$')
  { return [Microsoft.PowerShell.AddToHistoryOption]::MemoryOnly
  }
  # default handler keeps lines that look like secrets out of the file
  [Microsoft.PowerShell.PSConsoleReadLine]::GetDefaultAddToHistoryOption($line)
}

Set-PSReadLineKeyHandler -Key Ctrl+j -ScriptBlock {
  [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
  [Microsoft.PowerShell.PSConsoleReadLine]::Insert("ji")
  [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
}
# open lazygit with <C-S-j>
Set-PSReadLineKeyHandler -Chord "Ctrl+Shift+j" -ScriptBlock {
  [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
  [Microsoft.PowerShell.PSConsoleReadLine]::Insert("lg")
  [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
}
# Set-PSReadLineKeyHandler -Key Ctrl+r -ScriptBlock { Invoke-FuzzyHistory }
# Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+r' -PSReadlineChordReverseHistory 'Ctrl+r'
# open file with <M-o>
Set-PSReadLineKeyHandler -Key "Alt+o" -ScriptBlock {
  [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
  [Microsoft.PowerShell.PSConsoleReadLine]::Insert("o")
  [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
}
Set-PSReadLineKeyHandler -Key "Alt+p" -ScriptBlock {
  [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
  [Microsoft.PowerShell.PSConsoleReadLine]::Insert("o")
  [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
}
Set-PSReadLineKeyHandler -Key "Ctrl+alt+l" -ScriptBlock {
  [Microsoft.PowerShell.PSConsoleReadLine]::ClearScreen()
}
# Set-PSReadLineKeyHandler -Key "Alt+c" -ScriptBlock { Invoke-FuzzySetLocation }
SetPsFzfAlias "fj" Invoke-FuzzySetLocation
SetPsFzfAlias "fk" Invoke-FuzzyKillProcess
SetPsFzfAlias "fh" Invoke-FuzzyHistory

# Initialize zoxide from a cached init script (spawning zoxide costs ~60ms).
# Delete the cache file to regenerate it after upgrading zoxide.
$zoxideCache = "$env:LOCALAPPDATA/pwsh-cache/zoxide-init.ps1"
if (-not [IO.File]::Exists($zoxideCache))
{
  [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($zoxideCache)) | Out-Null
  [IO.File]::WriteAllText($zoxideCache, (zoxide init powershell --cmd j | Out-String))
}
. $zoxideCache
# Invoke-Expression (&sfsu hook)
