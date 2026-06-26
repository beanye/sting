#Requires -Version 5.1
Set-StrictMode -Off
$ErrorActionPreference = 'SilentlyContinue'

# ============================================================
#  S T I N G  1.2.0psh - ConstructivelyIguana3410
# ============================================================

$C = @{
    Fg   = 'White';   Accent = 'Cyan';   Dim  = 'DarkGray'
    Warn = 'Yellow';  Err    = 'Red';    Good = 'Green'
    Bar1 = 'Cyan';    Bar2   = 'DarkCyan'
}

function Clear-Screen { [Console]::Clear() }

function Write-Color {
    param([string]$Text, [string]$Fg = 'White', [string]$Bg = 'Black', [switch]$NoNewline)
    $p = @{ Object = $Text; ForegroundColor = $Fg; BackgroundColor = $Bg }
    if ($NoNewline) { $p['NoNewline'] = $true }
    Write-Host @p
}

function Write-Center {
    param([string]$Text, [string]$Fg = 'White', [string]$Bg = 'Black')
    $w = [Console]::WindowWidth
    $pad = [Math]::Max(0, [int](($w - $Text.Length) / 2))
    Write-Color (' ' * $pad + $Text) -Fg $Fg -Bg $Bg
}

function Write-Ruler {
    param([string]$Fg = 'DarkGray')
    Write-Color ('-' * [Console]::WindowWidth) -Fg $Fg
}

function Draw-Header {
    param([string]$Subtitle = '')
    Write-Color ''
    Write-Center ' S T I N G - 1.2.0' -Fg 'Cyan'
    Write-Center (Get-Date -Format 'ddd dd MMM yyyy  HH:mm') -Fg 'DarkGray'
    if ($Subtitle) { Write-Center $Subtitle -Fg 'DarkGray' }
    Write-Ruler
    Write-Color ''
}

# ============================================================
#  MAIN MENU
# ============================================================
function Show-MainMenu {
    $items = @(
        [PSCustomObject]@{ Label = '  Terminal         Run Sting commands & .st scripts'; Action = 'terminal' }
        [PSCustomObject]@{ Label = '  Stats            CPU  GPU  Memory  Disk'          ; Action = 'stats'    }
        [PSCustomObject]@{ Label = '  Shutdown PC      Power off this machine'          ; Action = 'shutdown' }
        [PSCustomObject]@{ Label = '  Exit             Close Sting'                     ; Action = 'exit'     }
    )
    $idx = 0
    [Console]::CursorVisible = $false

    while ($true) {
        Clear-Screen
        Draw-Header 'Arrow keys to navigate  |  Enter to select'

        for ($i = 0; $i -lt $items.Count; $i++) {
            if ($i -eq $idx) {
                Write-Color ('  > ' + $items[$i].Label + '  ') -Fg 'Black' -Bg 'Cyan'
            } else {
                Write-Color ('    ' + $items[$i].Label) -Fg 'White'
            }
            Write-Color ''
        }

        Write-Color ''
        Write-Ruler
        $user = $env:USERNAME; $pc = $env:COMPUTERNAME
        Write-Color "  Windows  |  $user  |  $pc" -Fg 'DarkGray'

        $key = [Console]::ReadKey($true)
        switch ($key.Key) {
            'UpArrow'   { $idx = ($idx - 1 + $items.Count) % $items.Count }
            'DownArrow' { $idx = ($idx + 1) % $items.Count }
            'Enter' {
                [Console]::CursorVisible = $true
                $action = $items[$idx].Action
                if     ($action -eq 'terminal') { Start-Terminal }
                elseif ($action -eq 'stats')    { Show-Stats }
                elseif ($action -eq 'shutdown') { Confirm-Shutdown }
                elseif ($action -eq 'exit')     { [Console]::CursorVisible = $true; return }
                [Console]::CursorVisible = $false
            }
            'Q' { [Console]::CursorVisible = $true; return }
        }
    }
    [Console]::CursorVisible = $true
}

# ============================================================
#  TERMINAL
# ============================================================
function Start-Terminal {
    $cwd = (Get-Location).Path
    Clear-Screen
    Draw-Header "Terminal  |  hlp = commands  |  back = menu"

    while ($true) {
        Write-Color 'Sting' -Fg 'Cyan' -NoNewline
        Write-Color ':' -Fg 'DarkGray' -NoNewline
        Write-Color " $cwd" -Fg 'Green' -NoNewline
        Write-Color ' > ' -Fg 'White' -NoNewline

        $raw = Read-Host
        if ([string]::IsNullOrWhiteSpace($raw)) { continue }

        $parts = $raw.Trim() -split '\s+', 2
        $cmd   = $parts[0].ToLower()
        $arg   = if ($parts.Count -gt 1) { $parts[1] } else { '' }

        switch ($cmd) {
            'back' { return }
            'exit' { return }
            'clr'  { Clear-Screen; Draw-Header "Terminal  |  hlp = commands  |  back = menu" }

            'hlp' {
                if ($arg) { Show-CmdHelp $arg } else { Show-Help }
            }

            'lst' {
                Get-ChildItem -LiteralPath $cwd | ForEach-Object {
                    if ($_.PSIsContainer) { Write-Color "  [DIR]  $($_.Name)" -Fg 'Cyan' }
                    else                  { Write-Color "  [FILE] $($_.Name)" -Fg 'White' }
                }
            }

            'cd' {
                if (-not $arg) { Write-Color '  cd: expected a path' -Fg 'Yellow'; break }
                $target = Join-Path $cwd $arg
                if (Test-Path $target -PathType Container) {
                    $cwd = (Resolve-Path $target).Path
                    Set-Location $cwd
                } else { Write-Color "  cd: not found -- $arg" -Fg 'Red' }
            }

            'new' {
                if (-not $arg) { Write-Color '  new: expected a filename' -Fg 'Yellow'; break }
                New-Item -Path (Join-Path $cwd $arg) -ItemType File -Force | Out-Null
                Write-Color "  Created: $arg" -Fg 'Green'
            }

            'md' {
                if (-not $arg) { Write-Color '  md: expected a folder name' -Fg 'Yellow'; break }
                New-Item -Path (Join-Path $cwd $arg) -ItemType Directory -Force | Out-Null
                Write-Color "  Directory created: $arg" -Fg 'Green'
            }

            'wrt' {
                if (-not $arg) { Write-Color '  wrt: expected a filename' -Fg 'Yellow'; break }
                $fp = Join-Path $cwd $arg
                Write-Color "  Writing to '$arg' (blank line saves):" -Fg 'DarkGray'
                $buf = @()
                while ($true) { $l = Read-Host '  '; if ($l -eq '') { break }; $buf += $l }
                $buf | Set-Content -Path $fp -Encoding UTF8
                Write-Color "  Saved $($buf.Count) line(s) to '$arg'" -Fg 'Green'
            }

            'del' {
                if (-not $arg) { Write-Color '  del: expected a filename' -Fg 'Yellow'; break }
                $fp = Join-Path $cwd $arg
                if (Test-Path $fp) {
                    Add-Type -AssemblyName Microsoft.VisualBasic
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($fp,
                        [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,
                        [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin)
                    Write-Color "  '$arg' sent to Recycle Bin" -Fg 'Green'
                } else { Write-Color "  del: not found -- $arg" -Fg 'Red' }
            }

            'exc' {
                if (-not $arg) { Write-Color '  exc: expected a filename' -Fg 'Yellow'; break }
                $fp  = if ([System.IO.Path]::IsPathRooted($arg)) { $arg } else { Join-Path $cwd $arg }
                $ext = [System.IO.Path]::GetExtension($fp).ToLower()
                if (-not (Test-Path $fp)) {
                    Write-Color "  exc: not found -- $arg" -Fg 'Red'; break
                }
                switch ($ext) {
                    '.st' {
                        Write-Color "  >> running Sting Script: $arg" -Fg 'DarkGray'
                        Write-Ruler
                        Invoke-StingScript -Path $fp
                        Write-Ruler
                        Write-Color "  >> done" -Fg 'DarkGray'
                    }
                    '.ps1' {
                        Write-Color "  >> running PowerShell: $arg" -Fg 'DarkGray'
                        & powershell -ExecutionPolicy Bypass -File $fp
                    }
                    { $_ -in @('.bat','.cmd') } {
                        Write-Color "  >> running batch: $arg" -Fg 'DarkGray'
                        & cmd /c $fp
                    }
                    '.exe' {
                        Write-Color "  >> launching: $arg" -Fg 'DarkGray'
                        Start-Process -FilePath $fp -Wait
                    }
                    default {
                        Write-Color "  >> executing: $arg" -Fg 'DarkGray'
                        & $fp
                    }
                }
            }

            'crexc' {
                if (-not $arg) { Write-Color '  crexc: expected a filename' -Fg 'Yellow'; break }
                Write-Color "  Marked '$arg' as executable" -Fg 'Green'
            }

            'sb' { Write-Color "  $arg" -Fg 'Cyan' }

            'wgt' {
                if (-not $arg) { Write-Color '  wgt: expected a package name' -Fg 'Yellow'; break }
                winget install $arg
            }

            'pcm' {
                if (-not $arg) { Write-Color '  pcm: expected a package name' -Fg 'Yellow'; break }
                wsl sudo pacman -S $arg
            }

            'ipt' {
                Write-Color '  Firewall: netsh advfirewall firewall add rule name="X" dir=in action=allow protocol=TCP localport=80' -Fg 'DarkGray'
            }

            'su'  { Start-Process cmd -Verb RunAs }

            'rst' {
                $cwd = $HOME; Set-Location $cwd
                Write-Color "  CWD reset to $HOME" -Fg 'Green'
            }

            'rbt' {
                Write-Color '  Rebooting in 5s...' -Fg 'Yellow'; shutdown /r /t 5; return
            }

            'cpwr' {
                Write-Color '  Shutting down in 5s...' -Fg 'Yellow'; shutdown /s /t 5; return
            }

            # ?? RUN A .st SCRIPT ?????????????????????????????
            'run' {
                if (-not $arg) { Write-Color '  run: expected a .st file' -Fg 'Yellow'; break }
                $fp = if ([System.IO.Path]::IsPathRooted($arg)) { $arg } else { Join-Path $cwd $arg }
                if (-not (Test-Path $fp)) { Write-Color "  run: file not found -- $arg" -Fg 'Red'; break }
                $ext = [System.IO.Path]::GetExtension($fp)
                if ($ext -ne '.st') {
                    Write-Color "  run: '$arg' is not a .st file" -Fg 'Yellow'; break
                }
                Write-Color "  >> running $arg" -Fg 'DarkGray'
                Write-Ruler
                Invoke-StingScript -Path $fp
                Write-Ruler
                Write-Color "  >> done" -Fg 'DarkGray'
            }

            default {
                Write-Color "  unknown command: '$cmd'  (hlp for list)" -Fg 'Red'
            }
        }
        Write-Color ''
    }
}

function Show-Help {
    Write-Color ''
    Write-Color '  +-- Sting Commands -----------------------------------------+' -Fg 'Cyan'
    @(
        '  lst                 List current directory'
        '  cd   [path]         Change directory'
        '  new  [file]         Create empty file'
        '  md   [dir]          Create directory'
        '  wrt  [file]         Write to file (blank line saves)'
        '  del  [file]         Move to Recycle Bin'
        '  exc  [file]         Execute file/script'
        '  crexc [file]        Mark as executable'
        '  sb   [text]         Print text'
        '  wgt  [pkg]          Install via winget'
        '  pcm  [pkg]          Install via pacman (WSL)'
        '  ipt                 Firewall helper'
        '  su                  Elevated cmd'
        '  rst                 Reset CWD to home'
        '  clr                 Clear screen'
        '  rbt                 Reboot'
        '  cpwr                Shut down'
        '  run  [file.st]      Run a Sting Script (.st) file'
        '  hlp  [cmd]          Help / detail for one command'
        '  back                Return to menu'
    ) | ForEach-Object { Write-Color $_ -Fg 'White' }
    Write-Color '  +-----------------------------------------------------------+' -Fg 'Cyan'
    Write-Color ''
}

function Show-CmdHelp {
    param([string]$name)
    $map = @{
        run   = 'run [file.st]  -- execute a Sting Script file from the current directory'
        lst   = 'lst  -- list directory'; cd   = 'cd [path]  -- change directory'
        new   = 'new [file]  -- create file'; md = 'md [dir]  -- create directory'
        wrt   = 'wrt [file]  -- write to file'; del = 'del [file]  -- recycle bin'
        exc   = 'exc [file]  -- execute'; crexc = 'crexc [file]  -- mark executable'
        sb    = 'sb [text]  -- print text'; wgt = 'wgt [pkg]  -- winget install'
        pcm   = 'pcm [pkg]  -- pacman install (WSL)'; ipt = 'ipt  -- firewall helper'
        su    = 'su  -- elevated cmd'; rst = 'rst  -- reset CWD'
        clr   = 'clr  -- clear screen'; rbt = 'rbt  -- reboot'; cpwr = 'cpwr  -- shutdown'
        hlp   = 'hlp [cmd]  -- help'; back = 'back  -- return to menu'
    }
    if ($map.ContainsKey($name)) { Write-Color "  $($map[$name])" -Fg 'Cyan' }
    else { Write-Color "  hlp: unknown command '$name'" -Fg 'Red' }
}

# ============================================================
#  STING SCRIPT INTERPRETER  (.st)
#  Lua x assembly flavour
#
#  local x = 10          declare variable
#  x = x + 1             assign / math (any PS operator)
#  print("text")         print  (also print(var))
#  print(x)              print variable
#  sb "text"             alias for print
#  input(var,"prompt")   read user input
#  if x > 10 then        conditional (==  ~=  !=  <  >  <=  >=)
#  elseif ... then
#  else
#  end
#  for i=1,10 do         numeric for (optional ,step)
#  end
#  while x<10 do
#  end
#  repeat
#  until x >= 10
#  fn name()             function def
#  endfn
#  call name()           call function
#  push stk, val         stack push
#  pop  stk, var         stack pop -> var
#  peek stk, var         peek top  -> var
#  table.new  t
#  table.set  t,key,val
#  table.get  t,key,var
#  table.del  t,key
#  table.keys t,var
#  str.upper x,out  str.lower x,out  str.len x,out
#  str.cat a,b,out  str.find x,"sub",out
#  str.slice x,s,e,out   (0-based inclusive)
#  str.split x,"sep",out
#  math.floor x,out  math.ceil x,out  math.abs x,out
#  math.sqrt x,out   math.rand lo,hi,out  math.pow x,y,out
#  goto LABEL  ::LABEL::
#  lst  cd  new  md  del  exc  sb  wgt  pcm  rbt  cpwr
#  pause  wait(N)  stop
#  -- comment  // comment  ; comment
# ============================================================

$script:ST_Vars   = @{}
$script:ST_Funcs  = @{}   # name -> line index of fn header
$script:ST_Stack  = @{}   # named stacks
$script:ST_Tables = @{}   # named hashtables
$script:ST_Stop   = $false

# ---- load and run a .st file --------------------------------
function Invoke-StingScript {
    param([string]$Path)
    $script:ST_Vars   = @{}
    $script:ST_Funcs  = @{}
    $script:ST_Stack  = @{}
    $script:ST_Tables = @{}
    $script:ST_Stop   = $false

    # read all lines into a plain array
    $raw = @(Get-Content -Path $Path -Encoding UTF8)

    # build labels map and function index in one pass
    $labels = @{}
    for ($i = 0; $i -lt $raw.Count; $i++) {
        $t = $raw[$i].Trim()
        if ($t -match '^::(\w+)::') { $labels[$Matches[1]] = $i }
        if ($t -match '^fn\s+(\w+)\s*\(')  { $script:ST_Funcs[$Matches[1]] = $i }
    }

    ST-Run $raw 0 ($raw.Count - 1) $labels
}

# ---- strip inline comment, return trimmed clean line --------
function ST-Clean {
    param([string]$line)
    $out = ''; $inQ = $false; $i = 0
    $s = $line.TrimStart()
    while ($i -lt $s.Length) {
        $c = $s[$i]
        if ($c -eq '"') { $inQ = -not $inQ; $out += $c; $i++; continue }
        if (-not $inQ) {
            if ($i+1 -lt $s.Length -and ($s.Substring($i,2) -eq '--' -or $s.Substring($i,2) -eq '//')) { break }
            if ($c -eq ';') { break }
        }
        $out += $c; $i++
    }
    return $out.Trim()
}

# ---- split "arg0, arg1, arg2" respecting quoted strings -----
function ST-SplitArgs {
    param([string]$s)
    $parts = @(); $cur = ''; $q = $false
    foreach ($c in $s.ToCharArray()) {
        if ($c -eq '"') { $q = -not $q; $cur += $c }
        elseif ($c -eq ',' -and -not $q) { $parts += $cur.Trim(); $cur = '' }
        else { $cur += $c }
    }
    if ($cur.Trim() -ne '') { $parts += $cur.Trim() }
    return $parts
}

# ---- evaluate a value/expression ----------------------------
function ST-Eval {
    param([string]$expr)
    $e = $expr.Trim()
    if ($e -eq '') { return '' }

    # quoted string literal -> expand $vars inside it
    if ($e -match '^"(.*)"$') {
        $inner = $Matches[1]
        $inner = [regex]::Replace($inner, '\$\{(\w+)\}', {
            param($m); $v=$m.Groups[1].Value
            if ($script:ST_Vars.ContainsKey($v)) {$script:ST_Vars[$v]} else {''}
        })
        $inner = [regex]::Replace($inner, '\$(\w+)', {
            param($m); $v=$m.Groups[1].Value
            if ($script:ST_Vars.ContainsKey($v)) {$script:ST_Vars[$v]} else {''}
        })
        return $inner
    }

    # bare number
    $d = 0.0
    if ([double]::TryParse($e, [System.Globalization.NumberStyles]::Any,
            [System.Globalization.CultureInfo]::InvariantCulture, [ref]$d)) {
        if ($d -eq [Math]::Floor($d) -and [Math]::Abs($d) -lt 1e15) { return [int]$d }
        return $d
    }

    # bare variable name
    if ($e -match '^\w+$' -and $script:ST_Vars.ContainsKey($e)) {
        return $script:ST_Vars[$e]
    }

    # expression: substitute variable names with their values then Invoke-Expression
    $sub = [regex]::Replace($e, '\b([A-Za-z_]\w*)\b', {
        param($m); $v = $m.Groups[1].Value
        if ($script:ST_Vars.ContainsKey($v)) {
            $n = $script:ST_Vars[$v]
            $d2 = 0.0
            if ([double]::TryParse([string]$n, [System.Globalization.NumberStyles]::Any,
                    [System.Globalization.CultureInfo]::InvariantCulture, [ref]$d2)) {
                return [string]$n
            }
            return '"' + ([string]$n -replace '"','`"') + '"'
        }
        return $m.Value
    })
    try {
        $r = Invoke-Expression $sub
        if ($null -eq $r) { return '' }
        if ($r -is [double] -and $r -eq [Math]::Floor($r) -and [Math]::Abs($r) -lt 1e15) { return [int]$r }
        return $r
    } catch { return $expr }
}

# ---- evaluate a condition expression ------------------------
function ST-Cond {
    param([string]$cond)
    $c = $cond.Trim() -replace '\s*then\s*$',''
    foreach ($op in @('>=','<=','~=','!=','==','>','<')) {
        $esc = [regex]::Escape($op)
        if ($c -match "^(.+?)\s*$esc\s*(.+)$") {
            $L = ST-Eval $Matches[1].Trim()
            $R = ST-Eval $Matches[2].Trim()
            $nL=0.0; $nR=0.0
            $both = ([double]::TryParse([string]$L,[System.Globalization.NumberStyles]::Any,
                         [System.Globalization.CultureInfo]::InvariantCulture,[ref]$nL) -and
                     [double]::TryParse([string]$R,[System.Globalization.NumberStyles]::Any,
                         [System.Globalization.CultureInfo]::InvariantCulture,[ref]$nR))
            $res = switch ($op) {
                '==' { if ($both) {$nL -eq $nR} else {[string]$L -eq [string]$R} }
                '~=' { if ($both) {$nL -ne $nR} else {[string]$L -ne [string]$R} }
                '!=' { if ($both) {$nL -ne $nR} else {[string]$L -ne [string]$R} }
                '>'  { if ($both) {$nL -gt $nR} else {[string]$L -gt [string]$R} }
                '<'  { if ($both) {$nL -lt $nR} else {[string]$L -lt [string]$R} }
                '>=' { if ($both) {$nL -ge $nR} else {[string]$L -ge [string]$R} }
                '<=' { if ($both) {$nL -le $nR} else {[string]$L -le [string]$R} }
            }
            return [bool]$res
        }
    }
    $v = ST-Eval $c
    return ($v -ne '' -and $v -ne '0' -and $v -ne 0)
}

# ---- find matching closer at same depth ---------------------
function ST-FindClose {
    param([string[]]$lines, [int]$from, [string]$closer)
    $openers = @('if','while','for','repeat','fn')
    $depth = 1; $j = $from + 1
    while ($j -lt $lines.Count -and $depth -gt 0) {
        $t = (ST-Clean $lines[$j]) -split '\s+' | Select-Object -First 1
        $t = $t.ToLower()
        if ($t -in $openers) { $depth++ }
        if ($t -eq $closer)  { $depth-- }
        if ($depth -gt 0) { $j++ }
    }
    return $j   # index of the closing keyword line
}

# ---- main execution loop ------------------------------------
function ST-Run {
    param([string[]]$lines, [int]$start, [int]$end, [hashtable]$labels)

    $ip = $start
    while ($ip -le $end -and -not $script:ST_Stop) {

        $clean = ST-Clean $lines[$ip]

        # blank / pure comment / label
        if ($clean -eq '' -or $clean -match '^::') { $ip++; continue }

        # keyword: split on first space/tab OR open-paren
        # handles both  "print(x)"  and  "print x"  and  "str.upper x, out"
        if ($clean -match '^([A-Za-z_][\w.]*)\s*\((.*)$') {
            # call-style:  kw(rest...)
            $kw   = $Matches[1].ToLower()
            $rest = $Matches[2] -replace '\)\s*$',''   # strip trailing )
        } elseif ($clean -match '^([A-Za-z_][\w.]*)\s+(.*)$') {
            # space-style:  kw rest
            $kw   = $Matches[1].ToLower()
            $rest = $Matches[2].Trim()
        } elseif ($clean -match '^([A-Za-z_][\w.]*)$') {
            $kw = $Matches[1].ToLower(); $rest = ''
        } else {
            # assignment or unknown
            $kw = ($clean -split '\s+')[0].ToLower()
            $rest = if ($clean.Length -gt $kw.Length) { $clean.Substring($kw.Length).Trim() } else { '' }
        }

        # skip fn bodies during normal flow
        if ($kw -eq 'fn') {
            $ip = (ST-FindClose $lines $ip 'endfn') + 1; continue
        }
        if ($kw -eq 'endfn') { return }   # hit when called via ST-Run on fn body

        # ---- assignment:  x = expr  or  local x = expr ------
        if ($kw -eq 'local' -or ($clean -match '^[A-Za-z_]\w*\s*=')) {
            if ($kw -eq 'local') {
                # local varname = expr
                $body = $rest   # "varname = expr"
            } else {
                $body = $clean  # "varname = expr"
            }
            if ($body -match '^([A-Za-z_]\w*)\s*=\s*(.*)$') {
                $vname = $Matches[1]
                $rhs   = $Matches[2].Trim()
                $script:ST_Vars[$vname] = ST-Eval $rhs
            }
            $ip++; continue
        }

        switch ($kw) {

            # ---- print(expr) / print(var) -------------------
            # $rest already has parens stripped by the keyword extractor
            'print' {
                $val = ST-Eval $rest.Trim()
                Write-Color "  $val"
                $ip++
            }

            # ---- sb "text" or sb varname --------------------
            'sb' {
                $val = ST-Eval $rest
                Write-Color "  $val"
                $ip++
            }

            # ---- input(var, "prompt") -----------------------
            'input' {
                $args2  = ST-SplitArgs $rest
                $vname  = $args2[0].Trim()
                $prompt = if ($args2.Count -gt 1) { ST-Eval $args2[1] } else { 'input' }
                Write-Color "  $prompt" -Fg 'Cyan' -NoNewline
                $script:ST_Vars[$vname] = Read-Host ' '
                $ip++
            }

            # ---- if / elseif / else / end -------------------
            'if' {
                $result = ST-Cond $rest
                if ($result) {
                    # run lines until we hit elseif/else/end at depth 0
                    $ip++
                    $depth2 = 0
                    while ($ip -le $end) {
                        $t2kw = (ST-Clean $lines[$ip]) -split '\s+' | Select-Object -First 1
                        $t2kw = $t2kw.ToLower()
                        if ($t2kw -in @('if','while','for','repeat')) { $depth2++ }
                        if ($depth2 -eq 0 -and $t2kw -in @('elseif','else','end')) { break }
                        if ($t2kw -eq 'end') { $depth2-- }
                        ST-Run $lines $ip $ip $labels
                        $ip++
                    }
                    # skip to matching end
                    $depth3 = 0
                    while ($ip -le $end) {
                        $t3kw = (ST-Clean $lines[$ip]) -split '\s+' | Select-Object -First 1
                        $t3kw = $t3kw.ToLower()
                        if ($t3kw -in @('if','while','for','repeat')) { $depth3++ }
                        if ($t3kw -eq 'end') { if ($depth3 -eq 0) { break }; $depth3-- }
                        $ip++
                    }
                    $ip++  # past end
                } else {
                    # skip to elseif/else/end at depth 0
                    $depth4 = 0; $ip++
                    while ($ip -le $end) {
                        $t4c  = ST-Clean $lines[$ip]
                        $t4kw = ($t4c -split '\s+' | Select-Object -First 1).ToLower()
                        if ($t4kw -in @('if','while','for','repeat')) { $depth4++ }
                        if ($depth4 -eq 0 -and $t4kw -in @('elseif','else','end')) { break }
                        if ($t4kw -eq 'end') { $depth4-- }
                        $ip++
                    }
                    $t4kw2 = (ST-Clean $lines[$ip]) -split '\s+' | Select-Object -First 1
                    $t4kw2 = $t4kw2.ToLower()
                    if ($t4kw2 -eq 'elseif') {
                        # rewrite as if and re-evaluate this same line
                        $lines[$ip] = 'if ' + ((ST-Clean $lines[$ip]) -replace '^elseif\s+','')
                        # do NOT advance ip
                    } elseif ($t4kw2 -eq 'else') {
                        $ip++
                        while ($ip -le $end) {
                            $t5kw = (ST-Clean $lines[$ip]) -split '\s+' | Select-Object -First 1
                            if ($t5kw.ToLower() -eq 'end') { break }
                            ST-Run $lines $ip $ip $labels
                            $ip++
                        }
                        $ip++  # past end
                    } else {
                        $ip++  # was 'end'
                    }
                }
            }

            # ---- while x < y do ----------------------------
            'while' {
                $cond       = $rest -replace '\s*do\s*$',''
                $bodyStart  = $ip + 1
                $closeIdx   = ST-FindClose $lines $ip 'end'
                $bodyEnd    = $closeIdx - 1
                $guard = 0
                while ((ST-Cond $cond) -and -not $script:ST_Stop -and $guard -lt 500000) {
                    ST-Run $lines $bodyStart $bodyEnd $labels
                    $guard++
                }
                if ($guard -ge 500000) { Write-Color '  st: while safety limit hit' -Fg 'Yellow' }
                $ip = $closeIdx + 1
            }

            # ---- for i = start, limit [, step] do ----------
            'for' {
                $forBody = $rest -replace '\s*do\s*$',''
                $closeIdx = ST-FindClose $lines $ip 'end'
                $bodyStart = $ip + 1; $bodyEnd = $closeIdx - 1

                if ($forBody -match '^(\w+)\s*=\s*(.+?),\s*(.+?),\s*(.+)$') {
                    $vn=$Matches[1]; $sv=[double](ST-Eval $Matches[2].Trim())
                    $lv=[double](ST-Eval $Matches[3].Trim()); $stv=[double](ST-Eval $Matches[4].Trim())
                } elseif ($forBody -match '^(\w+)\s*=\s*(.+?),\s*(.+)$') {
                    $vn=$Matches[1]; $sv=[double](ST-Eval $Matches[2].Trim())
                    $lv=[double](ST-Eval $Matches[3].Trim()); $stv=1.0
                } else { $ip = $closeIdx + 1; continue }

                $iv = $sv; $guard2 = 0
                while ($guard2 -lt 500000) {
                    if ($stv -ge 0 -and $iv -gt $lv) { break }
                    if ($stv -lt 0  -and $iv -lt $lv) { break }
                    $script:ST_Vars[$vn] = if ($iv -eq [Math]::Floor($iv)) {[int]$iv} else {$iv}
                    ST-Run $lines $bodyStart $bodyEnd $labels
                    if ($script:ST_Stop) { break }
                    $iv += $stv; $guard2++
                }
                $ip = $closeIdx + 1
            }

            # ---- repeat / until ----------------------------
            'repeat' {
                # find the matching 'until' at depth 0
                $depth5 = 1; $j = $ip + 1
                while ($j -lt $lines.Count -and $depth5 -gt 0) {
                    $tj = (ST-Clean $lines[$j]) -split '\s+' | Select-Object -First 1
                    $tj = $tj.ToLower()
                    if ($tj -in @('if','while','for','repeat')) { $depth5++ }
                    if ($tj -eq 'until') { $depth5-- }
                    if ($depth5 -gt 0) { $j++ }
                }
                $untilIdx  = $j
                $untilCond = (ST-Clean $lines[$untilIdx]) -replace '^until\s*',''
                $bodyStart2 = $ip + 1; $bodyEnd2 = $untilIdx - 1
                $guard3 = 0
                do {
                    ST-Run $lines $bodyStart2 $bodyEnd2 $labels
                    $guard3++
                } while (-not (ST-Cond $untilCond) -and -not $script:ST_Stop -and $guard3 -lt 500000)
                if ($guard3 -ge 500000) { Write-Color '  st: repeat safety limit hit' -Fg 'Yellow' }
                $ip = $untilIdx + 1
            }
            'until' { $ip++; continue }   # consumed by repeat; skip if hit naked

            # ---- fn/endfn/call ------------------------------
            'endfn' { return }
            'call'  {
                $fname = $rest -replace '\s*\(\s*\)\s*$','' -replace '\(\)',''
                $fname = $fname.Trim()
                if ($script:ST_Funcs.ContainsKey($fname)) {
                    $fLine     = $script:ST_Funcs[$fname]
                    $fClose    = ST-FindClose $lines $fLine 'endfn'
                    ST-Run $lines ($fLine+1) ($fClose-1) $labels
                } else { Write-Color "  st: unknown function '$fname'" -Fg 'Red' }
                $ip++
            }

            # ---- goto / labels ------------------------------
            'goto' {
                $lname = $rest.Trim()
                if ($labels.ContainsKey($lname)) { $ip = $labels[$lname]; continue }
                else { Write-Color "  st: unknown label '$lname'" -Fg 'Red'; $ip++ }
            }

            # ---- stack ops ----------------------------------
            'push' {
                $a = ST-SplitArgs $rest
                $sname = $a[0].Trim(); $val = ST-Eval ($a[1..($a.Count-1)] -join ',')
                if (-not $script:ST_Stack.ContainsKey($sname)) { $script:ST_Stack[$sname] = [System.Collections.Stack]::new() }
                $script:ST_Stack[$sname].Push($val); $ip++
            }
            'pop' {
                $a = ST-SplitArgs $rest; $sname=$a[0].Trim(); $vname=$a[1].Trim()
                $script:ST_Vars[$vname] = if ($script:ST_Stack.ContainsKey($sname) -and $script:ST_Stack[$sname].Count -gt 0) { $script:ST_Stack[$sname].Pop() } else { '' }
                $ip++
            }
            'peek' {
                $a = ST-SplitArgs $rest; $sname=$a[0].Trim(); $vname=$a[1].Trim()
                $script:ST_Vars[$vname] = if ($script:ST_Stack.ContainsKey($sname) -and $script:ST_Stack[$sname].Count -gt 0) { $script:ST_Stack[$sname].Peek() } else { '' }
                $ip++
            }

            # ---- table ops ----------------------------------
            'table.new'  { $script:ST_Tables[$rest.Trim()] = @{}; $ip++ }
            'table.set'  {
                $a=ST-SplitArgs $rest; $tn=$a[0].Trim(); $tk=[string](ST-Eval $a[1].Trim()); $tv=ST-Eval ($a[2..($a.Count-1)]-join',')
                if (-not $script:ST_Tables.ContainsKey($tn)) { $script:ST_Tables[$tn]=@{} }
                $script:ST_Tables[$tn][$tk]=$tv; $ip++
            }
            'table.get'  {
                $a=ST-SplitArgs $rest; $tn=$a[0].Trim(); $tk=[string](ST-Eval $a[1].Trim()); $vn=$a[2].Trim()
                $script:ST_Vars[$vn]=if($script:ST_Tables.ContainsKey($tn) -and $script:ST_Tables[$tn].ContainsKey($tk)){$script:ST_Tables[$tn][$tk]}else{''}
                $ip++
            }
            'table.del'  {
                $a=ST-SplitArgs $rest; $tn=$a[0].Trim(); $tk=[string](ST-Eval $a[1].Trim())
                if ($script:ST_Tables.ContainsKey($tn)) { $script:ST_Tables[$tn].Remove($tk) }; $ip++
            }
            'table.keys' {
                $a=ST-SplitArgs $rest; $tn=$a[0].Trim(); $vn=$a[1].Trim()
                $script:ST_Vars[$vn]=if($script:ST_Tables.ContainsKey($tn)){($script:ST_Tables[$tn].Keys|Sort-Object)-join' '}else{''}
                $ip++
            }

            # ---- string ops ---------------------------------
            'str.upper'  { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[1].Trim()]=[string](ST-Eval $a[0].Trim()).ToUpper(); $ip++ }
            'str.lower'  { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[1].Trim()]=[string](ST-Eval $a[0].Trim()).ToLower(); $ip++ }
            'str.len'    { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[1].Trim()]=[string](ST-Eval $a[0].Trim()).Length; $ip++ }
            'str.cat'    { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[2].Trim()]=[string](ST-Eval $a[0].Trim())+[string](ST-Eval $a[1].Trim()); $ip++ }
            'str.find'   { $a=ST-SplitArgs $rest; $src=[string](ST-Eval $a[0].Trim()); $sub=[string](ST-Eval $a[1].Trim()); $script:ST_Vars[$a[2].Trim()]=$src.IndexOf($sub); $ip++ }
            'str.slice'  {
                $a=ST-SplitArgs $rest; $src=[string](ST-Eval $a[0].Trim())
                $s=[int](ST-Eval $a[1].Trim()); $e=[int](ST-Eval $a[2].Trim())
                $len=[Math]::Min($e-$s+1,$src.Length-$s)
                $script:ST_Vars[$a[3].Trim()]=if($s-ge 0 -and $s -lt $src.Length){$src.Substring($s,[Math]::Max(0,$len))}else{''}
                $ip++
            }
            'str.split'  {
                $a=ST-SplitArgs $rest; $src=[string](ST-Eval $a[0].Trim()); $sep=[string](ST-Eval $a[1].Trim())
                $script:ST_Vars[$a[2].Trim()]=($src -split [regex]::Escape($sep))-join' '; $ip++
            }

            # ---- math ops -----------------------------------
            'math.floor' { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[1].Trim()]=[int][Math]::Floor([double](ST-Eval $a[0].Trim())); $ip++ }
            'math.ceil'  { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[1].Trim()]=[int][Math]::Ceiling([double](ST-Eval $a[0].Trim())); $ip++ }
            'math.abs'   { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[1].Trim()]=[Math]::Abs([double](ST-Eval $a[0].Trim())); $ip++ }
            'math.sqrt'  { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[1].Trim()]=[Math]::Sqrt([double](ST-Eval $a[0].Trim())); $ip++ }
            'math.rand'  { $a=ST-SplitArgs $rest; $lo=[int](ST-Eval $a[0].Trim()); $hi=[int](ST-Eval $a[1].Trim()); $script:ST_Vars[$a[2].Trim()]=Get-Random -Minimum $lo -Maximum ($hi+1); $ip++ }
            'math.pow'   { $a=ST-SplitArgs $rest; $script:ST_Vars[$a[2].Trim()]=[Math]::Pow([double](ST-Eval $a[0].Trim()),[double](ST-Eval $a[1].Trim())); $ip++ }

            # ---- sting shell commands -----------------------
            'lst' {
                Get-ChildItem | ForEach-Object {
                    if ($_.PSIsContainer) { Write-Color "  [DIR]  $($_.Name)" -Fg 'Cyan' }
                    else { Write-Color "  [FILE] $($_.Name)" -Fg 'White' }
                }; $ip++
            }
            'cd'   { $p=[string](ST-Eval $rest); if(Test-Path $p -PathType Container){Set-Location $p}else{Write-Color "  st: cd: not found -- $p" -Fg 'Red'}; $ip++ }
            'new'  { New-Item -Path ([string](ST-Eval $rest)) -ItemType File -Force|Out-Null; $ip++ }
            'md'   { New-Item -Path ([string](ST-Eval $rest)) -ItemType Directory -Force|Out-Null; $ip++ }
            'del'  {
                $fp2=[string](ST-Eval $rest)
                if(Test-Path $fp2){
                    Add-Type -AssemblyName Microsoft.VisualBasic
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($fp2,
                        [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,
                        [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin)
                }; $ip++
            }
            'exc'  {
                $fp2=[string](ST-Eval $rest)
                if(Test-Path $fp2){& $fp2}else{Write-Color "  st: exc: not found -- $fp2" -Fg 'Red'}; $ip++
            }
            'wgt'  { winget install ([string](ST-Eval $rest)); $ip++ }
            'pcm'  { wsl sudo pacman -S ([string](ST-Eval $rest)); $ip++ }
            'rbt'  { Write-Color '  Rebooting in 5s...' -Fg 'Yellow'; shutdown /r /t 5; $script:ST_Stop=$true; $ip++ }
            'cpwr' { Write-Color '  Shutting down in 5s...' -Fg 'Yellow'; shutdown /s /t 5; $script:ST_Stop=$true; $ip++ }

            # ---- control ------------------------------------
            'pause' { Write-Color '  [press Enter]' -Fg 'DarkGray'; Read-Host|Out-Null; $ip++ }
            'wait'  {
                Start-Sleep -Seconds ([int](ST-Eval $rest.Trim())); $ip++
            }
            'stop'  { $script:ST_Stop=$true; return }

            default {
                Write-Color "  st: unknown '$kw' at line $($ip+1)" -Fg 'Red'; $ip++
            }
        }
    }
}

# ============================================================
#  STATS
# ============================================================
function Show-Stats {
    $tabs = @('CPU','GPU','Memory','Disk'); $tabIdx = 0
    [Console]::CursorVisible = $false
    while ($true) {
        Clear-Screen
        Draw-Header 'Stats  |  Left/Right switch tab  |  Esc back'
        Write-Color '  ' -NoNewline
        for ($t = 0; $t -lt $tabs.Count; $t++) {
            if ($t -eq $tabIdx) { Write-Color "[ $($tabs[$t]) ]" -Fg 'Black' -Bg 'Cyan' -NoNewline }
            else { Write-Color "  $($tabs[$t])  " -Fg 'DarkGray' -NoNewline }
            Write-Color '  ' -NoNewline
        }
        Write-Color ''; Write-Ruler; Write-Color ''
        switch ($tabs[$tabIdx]) {
            'CPU'    { Show-CpuStats    }
            'GPU'    { Show-GpuStats    }
            'Memory' { Show-MemoryStats }
            'Disk'   { Show-DiskStats   }
        }
        Write-Color ''; Write-Ruler
        Write-Color "  Last updated: $(Get-Date -Format 'HH:mm:ss')" -Fg 'DarkGray'
        $key = [Console]::ReadKey($true)
        switch ($key.Key) {
            'LeftArrow'  { $tabIdx = ($tabIdx-1+$tabs.Count) % $tabs.Count }
            'RightArrow' { $tabIdx = ($tabIdx+1) % $tabs.Count }
            'Escape'     { [Console]::CursorVisible = $true; return }
        }
    }
}

function Draw-Bar {
    param([double]$Pct,[int]$Width=40,[string]$Label='',[string]$BarColor='Cyan')
    $filled = [Math]::Round($Pct/100*$Width); $empty = $Width-$filled
    $bar    = ('|'*$filled)+('.'*$empty)
    $color  = if ($Pct -ge 90) {'Red'} elseif ($Pct -ge 70) {'Yellow'} else {$BarColor}
    Write-Color ('  '+$Label.PadRight(22)) -Fg 'White' -NoNewline
    Write-Color "[$bar]" -Fg $color -NoNewline
    Write-Color (" $([Math]::Round($Pct,1))%".PadLeft(7)) -Fg $color
}

function Show-CpuStats {
    $cpu = Get-CimInstance Win32_Processor
    $load = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
    Write-Color "  CPU: $($cpu[0].Name)" -Fg 'Cyan'
    Write-Color "  Cores: $($cpu[0].NumberOfCores)  Threads: $($cpu[0].NumberOfLogicalProcessors)  $([Math]::Round($cpu[0].MaxClockSpeed/1000,2)) GHz" -Fg 'DarkGray'
    Write-Color ''; Draw-Bar $load 50 'Overall Load'; Write-Color ''
    try {
        $cores = Get-Counter '\Processor(*)\% Processor Time' -SampleInterval 1 -MaxSamples 1
        $n = 0
        $cores.CounterSamples | Where-Object { $_.InstanceName -ne '_total' } | Sort-Object InstanceName | ForEach-Object {
            Draw-Bar ([Math]::Min(100,[Math]::Round($_.CookedValue,1))) 40 "Core $n" 'DarkCyan'; $n++
        }
    } catch { Write-Color '  (per-core data unavailable)' -Fg 'DarkGray' }
}

function Show-GpuStats {
    $gpus = Get-CimInstance Win32_VideoController
    foreach ($g in $gpus) {
        Write-Color "  GPU: $($g.Name)" -Fg 'Cyan'
        $ram = if ($g.AdapterRAM -gt 0) {"$([Math]::Round($g.AdapterRAM/1GB,1)) GB VRAM"} else {'VRAM unknown'}
        Write-Color "  $ram  Driver: $($g.DriverVersion)" -Fg 'DarkGray'; Write-Color ''
        $nvGpu = $null; $nvMem = $null; $nvTemp = $null
        try {
            $smi = & nvidia-smi --query-gpu=utilization.gpu,utilization.memory,temperature.gpu --format=csv,noheader,nounits 2>$null
            if ($smi) { $v=$smi -split ','; $nvGpu=[double]$v[0].Trim(); $nvMem=[double]$v[1].Trim(); $nvTemp=[double]$v[2].Trim() }
        } catch {}
        if ($null -ne $nvGpu) {
            Draw-Bar $nvGpu 50 'GPU Utilisation'; Draw-Bar $nvMem 50 'VRAM Utilisation'
            Write-Color ''; $tc=if($nvTemp-ge 85){'Red'}elseif($nvTemp-ge 70){'Yellow'}else{'Green'}
            Write-Color "  Temperature: ${nvTemp}C" -Fg $tc
        } else { Write-Color '  Live data requires NVIDIA drivers + nvidia-smi' -Fg 'DarkGray' }
        Write-Color ''
    }
}

function Show-MemoryStats {
    $os = Get-CimInstance Win32_OperatingSystem
    $total=$os.TotalVisibleMemorySize/1MB; $free=$os.FreePhysicalMemory/1MB; $used=$total-$free; $pct=($used/$total)*100
    Write-Color '  Physical RAM' -Fg 'Cyan'; Write-Color ''
    Draw-Bar $pct 50 'RAM Used'; Write-Color ''
    Write-Color ("  Used  : {0:N2} GB" -f $used) -Fg 'White'
    Write-Color ("  Free  : {0:N2} GB" -f $free)  -Fg 'Green'
    Write-Color ("  Total : {0:N2} GB" -f $total) -Fg 'DarkGray'; Write-Color ''
    $vT=$os.TotalVirtualMemorySize/1MB; $vF=$os.FreeVirtualMemory/1MB; $vU=$vT-$vF; $vP=($vU/$vT)*100
    Write-Color '  Virtual / Pagefile' -Fg 'Cyan'; Write-Color ''
    Draw-Bar $vP 50 'Virtual Used' 'DarkCyan'; Write-Color ''
    Write-Color ("  Used  : {0:N2} GB" -f $vU) -Fg 'White'
    Write-Color ("  Total : {0:N2} GB" -f $vT) -Fg 'DarkGray'; Write-Color ''
    Write-Color '  Top Processes' -Fg 'Cyan'; Write-Color ''
    Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 8 | ForEach-Object {
        $mb=[Math]::Round($_.WorkingSet64/1MB,1)
        $p2=[Math]::Min(100,($_.WorkingSet64/($os.TotalVisibleMemorySize*1KB))*100)
        $n=$_.Name; if($n.Length-gt 18){$n=$n.Substring(0,18)}
        Draw-Bar $p2 30 "$n (${mb}MB)" 'DarkCyan'
    }
}

function Show-DiskStats {
    Write-Color '  Disk Usage' -Fg 'Cyan'; Write-Color ''
    Get-PSDrive -PSProvider FileSystem | Where-Object {$_.Used -ne $null} | ForEach-Object {
        $t=($_.Used+$_.Free)/1GB; $u=$_.Used/1GB; $p=if($t-gt 0){($u/$t)*100}else{0}
        Draw-Bar $p 40 "$($_.Name):\"
        Write-Color ("          {0:N1} GB / {1:N1} GB" -f $u,$t) -Fg 'DarkGray'; Write-Color ''
    }
    try {
        $io=Get-Counter '\PhysicalDisk(_Total)\Disk Read Bytes/sec','\PhysicalDisk(_Total)\Disk Write Bytes/sec' -MaxSamples 1 -SampleInterval 1
        Write-Color '  I/O (1s sample)' -Fg 'Cyan'; Write-Color ''
        Write-Color "  Read  : $([Math]::Round($io.CounterSamples[0].CookedValue/1MB,2)) MB/s" -Fg 'Green'
        Write-Color "  Write : $([Math]::Round($io.CounterSamples[1].CookedValue/1MB,2)) MB/s" -Fg 'Yellow'
    } catch {}
}

# ============================================================
#  SHUTDOWN CONFIRM
# ============================================================
function Confirm-Shutdown {
    [Console]::CursorVisible = $false
    $opts = @('  Cancel -- go back  ','  Shut down now  '); $idx = 0
    while ($true) {
        Clear-Screen; Draw-Header 'Shutdown'; Write-Color ''
        Write-Center 'Are you sure you want to shut down this PC?' -Fg 'Yellow'; Write-Color ''
        for ($i=0;$i -lt $opts.Count;$i++) {
            if ($i -eq $idx) { Write-Center $opts[$i] -Fg 'Black' -Bg 'Cyan' }
            else { Write-Center $opts[$i] -Fg 'White' }
            Write-Color ''
        }
        $key = [Console]::ReadKey($true)
        switch ($key.Key) {
            'UpArrow'   { $idx=($idx-1+$opts.Count)%$opts.Count }
            'DownArrow' { $idx=($idx+1)%$opts.Count }
            'Enter' {
                [Console]::CursorVisible = $true
                if ($idx -eq 1) { Write-Color '  Shutting down in 5s...' -Fg 'Yellow'; shutdown /s /t 5 }
                return
            }
            'Escape' { [Console]::CursorVisible = $true; return }
        }
    }
}

# ============================================================
#  ENTRY POINT
# ============================================================
$Host.UI.RawUI.WindowTitle = 'Sting 1.2.0'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Clear-Screen
Write-Color ''
Write-Center ' S T I N G  1.2.0 ' -Fg 'Cyan'
Write-Center 'PowerShell Edition' -Fg 'DarkGray'
Write-Color ''
Write-Color '  Loading . . .' -Fg 'DarkGray'
Start-Sleep -Milliseconds 800
Show-MainMenu
Clear-Screen
Write-Color '  Sting session ended.' -Fg 'DarkGray'
Write-Color ''
