@echo off
rem 묶인 연락처 풀기 PC판 실행기: 새 판을 묻지 않고 받아 두고, 바탕화면·시작 메뉴 아이콘을 만들고, 프로그램 창을 엽니다.
setlocal
set "SELF=%~f0"
set "BG=%~1"
if /i "%~1"=="/debug" (powershell -NoProfile -ExecutionPolicy Bypass -NoExit -Command "$s=[IO.File]::ReadAllText($env:SELF,[Text.Encoding]::UTF8); $m='#=='+'PS=='; iex $s.Substring($s.LastIndexOf($m)+$m.Length)"
  exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command "$s=[IO.File]::ReadAllText($env:SELF,[Text.Encoding]::UTF8); $m='#=='+'PS=='; iex $s.Substring($s.LastIndexOf($m)+$m.Length)"
exit /b
#==PS==
$ErrorActionPreference = 'SilentlyContinue'; $DBG = ($env:BG -eq '/debug'); if ($DBG) { $ErrorActionPreference = 'Continue'; Write-Host '묶인 연락처 풀기 PC 실행기 점검 (Ver0.200)' }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$D = Join-Path $env:LOCALAPPDATA 'ContactUnlinkPC'
New-Item -ItemType Directory -Force -Path $D | Out-Null
$base = 'https://raw.githubusercontent.com/ds4eqm-lgtm/contact-unlink/main/'
$html = Join-Path $D 'contact-unlink-pc.html'
$ico  = Join-Path $D 'contact-unlink-pc-180.ico'   # Ver0.180: 그림 위에 PHONEBOOK UNLINK 글자. 새 이름이라 윈도우가 예전 아이콘 그림을 기억해 두었어도 바로 바뀜
$vf   = Join-Path $D 'ver.txt'
function VNum($v) { $p = "$v".Split('.'); return [int]$p[0] * 1000 + [int]$p[1] }
$cur = '0.0'; if (Test-Path $vf) { $cur = (Get-Content $vf -Raw).Trim() }
# 새 판 확인: 있으면 묻지 않고 받고, 지문값(SHA-256)이 맞을 때만 바꾼다
try {
  $j = Invoke-RestMethod -Uri ($base + 'app/version.json?t=' + [DateTime]::Now.Ticks) -TimeoutSec 20
  if ($j.pc -and ((VNum $j.pc) -gt (VNum $cur) -or -not (Test-Path $html) -or ($j.pcSha -and (Get-FileHash $html -Algorithm SHA256).Hash.ToLower() -ne "$($j.pcSha)".ToLower()))) {   # Ver0.209: 같은 번호라도 고친 판이면 받는다
    $tmp = "$html.new"
    Invoke-WebRequest -Uri ($base + 'download/pc/contact-unlink-pc.html?t=' + [DateTime]::Now.Ticks) -OutFile $tmp -UseBasicParsing -TimeoutSec 120
    if ((Get-FileHash $tmp -Algorithm SHA256).Hash.ToLower() -eq "$($j.pcSha)".ToLower()) { Move-Item -Force $tmp $html; Set-Content -Path $vf -Value $j.pc -Encoding ASCII } else { Remove-Item $tmp -Force }
  }
  if (-not (Test-Path $ico)) { Invoke-WebRequest -Uri ($base + 'download/pc/contact-unlink-pc-180.ico') -OutFile $ico -UseBasicParsing -TimeoutSec 60 }
} catch { }
# 실행기 자신을 늘 같은 곳에 두고, 바탕화면과 시작 메뉴에 아이콘을 만든다(이미 있으면 그대로 고쳐 씀)
$bat = Join-Path $D '묶인연락처풀기_PC.bat'
if ($env:SELF -ne $bat) { Copy-Item -Force $env:SELF $bat }
# Ver0.61: 실행기 자신도 새 판이면 묻지 않고 바꾼다(지문값이 맞을 때만)
try { if ($j.batSha -and ((Get-FileHash $bat -Algorithm SHA256).Hash.ToLower() -ne "$($j.batSha)".ToLower())) { $tb = "$bat.new"; Invoke-WebRequest -Uri ($base + 'download/pc/' + [Uri]::EscapeDataString('묶인연락처풀기_PC.bat') + '?t=' + [DateTime]::Now.Ticks) -OutFile $tb -UseBasicParsing -TimeoutSec 60; if ((Get-FileHash $tb -Algorithm SHA256).Hash.ToLower() -eq "$($j.batSha)".ToLower()) { Move-Item -Force $tb $bat } else { Remove-Item $tb -Force } } } catch { }
# Ver0.90: 인터넷에서 받은 파일 표시(Zone.Identifier)를 지운다. 이 표시가 남아 있으면 바탕화면 아이콘을 누를 때마다
# "게시자를 확인하지 못했습니다… 실행하시겠습니까?" 보안 경고가 떴다. 이 프로그램이 만든 자기 파일만 지운다.
foreach ($uf in @($bat, $html, $ico, "$env:SELF")) { if ($uf -and (Test-Path -LiteralPath $uf)) { try { Unblock-File -LiteralPath $uf } catch { }; try { Remove-Item -LiteralPath $uf -Stream Zone.Identifier -Force -ErrorAction SilentlyContinue } catch { } } }
$ws = New-Object -ComObject WScript.Shell
# Ver0.116: 윈도우를 켤 때 저절로(창 없이) PC 도우미만 켠다 → 화면을 누르지 않아도 모바일 폰이 와이파이에 오면 저절로 백업
try { $sl = $ws0 = New-Object -ComObject WScript.Shell; $st = $ws0.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Startup')) '묶인 연락처 풀기 PC (자동 백업).lnk')); $st.TargetPath = $bat; $st.Arguments = '/bg'; $st.WorkingDirectory = $D; $st.WindowStyle = 7; if (Test-Path $ico) { $st.IconLocation = $ico }; $st.Description = '윈도우를 켤 때 묶인 연락처 풀기 PC판 자동 백업(창 없이)'; $st.Save() } catch { }
foreach ($dir in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
  $l = $ws.CreateShortcut((Join-Path $dir '묶인 연락처 풀기 PC.lnk'))
  $l.TargetPath = $bat; $l.WorkingDirectory = $D; $l.WindowStyle = 7
  if (Test-Path $ico) { $l.IconLocation = $ico }
  $l.Description = '묶인 연락처 풀기 PC판: 모바일 폰 연락처 백업을 PC에 보관하고 되돌리기'
  $l.Save()
}
if (-not (Test-Path $html)) {
  Add-Type -AssemblyName System.Windows.Forms
  [System.Windows.Forms.MessageBox]::Show('인터넷에 연결되지 않아 프로그램을 받지 못했습니다. 인터넷을 확인하고 다시 켜 주세요.', '묶인 연락처 풀기 PC판') | Out-Null
  exit
}
# 엣지(없으면 크롬)로 앱 창처럼 연다. 폴더 쓰기 기능이 있는 브라우저여야 한다
$url = 'file:///' + ($html -replace '\\', '/')
$cands = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
           "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe")
$b = $cands | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if ($DBG) { Write-Host ('프로그램 파일: ' + $html + ' 있음=' + (Test-Path $html)); Write-Host ('브라우저: ' + $b); Write-Host ('판: ' + $cur + ' / 새 판: ' + $j.pc) }
if ($env:BG -ne '/bg') { if ($b) { Start-Process -FilePath $b -ArgumentList "--app=$url" } else { Start-Process $html } }   # Ver0.116: /bg(윈도우 시작)일 때는 창을 열지 않는다
# Ver0.61: USB를 살피는 PC 도우미를 숨은 창으로 따로 켠다(이 창은 바로 닫힘)
# Ver0.73: 예전 판 도우미가 아직 돌고 있으면(새 기능이 없음) 끄고 새 도우미로 바꾼다. USB 복사 중이면 그대로 둔다.
try {
  $sfx = Join-Path $D 'usb_status.json'; $busy = $false
  if ((Test-Path $sfx) -and ((Get-Date) - (Get-Item $sfx).LastWriteTime).TotalMinutes -lt 2) { $busy = [bool]((Get-Content $sfx -Raw -Encoding UTF8 | ConvertFrom-Json).busy) }
  $wfx = Join-Path $D 'wifi_status.json'; if ((Test-Path $wfx) -and ((Get-Date) - (Get-Item $wfx).LastWriteTime).TotalMinutes -lt 5) { if ([bool]((Get-Content $wfx -Raw -Encoding UTF8 | ConvertFrom-Json).busy)) { $busy = $true } }   # Ver0.118: 창 없이 와이파이로 받는 중이면 끊지 않는다
  # Ver0.200 (점검: 업데이트 뒤 새 도우미가 15~90초 만에 꺼짐): 새 판 도우미가 이미 대답하고 있으면 끄지도, 하나 더 켜지도 않는다
  $alive = $null; try { $alive = Invoke-RestMethod -Uri ('http://localhost:8766/ping?t=' + [DateTime]::Now.Ticks) -TimeoutSec 3 } catch { }
  $script:keepHelper = [bool]($alive -and $alive.ok -and (-not $j -or "$($alive.ver)" -eq "$($j.pc)"))
  if ($DBG) { Write-Host ('도우미: ' + $(if ($alive) { 'Ver ' + $alive.ver + ' 대답함' } else { '대답 없음' }) + $(if ($script:keepHelper) { ' → 그대로 둠' } else { ' → 새로 켬' })) }
  if (-not $busy -and -not $script:keepHelper) { Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*HELP==*' -and $_.ProcessId -ne $PID } | ForEach-Object { try { Add-Content -LiteralPath (Join-Path $D '도우미_기록.txt') -Encoding UTF8 -Value ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + " [끝] 실행기가 예전 도우미(pid $($_.ProcessId), Ver$(if ($alive) { $alive.ver } else { '?' }))를 끄고 새 판 Ver$(if ($j) { $j.pc } else { '?' })으로 바꿈") } catch { }; Stop-Process -Id $_.ProcessId -Force } }
} catch { }
$hc = "`$s=[IO.File]::ReadAllText('$bat',[Text.Encoding]::UTF8); `$m='#=='+'HELP=='; iex `$s.Substring(`$s.LastIndexOf(`$m)+`$m.Length)"
if (-not $script:keepHelper) { Start-Process -FilePath 'powershell.exe' -WindowStyle Hidden -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-Command',$hc) }
if ($DBG) { Write-Host '도우미를 켰습니다. 이 창을 사진으로 찍어 보내 주세요.'; return }
exit
#==HELP==
$ErrorActionPreference = 'SilentlyContinue'
$D = Join-Path $env:LOCALAPPDATA 'ContactUnlinkPC'
# ---------- Ver0.61: PC 도우미 (USB) ----------
# 프로그램 창(file://)이 http://localhost:8766 으로 묻는다: 모바일 폰이 USB로 꽂혔는지, 파일 전송이 켜졌는지, 지난번 보관 위치, 복사 진행.
# 복사는 모바일 폰 Download\묶인연락처풀기 → 보관 위치\묶인연락처풀기 로, PC에 없거나 크기가 다른 파일만. 모바일 폰 쪽은 읽기만 한다.
$L = New-Object Net.HttpListener
$L.Prefixes.Add('http://localhost:8766/')
# Ver0.210 (점검: 도우미가 저절로 꺼짐): 켜짐·꺼짐과 그 까닭을 도우미_기록.txt 에 남긴다. 1분마다 살아 있음 표시(helper_alive.txt)
$HL = Join-Path $D '도우미_기록.txt'; $HA = Join-Path $D 'helper_alive.txt'
function HLog($t) { try { Add-Content -LiteralPath $HL -Encoding UTF8 -Value ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' ' + $t); $ls0 = @(Get-Content -LiteralPath $HL -Encoding UTF8); if ($ls0.Count -gt 400) { [IO.File]::WriteAllLines($HL, [string[]]($ls0 | Select-Object -Last 300), (New-Object Text.UTF8Encoding($true))) } } catch { } }
function HAlive { try { [IO.File]::WriteAllText($HA, ("$PID`n" + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')), (New-Object Text.UTF8Encoding($false))) } catch { } }
try {
  $lastLine = ''; if (Test-Path $HL) { $lastLine = @(Get-Content -LiteralPath $HL -Encoding UTF8 | Where-Object { $_ -match '\[(켜짐|끝)\]' } | Select-Object -Last 1) -join '' }
  if ($lastLine -match '\[켜짐\]' -and (Test-Path $HA)) {
    $al = @(Get-Content -LiteralPath $HA -Encoding UTF8); $alT = $(if ($al.Count -gt 1) { $al[1] } else { '?' }); $boot = ''; try { $boot = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('yyyy-MM-dd HH:mm:ss') } catch { }
    $why = '작업 관리자 등에서 강제로 끝났거나 PowerShell이 멈춤'; try { if ($boot -and $alT -ne '?' -and [DateTime]::Parse($boot) -gt [DateTime]::Parse($alT)) { $why = "PC가 꺼졌다 다시 켜짐 (켜진 때 $boot)" } } catch { }
    try { $ev = Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error','Windows Error Reporting'; StartTime = [DateTime]::Parse($alT).AddMinutes(-2) } -MaxEvents 20 | Where-Object { $_.Message -match 'powershell' } | Select-Object -First 1; if ($ev) { $why += ' · 윈도우 오류 기록: ' + (($ev.Message -split "`n")[0]).Trim() } } catch { }
    HLog "[까닭] 앞 도우미(pid $($al[0]))가 끝 기록 없이 꺼졌습니다. 마지막으로 살아 있던 때 $alT. 짐작: $why" }
} catch { }
$lsOk = $false; for ($lk = 0; $lk -lt 15 -and -not $lsOk; $lk++) { try { $L.Start(); $lsOk = $true } catch { try { $pg = Invoke-RestMethod -Uri 'http://localhost:8766/ping' -TimeoutSec 2; if ($pg.ok) { exit } } catch { }; Start-Sleep -Seconds 1; $L = New-Object Net.HttpListener; $L.Prefixes.Add('http://localhost:8766/') } }; if (-not $lsOk) { HLog '[끝] 8766 문을 15초 동안 열지 못해 켜지 못함'; exit }
HLog "[켜짐] 도우미 Ver 0.401 pid $PID"; HAlive
trap { HLog ('[오류] ' + "$_".Substring(0, [math]::Min(300, "$_".Length)) + ' (줄 ' + $_.InvocationInfo.ScriptLineNumber + ')'); continue }   # Ver0.210: 예상 못 한 오류가 나도 도우미가 끝나지 않고 기록만 남기고 계속
# Ver0.210: 도우미 지킴이. 어떤 까닭으로 꺼져도 5분 안에 저절로 다시 켠다 (창 없이 wscript로 /ping만 묻고, 대답이 없을 때만 켬)
try {
  $gv = Join-Path $D 'helper_guard.vbs'; $batG = Join-Path $D '묶인연락처풀기_PC.bat'
  $gps = "Start-Sleep -Seconds 20; try { `$r = Invoke-RestMethod -Uri 'http://localhost:8766/ping' -TimeoutSec 8; if (`$r.ok) { exit } } catch { }; Add-Content -LiteralPath '$HL' -Encoding UTF8 -Value ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' [지킴이] 도우미가 대답하지 않아 다시 켬'); `$s=[IO.File]::ReadAllText('$batG',[Text.Encoding]::UTF8); `$m='#=='+'HELP=='; iex `$s.Substring(`$s.LastIndexOf(`$m)+`$m.Length)"
  $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($gps))
  $vb = 'CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand ' + $enc + '", 0, False'
  if (-not (Test-Path $gv) -or ([IO.File]::ReadAllText($gv) -ne $vb)) { [IO.File]::WriteAllText($gv, $vb, [Text.Encoding]::Unicode) }
  $q0 = (schtasks.exe /Query /TN 'ContactUnlinkHelperGuard' 2>$null | Out-String); if (-not $q0) { schtasks.exe /Create /F /SC MINUTE /MO 5 /TN 'ContactUnlinkHelperGuard' /TR ('wscript.exe "' + $gv + '"') 2>$null | Out-Null; HLog '[지킴이] 5분마다 살피는 지킴이를 만듦' }
} catch { }
# Ver0.118: 알림 영역(작업 표시줄 오른쪽 아래 ^ 안) 아이콘. 창을 X로 닫아도 여기서 계속 돌며 와이파이 자동 백업을 한다
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$ni = New-Object System.Windows.Forms.NotifyIcon
$icoP = Join-Path $D 'contact-unlink-pc-180.ico'; if (-not (Test-Path $icoP)) { $icoP = Join-Path $D 'contact-unlink-pc.ico' }; try { $ni.Icon = New-Object System.Drawing.Icon $icoP } catch { $ni.Icon = [System.Drawing.SystemIcons]::Application }
$ni.Text = '묶인 연락처 풀기 PC: 뒤에서 자동 백업 대기 중'
$openUi = {
  $h = Join-Path $D 'contact-unlink-pc.html'; $u = 'file:///' + ($h -replace '\\', '/')
  $c = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe")
  $br = $c | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
  if ($br) { Start-Process -FilePath $br -ArgumentList "--app=$u" } else { Start-Process $h }
}
$cm = New-Object System.Windows.Forms.ContextMenuStrip
[void]$cm.Items.Add('PC판 창 열기', $null, { & $openUi })
[void]$cm.Items.Add('지금 와이파이로 백업 받기', $null, { $script:wPause = $false; $script:wLast = [DateTime]::MinValue; $script:seen = [DateTime]::Now.AddMinutes(-10); $script:wTick = [DateTime]::MinValue; $ni.ShowBalloonTip(3000, '묶인 연락처 풀기 PC', '모바일 폰을 찾아 바뀐 것만 받습니다', 'Info') })
[void]$cm.Items.Add('끝내기 (다음에 윈도우를 켜면 다시 켜짐)', $null, { HLog '[끝] 알림 영역 메뉴 [끝내기]를 누름'; $ni.Visible = $false; try { $L.Stop() } catch { }; [Environment]::Exit(0) })
$ni.ContextMenuStrip = $cm; $ni.add_DoubleClick({ & $openUi }); $ni.Visible = $true
$tf = Join-Path $D 'usb_target.txt'
$sf = Join-Path $D 'usb_status.json'
$defT = Join-Path ([Environment]::GetFolderPath('MyDocuments')) '연락처보관'
function JP($a, $b) { if (-not "$b") { return "$a" }; if (-not "$a") { return "$b" }; return [IO.Path]::Combine("$a", "$b".TrimStart('\', '/')) }   # Ver0.175: Join-Path 는 앞이 빈칸이면 오류, Z: 같은 네트워크 드라이브를 못 찾으면 오류라 .NET 으로
function Target { if (Test-Path $tf) { $t = (Get-Content $tf -Raw -Encoding UTF8).Trim(); if ($t) { return $t } }; return $defT }
$finder = {
  function JP($a, $b) { if (-not "$b") { return "$a" }; if (-not "$a") { return "$b" }; return [IO.Path]::Combine("$a", "$b".TrimStart('\', '/')) }   # Ver0.175: Join-Path 는 앞이 빈칸이면 오류, Z: 같은 네트워크 드라이브를 못 찾으면 오류라 .NET 으로
  function FindCU($sh) {
    $r = @{ phone = ''; mtp = $false; cu = $null }
    foreach ($d in $sh.NameSpace(17).Items()) {
      if (-not $d.IsFolder) { continue }
      if ("$($d.Path)" -notmatch 'usb#|wpdbusenum|\\\\\?\\') { continue }   # 모바일 폰 같은 '휴대용 장치'만
      $r.phone = $d.Name
      foreach ($st in $d.GetFolder.Items()) {
        $r.mtp = $true
        foreach ($x in $st.GetFolder.Items()) { if ($x.Name -eq 'Download') { foreach ($y in $x.GetFolder.Items()) { if ($y.Name -eq '묶인연락처풀기') { $r.cu = $y; return $r } } } }
      }
    }
    return $r
  }
  # Ver0.177 (대표님: 지정한 드라이브에 폴더 하나만 깔끔하게): 예전 판 앱 때문에 보관 폴더 맨 위에 섞여 들어온 사진(이름 = 지문값 64자리)을
  # 사진원본 폴더 안으로 옮긴다. 내용의 지문값이 이름과 같은 것만 건드리고, 사진원본에 똑같은 것(지문값까지 같음)이 이미 있으면 맨 위의 겹친 것만 지운다.
  # 숨김 파일은 .NET 으로 통째 다시 쓰면 거부되므로, 잠깐 숨김을 풀고 쓴 뒤 다시 숨긴다
  function WTxt($p, $t, $enc) { $hid = $false; try { if ([IO.File]::Exists($p)) { $a0 = [IO.File]::GetAttributes($p); if ($a0 -band [IO.FileAttributes]::Hidden) { $hid = $true; [IO.File]::SetAttributes($p, $a0 -band (-bnot [IO.FileAttributes]::Hidden)) } } } catch { }
    if ($enc) { [IO.File]::WriteAllText($p, $t, $enc) } else { [IO.File]::WriteAllText($p, $t) }
    if ($hid -or [IO.Path]::GetFileName($p).StartsWith('.')) { try { [IO.File]::SetAttributes($p, [IO.File]::GetAttributes($p) -bor [IO.FileAttributes]::Hidden) } catch { } } }
  # Ver0.181~0.182 (대표님 지시: 새 모바일 폰으로 옮기기를 아주 단순하게): 보관 폴더를 열면 날짜 폴더만 보이게 정리한다. 지우는 것은 없다(옮기기·복사만).
  #  · 연락처 전체 백업(연락처백업_…)은 백업마다 "2026년 11월 30일 13시 05분 연락처 백업" 폴더 하나로. 그 백업이 쓰는 사진 원본도 폴더 안 사진원본에 바이트 그대로 복사 →
  #    이 폴더 하나만 새 모바일 폰에 끌어다 놓으면 된다.
  #  · 시험하던 때(2026-12-01 전) 백업은 처음 것과 마지막 것만 날짜 폴더로, 그 사이 것은 오래된백업 폴더로.
  #  · 일부만 떠 둔 백업(바뀐연락처백업, 메신저지우기전)은 "작은 백업 (되돌리기용)" 폴더로.
  #  · 옮긴 것은 .이름바꾸기.txt 에 "원래 이름 → 새 자리"로 적어, 다음 USB·와이파이 백업이 다시 받지 않게 한다.
  #  $deep: 사진 원본 복사까지 (뒤에서 도는 받기 작업에서만. 창이 부르는 /arch 는 옮기기만)
  function DName($ts) { return "$($ts.Substring(0,4))년 $($ts.Substring(4,2))월 $($ts.Substring(6,2))일 $($ts.Substring(9,2))시 $($ts.Substring(11,2))분 연락처 백업" }
  function Arch($B, $deep) {
    $mv = 0
    try {
      if (-not [IO.Directory]::Exists($B)) { return 0 }
      $mapF = [IO.Path]::Combine($B, '.이름바꾸기.txt'); $map = [ordered]@{}
      if ([IO.File]::Exists($mapF)) { foreach ($x in [IO.File]::ReadAllLines($mapF, [Text.Encoding]::UTF8)) { $a = $x.Split("`t"); if ($a.Count -ge 2 -and $a[0] -and $a[1]) { $map[$a[0]] = $a[1] } } }
      $rev = @{}; foreach ($k in $map.Keys) { $rev[$map[$k]] = $k }
      $kinds = @{}
      foreach ($f in @([IO.Directory]::GetFiles($B))) {
        $nm = [IO.Path]::GetFileName($f)
        if ($nm.StartsWith('.') -or $nm.StartsWith('_')) { continue }
        $m = [regex]::Match($nm, '^(.+?)_(\d{8}_\d{6})')
        if (-not $m.Success) { continue }
        $kd = $m.Groups[1].Value; $ts = $m.Groups[2].Value
        if (-not $kinds.ContainsKey($kd)) { $kinds[$kd] = @{} }
        if (-not $kinds[$kd].ContainsKey($ts)) { $kinds[$kd][$ts] = New-Object System.Collections.ArrayList }
        [void]$kinds[$kd][$ts].Add($nm)
      }
      $plan = New-Object System.Collections.ArrayList   # @(파일이름, 옮길 폴더)
      foreach ($kd in @($kinds.Keys)) {
        $full = $kd.StartsWith('연락처백업')
        $tss = @($kinds[$kd].Keys | Sort-Object)
        # 시험하던 때(12월 1일 전) 것 중 처음·마지막만 남긴다 (이미 날짜 폴더로 옮긴 것은 맨 위에 없으므로 여기서 다시 세지 않음)
        $test = @($tss | Where-Object { $_ -lt '20261201_000000' })
        $all = @($kinds[$kd].Keys)
        foreach ($ts in $tss) {
          $isMid = $test.Count -gt 2 -and $ts -lt '20261201_000000' -and $ts -ne $test[0] -and $ts -ne $test[$test.Count - 1]
          $to = $(if (-not $full) { '작은 백업 (되돌리기용)' } elseif ($isMid) { '오래된백업' } else { DName $ts })
          foreach ($nm in $kinds[$kd][$ts]) { [void]$plan.Add(@($nm, $to)) }
        }
      }
      foreach ($pl in $plan) {
        $nm = $pl[0]; $sub = $pl[1]
        try {
          $od = [IO.Path]::Combine($B, $sub); [void][IO.Directory]::CreateDirectory($od)
          $from = [IO.Path]::Combine($B, $nm); $to = [IO.Path]::Combine($od, $nm)
          if ([IO.File]::Exists($to)) { if ((New-Object IO.FileInfo($to)).Length -eq (New-Object IO.FileInfo($from)).Length) { [IO.File]::Delete($from) } else { continue } }
          else { [IO.File]::Move($from, $to) }
          $orig = $(if ($rev.ContainsKey($nm)) { $rev[$nm] } else { $nm })
          $map[$orig] = $sub + '\' + $nm; $mv++
        } catch { }
      }
      if ($mv -gt 0) {
        $sb = New-Object Text.StringBuilder; foreach ($k in $map.Keys) { [void]$sb.Append($k).Append("`t").Append($map[$k]).Append("`n") }
        WTxt $mapF $sb.ToString() (New-Object Text.UTF8Encoding($false))
        try { [IO.File]::AppendAllText([IO.Path]::Combine($B, '.오류기록.txt'), (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + "`t정리`t백업 파일 ${mv}개를 날짜 폴더·오래된백업·작은 백업 폴더로 옮김 (지운 것 없음)`r`n", (New-Object Text.UTF8Encoding($true))) } catch { }
      }
      # 맨 위 사진원본·안내 파일(_기기번호 등)은 숨긴다 → 폴더를 열면 날짜 폴더만 보인다. (USB·와이파이 받기는 그대로 씀)
      $ph = [IO.Path]::Combine($B, '사진원본'); if ([IO.Directory]::Exists($ph)) { try { $di = New-Object IO.DirectoryInfo($ph); if (-not ($di.Attributes -band [IO.FileAttributes]::Hidden)) { $di.Attributes = $di.Attributes -bor [IO.FileAttributes]::Hidden } } catch { } }
      foreach ($f in @([IO.Directory]::GetFiles($B))) { $nm = [IO.Path]::GetFileName($f); if ($nm.StartsWith('_') -or $nm.StartsWith('.') -or $nm -eq '설정_보관.json') { try { $a0 = [IO.File]::GetAttributes($f); if (-not ($a0 -band [IO.FileAttributes]::Hidden)) { [IO.File]::SetAttributes($f, $a0 -bor [IO.FileAttributes]::Hidden) } } catch { } } }
      $tq = [IO.Path]::Combine($B, '.받는중'); if ([IO.Directory]::Exists($tq) -and @([IO.Directory]::GetFileSystemEntries($tq)).Count -eq 0) { try { [IO.Directory]::Delete($tq) } catch { } }
      if ($deep) { foreach ($dd in @([IO.Directory]::GetDirectories($B))) { if ([IO.Path]::GetFileName($dd) -match '^\d{4}년 .*연락처 백업$') { try { $null = FillPh $B $dd } catch { } } } }
    } catch { }
    return $mv
  }
  # 날짜 폴더 안 백업(.json)이 쓰는 사진 원본을 그 폴더의 사진원본 안에 바이트 그대로 복사한다 (크기와 이름의 지문값으로 확인). 다 되면 숨은 표시 파일 .사진다채움
  function FillPh($B, $dd) {
    $mk = [IO.Path]::Combine($dd, '.사진다채움'); $src = [IO.Path]::Combine($B, '사진원본')
    $nowN = 0; try { $nowN = @([IO.Directory]::GetFiles($src)).Count } catch { }
    if ([IO.File]::Exists($mk)) { $a0 = ([IO.File]::ReadAllText($mk)).Split("`t"); if ($a0.Count -lt 3 -or $a0[1] -eq '0' -or $a0[2] -eq "$nowN") { return 0 } }   # 다 채웠거나, 그 뒤로 사진원본이 늘지 않았으면 다시 읽지 않는다
    $need = @{}
    foreach ($j in @([IO.Directory]::GetFiles($dd, '*.json'))) {
      $sr = New-Object IO.StreamReader($j, [Text.Encoding]::UTF8, $true, 1048576)
      try { $buf = New-Object char[] 4194304; $tail = ''
        while (($n = $sr.Read($buf, 0, $buf.Length)) -gt 0) { $t = $tail + [string]::new($buf, 0, $n)
          foreach ($m in [regex]::Matches($t, '(?:"b:|"sha256"\s*:\s*")([0-9a-f]{64})')) { $need[$m.Groups[1].Value] = 1 }   # 백업 JSON은 사진을 지문값(b:… , display_photos sha256)으로 적는다
          $tail = $(if ($t.Length -gt 300) { $t.Substring($t.Length - 300) } else { $t }) }
      } finally { $sr.Close() }
    }
    $dp = [IO.Path]::Combine($dd, '사진원본'); $c = 0; $miss = 0
    $byS = @{}; if ([IO.Directory]::Exists($src)) { foreach ($f in [IO.Directory]::EnumerateFiles($src)) { $fn = [IO.Path]::GetFileName($f); if ($fn.Length -ge 64) { $byS[$fn.Substring(0, 64)] = $fn } } }
    if ($need.Count) { [void][IO.Directory]::CreateDirectory($dp) }
    foreach ($sh in $need.Keys) {
      if (-not $byS.ContainsKey($sh)) { $miss++; continue }
      $nm = $byS[$sh]; $s = [IO.Path]::Combine($src, $nm); $t = [IO.Path]::Combine($dp, $nm)
      $ls = (New-Object IO.FileInfo($s)).Length
      if ([IO.File]::Exists($t) -and (New-Object IO.FileInfo($t)).Length -eq $ls) { continue }
      try { [IO.File]::Copy($s, $t, $true); if ((New-Object IO.FileInfo($t)).Length -eq $ls) { $c++ } else { $miss++ } } catch { $miss++ }
    }
    try { if ([IO.File]::Exists($mk)) { [IO.File]::SetAttributes($mk, 'Normal') }; [IO.File]::WriteAllText($mk, "$($need.Count)`t$miss`t$nowN"); [IO.File]::SetAttributes($mk, 'Hidden') } catch { }   # 사진 수, 못 찾은 수, 그때 사진원본 수
    return $c
  }
  function Tidy($B) {
    $n = 0
    try {
      if (-not [IO.Directory]::Exists($B)) { return 0 }
      $ph = [IO.Path]::Combine($B, '사진원본'); [void][IO.Directory]::CreateDirectory($ph)
      $hx = [Security.Cryptography.SHA256]::Create()
      foreach ($f in @([IO.Directory]::GetFiles($B))) {
        $nm = [IO.Path]::GetFileName($f)
        if ($nm -notmatch '^[0-9a-f]{64}(\.|$)') { continue }
        $want = $nm.Substring(0, 64)
        try {
          $st = [IO.File]::OpenRead($f); try { $h1 = (([BitConverter]::ToString($hx.ComputeHash($st))) -replace '-', '').ToLower() } finally { $st.Close() }
          if ($h1 -ne $want) { continue }   # 이름과 내용이 다르면 건드리지 않는다
          $t = [IO.Path]::Combine($ph, $nm); $h2 = ''
          if ([IO.File]::Exists($t)) { $st = [IO.File]::OpenRead($t); try { $h2 = (([BitConverter]::ToString($hx.ComputeHash($st))) -replace '-', '').ToLower() } finally { $st.Close() } }
          if ($h2 -eq $want) { [IO.File]::Delete($f) }
          else { if ([IO.File]::Exists($t)) { [IO.File]::Delete($t) }; [IO.File]::Move($f, $t) }
          $n++
        } catch { }
      }
      try { $null = Arch $B $true } catch { }   # Ver0.181~0.182
      # 프로그램이 쓰는 안내 파일(.받은목록 등 점으로 시작)은 숨김으로 둔다. 폴더를 열면 백업 파일과 사진원본 폴더만 보이게
      foreach ($f in @([IO.Directory]::GetFiles($B))) { if ([IO.Path]::GetFileName($f).StartsWith('.')) { try { $a0 = [IO.File]::GetAttributes($f); if (-not ($a0 -band [IO.FileAttributes]::Hidden)) { [IO.File]::SetAttributes($f, $a0 -bor [IO.FileAttributes]::Hidden) } } catch { } } }
      if ($n -gt 0) { try { [IO.File]::AppendAllText([IO.Path]::Combine($B, '.오류기록.txt'), (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + "`t정리`t맨 위에 섞여 있던 사진 ${n}개를 사진원본 폴더로 정리 (지문값 확인)`r`n", (New-Object Text.UTF8Encoding($true))) } catch { } }
    } catch { }
    return $n
  }
  # Ver0.106: 모바일 폰 내장 메모리의 Download 폴더(되살리기용으로 PC → 모바일 폰 보낼 곳)
  function FindDL($sh) {
    foreach ($d in $sh.NameSpace(17).Items()) {
      if (-not $d.IsFolder) { continue }
      if ("$($d.Path)" -notmatch 'usb#|wpdbusenum|\\\\\?\\') { continue }
      foreach ($st in $d.GetFolder.Items()) { foreach ($x in $st.GetFolder.Items()) { if ($x.Name -eq 'Download') { return $x } } }
    }
    return $null
  }
}
. $finder
$sh = New-Object -ComObject Shell.Application
$job = $null; $last = $null; $seen = [DateTime]::Now
$copy = {
  param($T, $SF, $finderText)
  . ([ScriptBlock]::Create($finderText))
  function St($o) { try { [IO.File]::WriteAllText($SF, ($o | ConvertTo-Json -Compress -Depth 4), [Text.Encoding]::UTF8) } catch { } }
  # 진짜 파일 이름(확장자 포함). 윈도우가 "알려진 확장자 숨기기"이면 .Name 에 확장자가 빠질 수 있어서
  # Ver0.175: USB(MTP) 파일은 System.FileName 이 비거나 확장자가 빠질 수 있다 → System.FileExtension 으로 채우고, 한글은 NFC 로 맞춘다
  function FN($it) { $n = $null; try { $n = $it.ExtendedProperty('System.FileName') } catch { }; if (-not $n) { $n = $it.Name }; $n = "$n"
    if (-not $it.IsFolder) { $x = $null; try { $x = "$($it.ExtendedProperty('System.FileExtension'))" } catch { }; if ($x -and $x.StartsWith('.') -and -not $n.EndsWith($x, [StringComparison]::OrdinalIgnoreCase)) { $n += $x } }
    try { $n = $n.Normalize([Text.NormalizationForm]::FormC) } catch { }; return $n }
  # Ver0.175: 파일 다루기는 모두 .NET 으로 (PowerShell 의 Test-Path·Get-Item 등은 네트워크 드라이브(Z:)를 뒤에서 도는 작업이 못 볼 때 오류가 남)
  function Ex($p) { try { return ([IO.File]::Exists("$p") -or [IO.Directory]::Exists("$p")) } catch { return $false } }
  function FLen($p) { try { return (New-Object IO.FileInfo -ArgumentList "$p").Length } catch { return -1 } }
  function FInfo($p) { return (New-Object IO.FileInfo -ArgumentList "$p") }
  function MkD($p) { [void][IO.Directory]::CreateDirectory("$p") }
  function RmF($p) { try { if ([IO.File]::Exists("$p")) { [IO.File]::SetAttributes("$p", 'Normal'); [IO.File]::Delete("$p") } } catch { } }
  function MvF($a, $b) { RmF $b; try { [IO.File]::Move("$a", "$b") } catch { [IO.File]::Copy("$a", "$b", $true); RmF $a } }
  function Sha($p) { $fs = [IO.File]::OpenRead("$p"); try { $h = [Security.Cryptography.SHA256]::Create(); return (([BitConverter]::ToString($h.ComputeHash($fs))) -replace '-', '').ToLower() } finally { $fs.Close() } }
  # Ver0.166: 사진·동영상 등 다른 복사의 속도를 빼앗지 않게, 이 복사는 낮은 우선순위로 돈다
  try { [Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch { }
  try { Add-Type -Namespace CU -Name W -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t);' } catch { }
  $sh = New-Object -ComObject Shell.Application
  # Ver0.166 (대표님: 연결이 제대로 됐는데 자꾸 "끊겼습니다"): 모바일 폰이 잠깐 대답을 늦게 하는 것(화면 꺼짐·사진 앱이 동시에 읽는 중 등)은
  # 끊김이 아니다. 2초 간격으로 여러 번 다시 찾아보고, 그래도 없을 때만 끊겼다고 한다.
  function FindAgain { for ($k = 0; $k -lt 6; $k++) { try { $x = FindCU $sh; if ($x.cu) { return $x } } catch { }; Start-Sleep -Seconds 2 }; return $null }
  $r = FindAgain
  if (-not $r) { St @{ busy = $false; last = @{ ok = $false; msg = '모바일 폰의 Download\묶인연락처풀기 폴더를 찾지 못했습니다' } }; return }
  # Ver0.175: 보관 위치가 Z: 같은 네트워크 드라이브인데 뒤에서 도는 이 작업이 그 글자를 못 보면, 진짜 주소(\\서버\폴더)로 바꿔 쓴다
  if (-not [IO.Directory]::Exists($T) -and "$T" -match '^([A-Za-z]:)(.*)$') { $dl = $Matches[1]; $rest = $Matches[2]
    try { $unc = (Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$dl'").ProviderName; if (-not $unc) { $unc = (Get-CimInstance Win32_MappedLogicalDisk -Filter "DeviceID='$dl'").ProviderName }; if ($unc -and [IO.Directory]::Exists("$unc$rest")) { $T = "$unc$rest" } } catch { } }
  $dst = JP $T '묶인연락처풀기'
  try { MkD $dst } catch { St @{ busy = $false; last = @{ ok = $false; resume = $true; retry = $true; msg = "PC 보관 위치 $dst 에 쓸 수 없습니다 (네트워크 드라이브가 끊겼거나 권한 없음): $_" } }; return }
  $mf = JP $dst '.받은목록.txt'; $nf = JP $dst '.전체수.txt'; $hf = JP $dst '.지문값.txt'
  # Ver0.168: 대표님이 이름을 붙인 백업 파일(원래 이름 → 바꾼 이름). 바꾼 이름으로 PC에 있으면 있는 것으로 보고 다시 받지 않는다
  $ren = @{}; try { $rf0 = JP $dst '.이름바꾸기.txt'; if (Ex $rf0) { foreach ($x in [IO.File]::ReadAllLines($rf0, [Text.Encoding]::UTF8)) { $a = $x.Split("`t"); if ($a.Count -ge 2 -and $a[0] -and $a[1]) { $ren[$a[0]] = $a[1] } } } } catch { }
  $done = @{}; $prev = 0
  try { if (Ex $mf) { foreach ($ln in [IO.File]::ReadAllLines($mf, [Text.Encoding]::UTF8)) { $a = $ln.Split("`t"); if ($a.Count -ge 2) { $done[$a[0]] = [int64]$a[1] } } } } catch { $done = @{} }
  try { if (Ex $nf) { $prev = [int]([IO.File]::ReadAllText($nf).Trim()) } } catch { }
  $S = @{ seen = 0; skip = 0; n = 0; bad = 0; miss = 0; bytes = 0; t0 = [DateTime]::Now; stop = $false; at = [DateTime]::MinValue; files = (New-Object System.Collections.ArrayList); resumed = $done.Count; ph = 'walk'; d = 0; tot = 0; yieldSec = 0; cpu = @{}; cpuAt = [DateTime]::MinValue }
  $mw = $null
  $S.tidy = 0; try { St @{ busy = $true; phase = 'walk'; done = 0; total = 1; msg = '보관 폴더 정리 중 (맨 위에 섞인 사진 → 사진원본)…' }; $S.tidy = Tidy $dst } catch { }
  try { $ren = @{}; $rf0 = JP $dst '.이름바꾸기.txt'; if (Ex $rf0) { foreach ($x in [IO.File]::ReadAllLines($rf0, [Text.Encoding]::UTF8)) { $a = $x.Split("`t"); if ($a.Count -ge 2 -and $a[0] -and $a[1]) { $ren[$a[0]] = $a[1] } } } } catch { }   # Ver0.181: 정리로 옮긴 것도
  $S.why = New-Object System.Collections.ArrayList; $S.rootN = -1; $S.gn = 0
  # ---------- Ver0.166: 양보 (다른 USB 복사가 돌고 있으면 쉬기) ----------
  function Other {
    try { if ([CU.W]::FindWindow('OperationStatusWindow', $null) -ne [IntPtr]::Zero) { return '윈도우 파일 복사 창(사진·동영상 복사)' } } catch { }
    try { # 사진 가져오기·스마트 스위치가 실제로 일하는 중인지(3초 동안 CPU를 쓰는지)로 본다. 켜져만 있으면 쉬지 않는다
      $busyP = ''; $nowC = @{}
      foreach ($pr in @(Get-Process -Name 'Microsoft.Photos', 'PhotosApp', 'SmartSwitchPC', 'SmartSwitch' -ErrorAction SilentlyContinue)) { $nowC["$($pr.Id)"] = $pr.TotalProcessorTime.TotalSeconds
        if ($S.cpu.ContainsKey("$($pr.Id)") -and ($nowC["$($pr.Id)"] - $S.cpu["$($pr.Id)"]) -gt 0.6) { $busyP = $(if ($pr.ProcessName -like 'Smart*') { '스마트 스위치' } else { '사진 가져오기' }) } }
      $S.cpu = $nowC; if ($busyP) { return $busyP }
    } catch { }
    return ''
  }
  function Calm {
    if (([DateTime]::Now - $S.cpuAt).TotalSeconds -lt 3) { return }   # 너무 자주 살피지 않는다(3초마다)
    $S.cpuAt = [DateTime]::Now
    $w0 = $null
    while ($true) {
      $o = Other
      if (-not $o) { if ($w0) { $S.yieldSec += ([DateTime]::Now - $w0).TotalSeconds; Prog $true }; return }
      if (-not $w0) { $w0 = [DateTime]::Now }
      if (Ex (JP $T '.stop')) { $S.stop = $true; return }
      St @{ busy = $true; fast = $S.fast; yield = $true; phase = $S.ph; done = $S.d; total = $S.tot; resumed = $S.resumed; msg = "양보 중: $o 이(가) 돌고 있어 그 속도를 빼앗지 않게 쉽니다 ($([int]([DateTime]::Now - $w0).TotalSeconds)초째). 끝나면 저절로 이어서 받습니다" }
      Start-Sleep -Seconds 3
    }
  }
  function Prog($force) {
    if (-not $force -and ([DateTime]::Now - $S.at).TotalMilliseconds -lt 700) { return }
    $S.at = [DateTime]::Now; $sec = ([DateTime]::Now - $S.t0).TotalSeconds
    if ($S.fast) {
      $nm = @{ list = '바뀐 것 목록 받기'; check = 'PC에 이미 있는지 견주기'; copy = '바뀐 것만 받기'; compare = '모바일 폰 목록과 PC 견주기' }[$S.ph]
      St @{ busy = $true; fast = $true; phase = $S.ph; done = $S.d; total = $S.tot; resumed = $S.resumed; cur = $S.cur; msg = "빠른 백업(바뀐 것만): $nm $($S.d) / $($S.tot)개" + $(if ($S.cur) { " · 지금 받는 파일: $($S.cur) ($([math]::Round([math]::Max(0,$S.curLen)/1MB,1))MB)" } else { '' }) + " · 새로 받음 $($S.n)개 ($([math]::Round($S.bytes/1MB,1))MB, 초당 $([math]::Round($S.bytes/1MB/[math]::Max($sec,0.1),1))MB)" + $(if ($S.bad) { " · 문제 $($S.bad)개" } else { '' }) }
      return
    }
    $tot = [math]::Max($prev, $S.seen)
    St @{ busy = $true; phase = 'walk'; done = $S.seen; total = $tot; resumed = $S.resumed; msg = "모바일 폰 파일 $($S.seen) / ${tot}개 확인 · 지난번에 끝내서 건너뜀 $($S.skip)개 · 새로 복사 $($S.n)개 ($([math]::Round($S.bytes/1MB,1))MB, 초당 $([math]::Round($S.bytes/1MB/[math]::Max($sec,0.1),1))MB)" + $(if ($S.bad) { " · 문제 $($S.bad)개" } else { '' }) }
  }
  # 복사가 끝날 때까지 기다린다: 크기가 맞으면 끝, 60초 동안 한 바이트도 늘지 않으면 실패 (큰 파일도 자라는 동안은 기다림)
  function WaitSize($p, $size) {
    $last = -1; $still = 0
    while ($still -lt 300) { Start-Sleep -Milliseconds 200
      $len = -1; try { if (Ex $p) { $len = (FLen $p) } } catch { }
      if ($size -gt 0 -and $len -eq $size) { return $true }
      if ($size -le 0 -and $len -ge 0 -and $still -ge 10) { return $true }
      if ($size -gt 0 -and $len -gt 0 -and $still -ge 75) { return $true }   # Ver0.174: 모바일 폰이 알려 준 크기가 틀려 15초 동안 더 늘지 않으면, 받은 그대로 두고 지문값으로 판단한다(예전: 60초 기다린 뒤 실패)
      if ($len -ne $last) { $last = $len; $still = 0; $S.curLen = $len } else { $still++ }
      if (([DateTime]::Now - $S.at).TotalSeconds -ge 5) { Prog $true } }
    return $false
  }
  # Ver0.175: 모바일 폰 파일 하나를 받는 단 하나의 길. 늘 새 빈 폴더에 받은 뒤, 거기 생긴 파일의 진짜 이름·크기를 본다
  # (윈도우가 USB 파일 이름에서 확장자를 빼고 알려 주거나, 크기를 예전 값으로 알려 줘도 틀리지 않게)
  function Grab($it, $size) {
    $S.gn++; $g = JP $tmpD ('g' + $PID + '_' + $S.gn)
    try { if ([IO.Directory]::Exists($g)) { [IO.Directory]::Delete($g, $true) } } catch { }
    MkD $g
    Calm; if ($S.stop) { return $null }
    $S.cur = "$($it.Name)"; $S.curLen = 0; Prog $true   # Ver0.208: 어느 파일에서 멈췄는지 도우미가 알 수 있게 (2분 넘게 소식이 없으면 그 파일을 건너뛰고 다시 시작)
    $sh.NameSpace($g).CopyHere($it, 4 + 16 + 512 + 1024)
    $last = -1; $still = 0; $got = $null
    while ($still -lt 300) { Start-Sleep -Milliseconds 200
      $fs = @(); try { $fs = @([IO.Directory]::GetFiles($g)) } catch { }
      $len = -1; if ($fs.Count -ge 1) { $got = $fs[0]; $len = FLen $got }
      if ($len -ne $last) { $last = $len; $still = 0 } else { $still++ }
      if ($len -ge 0) {
        if ($size -gt 0 -and $len -eq $size -and $still -ge 2) { break }
        if ($size -gt 0 -and $len -gt $size -and $still -ge 15) { break }   # 모바일 폰이 예전(작은) 크기를 알려 준 경우: 3초 더 안 늘면 끝
        if ($size -le 0 -and $still -ge 10) { break }
        if ($len -gt 0 -and $still -ge 75) { break }   # 15초 동안 더 늘지 않으면 받은 그대로(지문값으로 판단)
      }
      if (([DateTime]::Now - $S.at).TotalSeconds -ge 5) { Prog $true } }
    $S.cur = ''; Prog $true
    if (-not $got -or $last -lt 0 -or ($last -eq 0 -and $size -gt 0)) { try { [IO.Directory]::Delete($g, $true) } catch { }; return $null }
    # 윈도우가 아직 쓰는 중이면(임시 이름 → 진짜 이름으로 바꾸는 중 등) 끝날 때까지 기다린 뒤 마지막 이름을 쓴다
    for ($k = 0; $k -lt 40; $k++) { try { $fs = @([IO.Directory]::GetFiles($g)); if ($fs.Count -ge 1) { $got = $fs[0] }; $h0 = [IO.File]::Open($got, 'Open', 'Read', 'None'); $h0.Close(); break } catch { Start-Sleep -Milliseconds 500 } }
    return $got
  }
  function DropG($f) { try { $d = [IO.Path]::GetDirectoryName($f); RmF $f; [IO.Directory]::Delete($d, $true) } catch { } }
  function One($it, $rel) {
    $S.seen++
    $name = FN $it; $key = JP $rel $name; $dd = JP $dst $rel; $p = JP $dd $name
    $isPh = $name -match '^[0-9a-f]{64}'
    if ($isPh -and $done.ContainsKey($key) -and (Ex $p) -and (FLen $p) -eq $done[$key]) { $S.skip++; [void]$S.files.Add(@{ rel = $rel; name = $name; size = $done[$key] }); Prog $false; return }
    $size = [int64]0; try { $size = [int64]("0" + $it.ExtendedProperty('System.Size')) } catch { }
    $ent = @{ rel = $rel; name = $name; size = $size }; [void]$S.files.Add($ent)
    if ($S.skip8 -and $S.skip8.ContainsKey($name)) { $S.bad++; BadWhy $name '지난번 USB로 받다가 2분 넘게 멈춰 이번에는 건너뜀'; Prog $false; return }   # Ver0.208
    if (-not $S.skip8) { $S.skip8 = @{}; try { $sk0 = JP $T '.건너뛸파일.txt'; if (Ex $sk0) { foreach ($x in [IO.File]::ReadAllLines($sk0, [Text.Encoding]::UTF8)) { if ($x.Trim()) { $S.skip8[$x.Trim()] = 1 } } } } catch { } ; if ($S.skip8.ContainsKey($name)) { $S.bad++; BadWhy $name '지난번 USB로 받다가 2분 넘게 멈춰 이번에는 건너뜀'; Prog $false; return } }
    if ((Ex $p) -and ($size -le 0 -or (FLen $p) -eq $size) -and -not ($isPh -and -not $done.ContainsKey($key))) { $S.skip++; Prog $false; return }
    if ($rel -eq '' -and $ren.ContainsKey($name)) { $p2 = JP $dst $ren[$name]; if ((Ex $p2) -and ($size -le 0 -or (FLen $p2) -eq $size)) { $S.skip++; Prog $false; return } }   # 이름을 붙여 둔 백업
    if ($isPh -and (Ex $p) -and (FLen $p) -eq $size) {
      $h = (Sha $p)
      if ($h -eq $name.Substring(0, 64)) { $mw.WriteLine("$key`t$size"); $done[$key] = $size; $S.skip++; Prog $false; return }
    }
    $got = Grab $it $size
    if ($S.stop) { if ($got) { DropG $got }; return }
    if (-not $got) { $S.bad++; BadWhy $key "USB로 받기 시작했지만 파일이 생기지 않음 (알려 준 크기 $size 바이트)"; $S.n++; Prog $false; return }
    $real = [IO.Path]::GetFileName($got); try { $real = $real.Normalize([Text.NormalizationForm]::FormC) } catch { }
    $len = FLen $got
    $ok = $true
    if ($isPh -and ($real -match '^[0-9a-f]{64}') -and (Sha $got) -ne $real.Substring(0, 64)) { $ok = $false; BadWhy (JP $rel $real) "받은 사진의 지문값이 이름과 다름 ($len 바이트)" }
    if (-not $ok) { DropG $got; $S.bad++ }
    else {
      # 진짜 이름·크기로 적는다 (USB가 알려 준 이름에 확장자가 빠졌거나 크기가 예전 값이어도 비교가 맞게)
      $ent.name = $real; $ent.size = $len; $key = JP $rel $real; $p = JP $dd $real
      MkD $dd; MvF $got $p; DropG $got
      $S.bytes += $len; if ($isPh) { $mw.WriteLine("$key`t$len"); $done[$key] = $len }
    }
    $S.n++; Prog $false
  }
  function Walk($f, $rel) {
    # Ver0.174: 파일 먼저, 폴더는 나중에. 사진원본처럼 큰 폴더를 USB가 못 읽어도(시간 초과) 맨 위 백업 파일은 받는다
    $all = @($f.Items()); $its = @($all | Where-Object { -not $_.IsFolder }) + @($all | Where-Object { $_.IsFolder })
    if ($rel -eq '') { $S.rootN = $all.Count }
    foreach ($it in $its) {
      if ($S.stop) { return }
      if (Ex (JP $T '.stop')) { $S.stop = $true; return }
      if ($it.IsFolder) { try { Walk $it.GetFolder (JP $rel $it.Name) } catch { if (-not (FindAgain)) { throw }; BadWhy (JP $rel $it.Name) "USB로 이 폴더 안을 읽지 못함 (파일이 많아 시간이 넘었을 수 있음): $_" } }
      elseif ($rel -eq '' -and ((FN $it) -like '_파일목록*' -or (FN $it) -like '_사진묶음*')) { }   # 빠른 백업용 안내 파일은 백업이 아니라 받지 않는다
      else { try { One $it $rel } catch { $S.bad++; BadWhy (JP $rel (FN $it)) "받기 실패: $_" } }   # 파일 하나가 잠깐 대답하지 않아도 전체를 멈추지 않는다
    }
  }
  # ---------- Ver0.166: 빠른 길 = 모바일 폰 앱이 만들어 둔 _파일목록.txt 한 개만 받아 견주고, 없는 것만 받는다 ----------
  $tmpD = JP $dst '.받는중'   # Ver0.177: 임시 자리도 C 드라이브가 아니라 대표님이 정한 보관 폴더 안(숨은 칸)
  function GetOne($fold, $name, $dir, $want) {   # 모바일 폰 파일 하나를 $dir 로. 받은 PC 경로 또는 $null
    $it = $null; for ($k = 0; $k -lt 3 -and -not $it; $k++) { try { $it = $fold.ParseName($name) } catch { }; if (-not $it) { Start-Sleep -Milliseconds 500 } }
    if (-not $it) { return $null }
    return (GetIt $it $dir $want)
  }
  function GetIt($it, $dir, $want) {   # Ver0.175: 빈 폴더에 받아 진짜 이름으로 $dir 에 옮긴다
    $size = $want; if ($size -le 0) { try { $size = [int64]("0" + $it.ExtendedProperty('System.Size')) } catch { } }
    $got = Grab $it $size
    if (-not $got) { return $null }
    MkD $dir; $p = JP $dir ([IO.Path]::GetFileName($got)); MvF $got $p; DropG $got
    return $p
  }
  function LocalSha($rel, $p, $len) {   # PC 쪽 파일 지문값 (크기·고친 때가 같으면 적어 둔 값을 다시 씀)
    $fi = FInfo $p; $k = "$rel`t$len`t$($fi.LastWriteTimeUtc.Ticks)"
    if ($S.hs.ContainsKey($k)) { return $S.hs[$k] }
    $h = (Sha $p); $S.hs[$k] = $h; $S.hsNew = $true; return $h
  }
  # Ver0.174: 무엇이 왜 "다른 것"인지 남긴다 (화면에 예 3개, 보관 폴더 .오류기록.txt 에 모두)
  function BadWhy($nm, $why) { [void]$S.why.Add("$nm : $why"); try { [IO.File]::AppendAllText((JP $dst '.오류기록.txt'), ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + "`t" + $nm + "`t" + $why) + "`r`n", (New-Object Text.UTF8Encoding($true))) } catch { } }
  # Ver0.175: 무엇이 어떻게 보였는지 보관 폴더 .USB점검.txt 에 남긴다(다음에 문제가 나면 바로 까닭을 알 수 있게)
  function Diag($items) { try {
    $sb = New-Object Text.StringBuilder
    [void]$sb.AppendLine("USB 점검 " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + " / 도우미 0.175 / PowerShell " + $PSVersionTable.PSVersion + " / 보관 " + $dst + " (있음: " + [IO.Directory]::Exists($dst) + ")")
    [void]$sb.AppendLine("모바일 폰: " + $r.phone + " / 맨 위 " + @($items).Count + "개")
    $k = 0; foreach ($x in @($items)) { if ($k -ge 12) { break }; $k++; $fn1 = ''; $ex1 = ''; $sz1 = ''; try { $fn1 = "$($x.ExtendedProperty('System.FileName'))" } catch { }; try { $ex1 = "$($x.ExtendedProperty('System.FileExtension'))" } catch { }; try { $sz1 = "$($x.ExtendedProperty('System.Size'))" } catch { }
      [void]$sb.AppendLine("  Name=[" + $x.Name + "] FileName=[" + $fn1 + "] Ext=[" + $ex1 + "] 크기=" + $sz1 + " 폴더=" + $x.IsFolder + " → 쓰는 이름 [" + (FN $x) + "]") }
    $lx = @(@($items) | Where-Object { "$($_.Name)" -like '_파일*' }); [void]$sb.AppendLine("_파일목록 비슷한 것: " + (($lx | ForEach-Object { FN $_ }) -join ', '))
    WTxt (JP $dst '.USB점검.txt') $sb.ToString() (New-Object Text.UTF8Encoding($true))
  } catch { } }
  function WhyTxt { $w = @($S.why); if ($w.Count -le 3) { return ($w -join ' / ') }; return ((@($w[0]) + @($w[($w.Count - 2)..($w.Count - 1)])) -join ' / ') + " (모두 $($w.Count)가지)" }   # Ver0.175: 맨 처음 것 + 마지막 2개
  function Fast {
    $S.fast = $true; $S.ph = 'list'; $S.d = 0; $S.tot = 1; Prog $true
    MkD $tmpD; try { [IO.File]::SetAttributes($tmpD, 'Hidden, Directory') } catch { }
    # 맨 위 폴더(백업 파일 몇 개와 사진원본 폴더뿐이라 빠름)를 한 번 읽어, 가장 최근 _파일목록·_사진묶음을 고른다 (앱을 다시 깔면 "_파일목록 (1).txt"가 될 수 있음)
    $rootIt = $null; for ($k = 0; $k -lt 3 -and $null -eq $rootIt; $k++) { try { $rootIt = @($r.cu.GetFolder.Items()) } catch { Start-Sleep -Seconds 2 } }
    if ($null -eq $rootIt) { BadWhy '빠른 백업' 'USB로 모바일 폰 백업 폴더 맨 위를 읽지 못함'; return $false }
    $S.rootIt = $rootIt; $S.rootBy = @{}; $S.rootBase = @{}
    $skipF = JP $T '.건너뛸파일.txt'; if (-not $S.skip8) { $S.skip8 = @{} }; try { if (Ex $skipF) { foreach ($x in [IO.File]::ReadAllLines($skipF, [Text.Encoding]::UTF8)) { if ($x.Trim()) { $S.skip8[$x.Trim()] = 1 } } } } catch { }   # Ver0.208: 지난번 2분 넘게 멈췄던 파일
    foreach ($x in $rootIt) { if (-not $x.IsFolder) { $fx = FN $x; $S.rootBy[$fx] = $x; $bx = [IO.Path]::GetFileNameWithoutExtension($fx); if ($S.rootBase.ContainsKey($bx)) { $S.rootBase[$bx] = $null } else { $S.rootBase[$bx] = $x } } }
    Diag $rootIt
    $li = @($rootIt | Where-Object { -not $_.IsFolder -and (FN $_) -match '^_파일목록( \(\d+\))?(\.txt)?$' } | Sort-Object { $_.ModifyDate } -Descending)
    $S.packIt = @($rootIt | Where-Object { -not $_.IsFolder -and (FN $_) -match '^_사진묶음( \(\d+\))?(\.zip)?$' } | Sort-Object { $_.ModifyDate } -Descending) | Select-Object -First 1
    if ($S.packIt -and $S.skip8.ContainsKey("$($S.packIt.Name)")) { BadWhy '_사진묶음' '지난번 USB로 받다가 2분 넘게 멈춰 이번에는 건너뜀 (사진은 하나씩 받거나 와이파이로 받음)'; $S.packIt = $null }
    if (-not $li.Count) { BadWhy '빠른 백업' "모바일 폰 앱이 만든 _파일목록.txt 가 USB에 보이지 않음 (맨 위 파일 $($rootIt.Count)개). 예전 방식으로 하나씩 받습니다"; $S.whyInfo = 1; return $false }
    $lp = GetIt $li[0] $tmpD 0
    if (-not $lp) { BadWhy '빠른 백업' '_파일목록.txt 를 USB로 받지 못함'; return $false }
    $ln = [IO.File]::ReadAllLines($lp, [Text.Encoding]::UTF8)
    if ($ln.Count -lt 1 -or -not $ln[0].StartsWith('#')) { return $false }
    $man = New-Object System.Collections.ArrayList
    for ($i = 1; $i -lt $ln.Count; $i++) { $a = $ln[$i].Split("`t"); if ($a.Count -ge 3 -and $a[0] -and $a[0] -notmatch '\.\.|^[\\/]|:') { [void]$man.Add(@{ p = $a[0]; rel = ($a[0] -replace '/', '\'); size = [int64]$a[1]; sha = $a[2].ToLower() }) } }
    # PC 폴더를 한 번에 읽어 둔다(파일마다 묻지 않아 빠름)
    $loc = @{}
    foreach ($dirN in @('', '사진원본')) { $dp = JP $dst $dirN; if (Ex $dp) { foreach ($fi in ([IO.DirectoryInfo]$dp).EnumerateFiles()) { $loc[(JP $dirN $fi.Name)] = $fi.Length } } }
    $S.hs = @{}; $S.hsNew = $false
    try { if (Ex $hf) { foreach ($x in [IO.File]::ReadAllLines($hf, [Text.Encoding]::UTF8)) { $a = $x.Split("`t"); if ($a.Count -ge 4) { $S.hs["$($a[0])`t$($a[1])`t$($a[2])"] = $a[3] } } } } catch { }
    $S.ph = 'check'; $S.tot = $man.Count; $S.d = 0
    $need = New-Object System.Collections.ArrayList
    foreach ($e in $man) {
      $S.d++; Prog $false
      $p = JP $dst $e.rel; $ok = $false
      if ($loc.ContainsKey($e.rel) -and $loc[$e.rel] -eq $e.size) {
        if ($e.p.StartsWith('사진원본/')) {
          if ($done.ContainsKey($e.rel) -and $done[$e.rel] -eq $e.size) { $ok = $true }
          elseif ((Sha $p) -eq $e.sha) { $mw.WriteLine("$($e.rel)`t$($e.size)"); $done[$e.rel] = $e.size; $ok = $true }
        } else { $ok = (LocalSha $e.rel $p $e.size) -eq $e.sha }
      }
      if (-not $ok -and $ren.ContainsKey($e.rel)) { $alt = $ren[$e.rel]; $ap = JP $dst $alt; if ((Ex $ap) -and (FLen $ap) -eq $e.size) { $ok = (LocalSha $alt $ap $e.size) -eq $e.sha } }   # Ver0.182: 날짜 폴더로 옮긴 것도   # Ver0.168: 이름을 붙여 둔 백업
      if (-not $ok) { [void]$need.Add($e) }
      if (Ex (JP $T '.stop')) { $S.stop = $true; return $true }
    }
    $S.ph = 'copy'; $S.tot = $need.Count; $S.d = 0; Prog $true
    $left = @{}; foreach ($e in $need) { $left[$e.p] = $e }
    function Place($e, $src) {   # 받은 파일을 지문값으로 확인한 뒤에만 제자리에 놓는다
      $h = (Sha $src); $len = (FLen $src)
      if ($h -ne $e.sha -or $len -ne $e.size) { RmF $src; return $false }
      $p = JP $dst $e.rel; MkD ([IO.Path]::GetDirectoryName($p))
      MvF $src $p; $S.bytes += $len; $S.n++
      if ($e.p.StartsWith('사진원본/')) { $mw.WriteLine("$($e.rel)`t$len"); $done[$e.rel] = $len } else { $null = LocalSha $e.rel $p $len }
      return $true
    }
    # ① 새 사진은 _사진묶음.zip 한 파일로 한 번에 (작은 파일을 하나씩 받는 것보다 훨씬 빠르고, USB로 안 보이는 숨은 사진도 들어 있음)
    $phN = @($need | Where-Object { $_.p.StartsWith('사진원본/') }).Count
    if ($need.Count -gt 0 -and -not $S.stop) {   # Ver0.174: 묶음에는 최근 백업 파일도 들어 있다
      $zp = $null; if ($S.packIt) { $zp = GetIt $S.packIt $tmpD 0 }
      if ($zp) { try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $z = [IO.Compression.ZipFile]::OpenRead($zp)
        foreach ($en in $z.Entries) { if ($S.stop) { break }; $e = $left[$en.FullName]; if (-not $e) { continue }
          $tp = JP $tmpD ('z_' + [IO.Path]::GetFileName($en.FullName)); $is = $en.Open(); $os = [IO.File]::Create($tp); $is.CopyTo($os); $os.Close(); $is.Close()
          if (Place $e $tp) { $left.Remove($en.FullName) } ; $S.d++; Prog $false }
        $z.Dispose() } catch { try { $z.Dispose() } catch { } }
        RmF $zp }
    }
    # ② 나머지(새 백업 파일 등)는 하나씩
    $phF = $null; try { $pi = $r.cu.GetFolder.ParseName('사진원본'); if ($pi) { $phF = $pi.GetFolder } } catch { }
    foreach ($e in @($left.Values)) {
      if ($S.stop) { break }
      if (Ex (JP $T '.stop')) { $S.stop = $true; break }
      $isP = $e.p.StartsWith('사진원본/'); $nm = [IO.Path]::GetFileName($e.rel)
      $got = $null
      if ($S.skip8.ContainsKey($nm) -or $S.skip8.ContainsKey([IO.Path]::GetFileNameWithoutExtension($nm))) { $S.bad++; BadWhy $nm '지난번 USB로 받다가 2분 넘게 멈춰 이번에는 건너뜀 (와이파이 백업이나 다음 USB 때 다시 받음)'; $S.d++; Prog $false; continue }
      if ($isP) {   # 숨은 사진이 30개 넘게 안 보이면 나머지 사진은 USB로 하나씩 찾지 않는다(헛걸음으로 시간 쓰지 않게)
        if ($phF -and $S.miss -lt 30) { $it0 = $null; try { $it0 = $phF.ParseName($nm) } catch { }; if ($it0) { try { $got = GetIt $it0 (JP $tmpD 'one') $e.size } catch { } } } }
      else { $it1 = $S.rootBy[$nm]; if (-not $it1) { $it1 = $S.rootBase[$nm] }; if (-not $it1) { $it1 = $S.rootBase[[IO.Path]::GetFileNameWithoutExtension($nm)] }   # Ver0.175: 확장자가 빠진 이름으로 보여도 찾는다
        if ($it1) { try { $got = GetIt $it1 (JP $tmpD 'one') $e.size } catch { BadWhy $nm "USB로 받다가 오류: $_" } } }
      if ($got) { $gl = (FLen $got); if (Place $e $got) { $left.Remove($e.p) } else { $S.bad++; BadWhy $nm "받은 크기 $gl / 목록 크기 $($e.size) 바이트, 지문값 다름 (모바일 폰이 USB에 예전 크기를 알려 준 것으로 보임)" } }
      elseif ($isP) { $S.miss++ }   # USB로는 안 보이는 숨은 사진: 다음 사진 묶음이나 와이파이로 받는다
      else { if (-not (FindAgain)) { throw '끊김' }; $S.bad++; BadWhy $nm $(if ($S.rootBy.ContainsKey($nm) -or $S.rootBase.ContainsKey([IO.Path]::GetFileNameWithoutExtension($nm))) { 'USB로 받다가 실패' } else { 'USB에서 이 이름의 파일이 보이지 않음' }) }
      $S.d++; Prog $false
    }
    # ③ 목록을 만든 뒤에 새로 생긴 백업 파일(맨 위 폴더만, 몇 개뿐이라 빠름)
    if (-not $S.stop) { $inMan = @{}; foreach ($e in $man) { $inMan[$e.p] = 1 }
      try { foreach ($it in $S.rootIt) { if ($it.IsFolder) { continue }; $fn0 = FN $it; if ($inMan.ContainsKey($fn0) -or $fn0 -like '_파일목록*' -or $fn0 -like '_사진묶음*') { continue }; try { One $it '' } catch { $S.bad++; BadWhy $fn0 "목록 뒤에 새로 생긴 파일 받기 실패: $_" } } } catch { } }
    if ($S.hsNew) { try { $sb = New-Object Text.StringBuilder; foreach ($k in $S.hs.Keys) { [void]$sb.Append($k).Append("`t").Append($S.hs[$k]).Append("`n") }; WTxt $hf $sb.ToString() (New-Object Text.UTF8Encoding($false)) } catch { } }
    RmF $lp
    $S.man = $man; $S.left = $left.Count
    return $true
  }
  St @{ busy = $true; phase = 'list'; fast = $true; done = 0; total = 1; resumed = $done.Count; msg = '모바일 폰 앱이 만들어 둔 바뀐 것 목록을 찾는 중…' }
  $fastOk = $false
  try {
    $mw = New-Object IO.StreamWriter($mf, $true, (New-Object Text.UTF8Encoding($false))); $mw.AutoFlush = $true
    try { $fastOk = Fast } catch { $fastOk = $false; BadWhy '빠른 백업' "오류: $_ (줄 $($_.InvocationInfo.ScriptLineNumber))"; if ("$_" -match '끊김' -or -not (FindAgain)) { throw } }
    if (-not $fastOk -and -not $S.stop) {   # 예전 판 앱(목록 없음): 예전처럼 하나씩 훑는다. 잠깐 대답이 없으면 3번까지 다시
      $S.fast = $false
      for ($try = 0; $try -lt 3; $try++) {
        try { $S.files = (New-Object System.Collections.ArrayList); $S.seen = 0; Walk $r.cu.GetFolder ''; break }
        catch { BadWhy '하나씩 받기' "$($try + 1)번째 오류: $_ (줄 $($_.InvocationInfo.ScriptLineNumber))"; $r = FindAgain; if (-not $r) { throw } }
      }
    }
  } catch {
    $err = "$_"; try { $mw.Close() } catch { }
    # Ver0.169: 예전에는 어떤 오류든 "연결이 끊겼습니다"로만 보여 연결이 멀쩡해도 자꾸 떴다. 이제 정말 모바일 폰이 안 보일 때만 끊김이라고 하고, 아니면 실제 오류를 적고 저절로 다시 한다
    try { [IO.File]::AppendAllText((JP $dst '.오류기록.txt'), ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + "`t" + $err) + "`r`n", (New-Object Text.UTF8Encoding($true))) } catch { }
    if (-not (FindAgain)) { St @{ busy = $false; last = @{ ok = $false; resume = $true; at = (Get-Date).ToString('HH:mm'); msg = "모바일 폰 연결이 끊겼습니다 (12초 동안 여러 번 다시 찾아도 모바일 폰이 보이지 않음). 받은 것 $($S.n)개까지 PC에 남았습니다. 다시 꽂으면 처음부터 하지 않고 이어서 합니다" } }; return }
    St @{ busy = $false; last = @{ ok = $false; resume = $true; retry = $true; at = (Get-Date).ToString('HH:mm'); msg = "잠깐 멈춤 (연결은 그대로입니다). 받은 것 $($S.n)개까지 PC에 남았고 45초 뒤 저절로 이어서 합니다. 까닭: $($err.Substring(0, [math]::Min(120, $err.Length)))" } }; return
  }
  try { $mw.Close() } catch { }
  try { if ([IO.Directory]::Exists($tmpD)) { [IO.Directory]::Delete($tmpD, $true) } } catch { }   # Ver0.177: 임시 칸은 끝나면 지운다
  if (-not $S.stop -and -not (FindAgain)) { St @{ busy = $false; last = @{ ok = $false; resume = $true; msg = "모바일 폰 연결이 끊겼습니다 (12초 동안 여러 번 다시 찾아도 모바일 폰이 보이지 않음). 받은 것 $($S.n)개까지 PC에 남았습니다. 다시 꽂으면 처음부터 하지 않고 이어서 합니다" } }; return }
  if ($S.stop) { RmF (JP $T '.stop'); St @{ busy = $false; last = @{ ok = $false; resume = $true; msg = "멈췄습니다 (멈춤 단추). 저절로 다시 시작하지 않습니다. 새로 받은 것 $($S.n)개는 PC에 남았고, [▶ 바로 시작]을 누르거나 USB를 뽑았다 다시 꽂으면 끝낸 것은 건너뛰고 이어서 합니다"; stopped = $true } }; return }
  $yTxt = $(if ($S.yieldSec -ge 1) { ", 다른 복사에 $([int]$S.yieldSec)초 양보" } else { '' })
  $secAll = [int]([DateTime]::Now - $S.t0).TotalSeconds
  if ($fastOk) {
    $cnt = $S.man.Count; $match = $cnt - $S.left; $bad = $S.bad
    try { WTxt $nf "$cnt" $null } catch { }
    $perfect = ($bad -eq 0) -and ($S.left -eq 0)
    $msg = $(if ($perfect) { "완벽합니다. PC와 모바일 폰이 똑같습니다 (빠른 백업: 파일 ${cnt}개 모두 같음, 바뀐 것만 새로 받음 $($S.n)개, ${secAll}초$yTxt, 모두 지문값 확인)" }
      elseif ($bad -eq 0) { "백업했습니다 (빠른 백업: 파일 ${cnt}개 중 ${match}개 같음, 새로 받음 $($S.n)개, ${secAll}초$yTxt). USB로는 안 보이는 숨은 사진 $($S.left)개는 다음 USB 연결이나 와이파이 백업 때 받습니다" }
      else { "다른 것이 있습니다: 파일 ${cnt}개 중 PC와 똑같은 것 ${match}개, 받지 못한 것 ${bad}개$(if ($S.why.Count) { ' [' + (WhyTxt) + ']' }). 자세한 것은 보관 폴더의 .오류기록.txt. 다시 꽂거나 [지금 바로 시작]을 누르면 다른 것만 다시 받습니다" })
    St @{ busy = $false; done = $S.n; total = $S.n; last = @{ ok = ($bad -eq 0); fast = $true; msg = $msg; files = $cnt; match = $match; copied = $S.n; miss = $S.left; sec = $secAll; yieldSec = [int]$S.yieldSec } }
    return
  }
  $list = $S.files
  if ($list.Count -eq 0) {   # Ver0.174: 하나도 못 읽었는데 "다른 것이 있습니다"라고 하지 않는다. 무엇 때문인지 그대로 보여 준다
    St @{ busy = $false; last = @{ ok = $false; resume = $true; retry = $true; at = (Get-Date).ToString('HH:mm'); msg = "모바일 폰 백업 폴더 안의 파일을 USB로 하나도 읽지 못했습니다 (맨 위에 보인 것 $($S.rootN)개). 모바일 폰 화면 잠금을 풀고, 알림에서 [파일 전송]인지 본 뒤 [▶ 바로 시작]을 눌러 주세요. 까닭: $(if ($S.why.Count) { (WhyTxt) } else { '알 수 없음' })" } }; return
  }
  try { WTxt $nf "$($list.Count)" $null } catch { }
  # Ver0.71: 끝나면 모바일 폰 파일 목록과 PC 파일을 하나하나 비교한다(있는지, 크기가 같은지)
  St @{ busy = $true; phase = 'compare'; done = 0; total = $list.Count; msg = '모바일 폰과 PC를 비교하는 중…' }
  $match = 0; $ci = 0
  $diffEg = New-Object System.Collections.ArrayList
  foreach ($x in $list) { $p = JP (JP $dst $x.rel) $x.name; if (-not (Ex $p) -and $ren.ContainsKey($x.name)) { $p = JP (JP $dst $x.rel) $ren[$x.name] }   # Ver0.170: 대표님이 이름을 바꾼 백업도 같은 것으로
    if ((Ex $p) -and ($x.size -le 0 -or (FLen $p) -eq $x.size)) { $match++ } elseif ($diffEg.Count -lt 3) { [void]$diffEg.Add($x.name) }; $ci++; if ($ci % 500 -eq 0) { St @{ busy = $true; phase = 'compare'; done = $ci; total = $list.Count; msg = "모바일 폰과 PC를 비교하는 중: $ci / $($list.Count)개" } } }
  $bad = $S.bad; $n = $S.n
  $perfect = ($bad -eq 0) -and ($match -eq $list.Count)
  $msg = $(if ($perfect) { "완벽합니다. PC와 모바일 폰이 똑같습니다 (파일 $($list.Count)개 모두 같음, 새로 복사 ${n}개, 지난번에 끝내서 건너뜀 $($S.skip)개, 사진은 지문값까지 확인$yTxt)" } else { "다른 것이 있습니다: 모바일 폰 파일 $($list.Count)개 중 PC와 똑같은 것 ${match}개, 아직 다른 것 $($list.Count - $match)개$(if ($diffEg.Count) { ' (예: ' + ($diffEg -join ', ') + ')' }), 복사하다 실패한 것 ${bad}개$(if ($S.why.Count) { ' [' + (WhyTxt) + ']' }). 보통 백업하는 사이 모바일 폰에서 새로 생기거나 바뀐 파일입니다. 다시 꽂거나 [지금 바로 시작]을 누르면 다른 것만 다시 받습니다" })
  St @{ busy = $false; done = $n; total = $n; last = @{ ok = $perfect; msg = $msg; files = $list.Count; match = $match; copied = $n } }
}
# ---------- Ver0.106: PC → 모바일 폰 되살리기 (USB) ----------
# 고른 백업(.json + 같이 만든 vcf·확인결과 + 그 백업이 쓰는 원본 사진)을 모바일 폰 Download\묶인연락처풀기_PC에서 로 보낸다.
# 이미 같은 크기로 있는 파일은 건너뛰고, 다 보내면 _보내기끝.txt(백업 이름)를 마지막에 보내 모바일 폰 앱이 바로 연락처에 넣게 한다. PC 쪽 파일은 읽기만 한다.
$send = {
  param($T, $SF, $finderText, $body)
  . ([ScriptBlock]::Create($finderText))
  function Now { return [DateTimeOffset]::Now.ToUnixTimeMilliseconds() }
  function St($o) { try { if (Test-Path $SF) { $old = Get-Content $SF -Raw -Encoding UTF8 | ConvertFrom-Json; if ($old.last -and -not $o.last) { $o.last = $old.last } } } catch { }; [IO.File]::WriteAllText($SF, ($o | ConvertTo-Json -Compress -Depth 4), [Text.Encoding]::UTF8) }
  function Sub($f, $name) {
    $it = $f.ParseName($name); if ($it) { return $it }
    try { $f.NewFolder($name) } catch { }
    for ($w = 0; $w -lt 50 -and -not $it; $w++) { Start-Sleep -Milliseconds 200; $it = $f.ParseName($name) }
    if (-not $it) { $tmp = Join-Path $env:TEMP ('cu_mk_' + [Guid]::NewGuid().ToString('N')); $tf = Join-Path $tmp $name; New-Item -ItemType Directory -Force -Path $tf | Out-Null; New-Item -ItemType File -Force -Path (Join-Path $tf '.keep') | Out-Null; $f.CopyHere($tf, 4 + 16 + 512 + 1024); for ($w = 0; $w -lt 100 -and -not $it; $w++) { Start-Sleep -Milliseconds 300; $it = $f.ParseName($name) } }
    return $it
  }
  $b = $body | ConvertFrom-Json
  $sh = New-Object -ComObject Shell.Application
  St @{ busy = $true; phase = 'send'; done = 0; total = $b.files.Count; msg = '모바일 폰 Download 폴더를 찾는 중…' }
  $dl = FindDL $sh
  if (-not $dl) { St @{ busy = $false; sendLast = @{ ok = $false; at = (Now); msg = '모바일 폰의 Download 폴더를 찾지 못했습니다. 모바일 폰 알림에서 [파일 전송]을 골라 주세요' } }; return }
  $top = Sub $dl.GetFolder '묶인연락처풀기_PC에서'
  if (-not $top) { St @{ busy = $false; sendLast = @{ ok = $false; at = (Now); msg = '모바일 폰에 묶인연락처풀기_PC에서 폴더를 만들지 못했습니다' } }; return }
  $topF = $top.GetFolder; $ph = $null
  $srcs = @((Join-Path $T '묶인연락처풀기'))
  if ($b.root) { $srcs += $b.root; $srcs += (Join-Path $b.root '묶인연락처풀기') }
  $n = 0; $skip = 0; $bad = 0; $bytes = 0; $t0 = [DateTime]::Now; $tot = $b.files.Count; $stopF = Join-Path $T '.stop'
  # Ver0.192 (대표님: 5번이 5만 장을 한 장씩 보내 7시간): 사진을 한 장씩 USB(MTP)로 보내면 초당 2장뿐이다.
  #  ① 모바일 폰에 이미 있는 원본 사진(같은 이름 = 지문값, 같은 크기)은 보내지 않는다(같은 모바일 폰이면 거의 다 있음)
  #  ② 없는 사진만 zip(압축 안 함) 몇 개로 묶어 보낸다. 모바일 폰 앱이 하나씩 꺼내 지문값·크기를 확인하고 바이트 그대로 사진원본에 넣는다
  $have = @{}
  function HaveScan($fo, $tag) { $k = 0; foreach ($x in $fo.Items()) { $k++; try { $have[$x.Name] = [int64]$x.Size } catch { }; if ($k % 1000 -eq 0) { St @{ busy = $true; phase = 'send'; done = 0; total = $tot; msg = "모바일 폰에 이미 있는 원본 사진 확인 중 ($tag) ${k}장" } }; if (Test-Path $stopF) { return } } }
  St @{ busy = $true; phase = 'send'; done = 0; total = $tot; msg = '모바일 폰에 이미 있는 원본 사진을 확인하는 중…' }
  try { $cuIt = $dl.GetFolder.ParseName('묶인연락처풀기'); if ($cuIt) { foreach ($pn in @('.사진원본', '사진원본')) { $pIt = $cuIt.GetFolder.ParseName($pn); if ($pIt) { HaveScan $pIt.GetFolder '모바일 폰 백업 폴더' } } } } catch { }
  try { $pIt = $topF.ParseName('사진원본'); if ($pIt) { HaveScan $pIt.GetFolder '지난번에 보낸 것' } } catch { }
  # Ver0.193 (대표님: 모바일 폰·PC가 꺼지거나 USB가 잠깐 끊겨도 이어서): 다 건너간 묶음은 PC에 적어 둔다(.보낸묶음.txt).
  #  그 묶음이 아직 모바일 폰에 같은 크기로 있으면(앱이 아직 안 풀었음) 그 안의 사진은 다시 보내지 않는다. 앱이 풀었으면 위 사진원본 확인에서 걸러진다.
  $ledF = Join-Path $T '.보낸묶음.txt'; $sentSet = @{}
  try { if (Test-Path -LiteralPath $ledF) { foreach ($ln in [IO.File]::ReadAllLines($ledF, [Text.Encoding]::UTF8)) { $pp = $ln.Split("`t"); if ($pp.Count -lt 3) { continue }; $zIt = $topF.ParseName($pp[0]); if ($zIt -and [int64]("0" + $zIt.ExtendedProperty('System.Size')) -eq [int64]$pp[1]) { foreach ($q in $pp[2].Split('|')) { if ($q) { $sentSet[$q] = 1 } } } } } } catch { }
  $pack = New-Object System.Collections.ArrayList
  foreach ($rel in $b.files) {
    if (Test-Path $stopF) { break }
    $src = $null; foreach ($s0 in $srcs) { $c = Join-Path $s0 ($rel -replace '/', '\'); if (Test-Path -LiteralPath $c) { $src = $c; break } }
    $n++
    if (-not $src) { $bad++; continue }
    $nm = Split-Path $src -Leaf; $len = (Get-Item -LiteralPath $src).Length
    if ($rel.StartsWith('사진원본/')) {
      if (($have.ContainsKey($nm) -and $have[$nm] -eq $len) -or $sentSet.ContainsKey($nm)) { $skip++ } else { [void]$pack.Add(@($src, $nm, $len)) }
    } else {
      $have2 = $topF.ParseName($nm)
      if ($have2 -and [int64]("0" + $have2.ExtendedProperty('System.Size')) -eq $len) { $skip++ }
      else {
        $topF.CopyHere($src, 4 + 16 + 512 + 1024)
        $ok = $false; $wMax = 600 + [int]($len / 200KB); for ($w = 0; $w -lt $wMax; $w++) { Start-Sleep -Milliseconds 200; $it = $topF.ParseName($nm); if ($it -and [int64]("0" + $it.ExtendedProperty('System.Size')) -eq $len) { $ok = $true; break } }
        if ($ok) { $bytes += $len } else { $bad++ }
      }
    }
    if ($n % 200 -eq 0 -or $n -eq $tot) { St @{ busy = $true; phase = 'send'; done = $n; total = $tot; msg = "보낼 것 고르는 중 $n / ${tot}개 (모바일 폰에 이미 있는 사진 ${skip}장은 보내지 않음, 보낼 사진 $($pack.Count)장)" } }
  }
  if ($pack.Count -gt 0 -and -not (Test-Path $stopF)) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $zd = Join-Path $env:TEMP ('cu_zip_' + [Guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Force -Path $zd | Out-Null
    $stamp = [DateTime]::Now.ToString('yyyyMMddHHmmss'); $zi = 0; $pi = 0; $pt = $pack.Count; $sentPh = 0
    while ($pi -lt $pt -and -not (Test-Path $stopF)) {
      $zi++; $zn = '사진묶음_' + $pack[$pi][1].Substring(0, [math]::Min(16, $pack[$pi][1].Length)).ToLower() + '.zip'; $zp = Join-Path $zd $zn; $zNames = New-Object System.Collections.ArrayList   # Ver0.193: 이름 = 첫 사진 지문값 → 끊겨 반쯤 간 묶음은 다음에 같은 이름으로 덮어쓴다
      $za = [IO.Compression.ZipFile]::Open($zp, 'Create'); $zb = 0; $zc = 0
      while ($pi -lt $pt -and $zc -lt 3000 -and $zb -lt 400MB) {
        $it0 = $pack[$pi]; [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $it0[0], $it0[1], [IO.Compression.CompressionLevel]::NoCompression); [void]$zNames.Add($it0[1]); $zb += $it0[2]; $zc++; $pi++
        if ($zc % 200 -eq 0) { St @{ busy = $true; phase = 'send'; done = $sentPh; total = $pt; msg = "원본 사진을 묶는 중 (묶음 $zi): $pi / ${pt}장 · 모바일 폰에 이미 있는 ${skip}장은 보내지 않음" } }
      }
      $za.Dispose(); $zl = (Get-Item -LiteralPath $zp).Length
      St @{ busy = $true; phase = 'send'; done = $sentPh; total = $pt; msg = "모바일 폰으로 보내는 중: 묶음 $zi ($([math]::Round($zl/1MB,1))MB, 사진 ${zc}장) · 지금까지 $sentPh / ${pt}장" }
      $topF.CopyHere($zp, 4 + 16 + 512 + 1024); $t1 = [DateTime]::Now
      $ok = $false; $wMax = 600 + [int]($zl / 100KB); for ($w = 0; $w -lt $wMax; $w++) { Start-Sleep -Milliseconds 200; $it = $topF.ParseName($zn); if ($it -and [int64]("0" + $it.ExtendedProperty('System.Size')) -eq $zl) { $ok = $true; break }; if ($w % 10 -eq 0) { $sec = ([DateTime]::Now - $t1).TotalSeconds; St @{ busy = $true; phase = 'send'; done = $sentPh; total = $pt; msg = "모바일 폰으로 보내는 중: 묶음 $zi ($([math]::Round($zl/1MB,1))MB, 사진 ${zc}장) · $([int]$sec)초째 · 지금까지 $sentPh / ${pt}장" } } }
      Remove-Item -LiteralPath $zp -Force -ErrorAction SilentlyContinue
      if ($ok) { $bytes += $zl; $sentPh += $zc; try { [IO.File]::AppendAllText($ledF, $zn + "`t" + $zl + "`t" + ($zNames -join '|') + "`r`n", (New-Object Text.UTF8Encoding($false))) } catch { } } else { $bad += $zc; break }   # Ver0.193: 끊기면 여기서 멈추고 다시 이어지면 이어서
    }
    Remove-Item -LiteralPath $zd -Recurse -Force -ErrorAction SilentlyContinue
  }
  $resF = Join-Path $env:LOCALAPPDATA 'ContactUnlinkPC\보내기이어하기.json'
  if (Test-Path $stopF) { Remove-Item $resF -Force -ErrorAction SilentlyContinue; Remove-Item $stopF -Force -ErrorAction SilentlyContinue; St @{ busy = $false; done = $n; total = $tot; sendLast = @{ ok = $false; at = (Now); msg = '멈췄습니다 (멈춤 단추). 모바일 폰 연락처는 그대로입니다. 다시 하려면 [시작]을 누르세요' } }; return }
  if ($bad -eq 0) {
    $mk = Join-Path $env:TEMP '_보내기끝.txt'; [IO.File]::WriteAllText($mk, "$($b.name)" + $(if ($b.clean) { "`nclean" } else { "`n" }) + "`n" + [DateTime]::Now.ToString('yyyyMMddHHmmss'), (New-Object Text.UTF8Encoding($false)))
    $topF.CopyHere($mk, 4 + 16 + 512 + 1024); Start-Sleep -Seconds 2
    Remove-Item $resF -Force -ErrorAction SilentlyContinue   # Ver0.193: 다 보냈으니 이어하기 기록을 지운다
  }
  St @{ busy = $false; done = $n; total = $tot; sendLast = @{ ok = ($bad -eq 0); at = (Now); msg = $(if ($bad -eq 0) { "파일 ${tot}개 (새로 $($tot - $skip)개, 이미 있던 것 ${skip}개, $([math]::Round($bytes/1MB,1))MB). 모바일 폰 앱이 바로 연락처에 넣습니다" } else { "${bad}개를 아직 못 보냈습니다(USB가 끊겼거나 모바일 폰이 꺼짐). USB가 다시 이어지면 PC 도우미가 저절로 남은 것만 이어서 보냅니다" }) } }
}
# ---------- Ver0.186 (대표님 지시: 6번 칸은 USB가 꽂혀 있으면 USB로도 보내야) ----------
# PC판 6번 칸에 놓은 연락처 파일(.vcf·.json·.spb·.ecsv.bak·네이버 .csv)을 USB로 모바일 폰 Download\묶인연락처풀기_PC에서\가져올파일 에 넣고
# _더하기파일.txt(파일 이름, 보낸 시각)를 남긴다. 모바일 폰 앱이 보자마자 살피고(넣지 않음) 화면에 결과를 띄운다. [더하기]는 모바일 폰에서 누른다.
$sendVcf = {
  param($SF, $finderText, $src, $name)
  . ([ScriptBlock]::Create($finderText))
  function Now { return [DateTimeOffset]::Now.ToUnixTimeMilliseconds() }
  function St($o) { try { if (Test-Path $SF) { $old = Get-Content $SF -Raw -Encoding UTF8 | ConvertFrom-Json; if ($old.last -and -not $o.last) { $o.last = $old.last } } } catch { }; [IO.File]::WriteAllText($SF, ($o | ConvertTo-Json -Compress -Depth 4), [Text.Encoding]::UTF8) }
  function Sub($f, $name) {
    $it = $f.ParseName($name); if ($it) { return $it }
    try { $f.NewFolder($name) } catch { }
    for ($w = 0; $w -lt 50 -and -not $it; $w++) { Start-Sleep -Milliseconds 200; $it = $f.ParseName($name) }
    if (-not $it) { $tmp = Join-Path $env:TEMP ('cu_mk_' + [Guid]::NewGuid().ToString('N')); $tf = Join-Path $tmp $name; New-Item -ItemType Directory -Force -Path $tf | Out-Null; New-Item -ItemType File -Force -Path (Join-Path $tf '.keep') | Out-Null; $f.CopyHere($tf, 4 + 16 + 512 + 1024); for ($w = 0; $w -lt 100 -and -not $it; $w++) { Start-Sleep -Milliseconds 300; $it = $f.ParseName($name) } }
    return $it
  }
  $sh = New-Object -ComObject Shell.Application
  St @{ busy = $true; phase = 'vcf'; done = 0; total = 1; msg = "USB로 $name 보내는 중: 모바일 폰 Download 폴더를 찾는 중…" }
  $dl = FindDL $sh
  if (-not $dl) { St @{ busy = $false; vcfLast = @{ ok = $false; at = (Now); msg = '모바일 폰의 Download 폴더를 찾지 못했습니다. USB 선을 꽂고 모바일 폰 알림에서 [파일 전송]을 골라 주세요' } }; return }
  $top = Sub $dl.GetFolder '묶인연락처풀기_PC에서'; if ($top) { $top = Sub $top.GetFolder '가져올파일' }
  if (-not $top) { St @{ busy = $false; vcfLast = @{ ok = $false; at = (Now); msg = '모바일 폰에 가져올파일 폴더를 만들지 못했습니다' } }; return }
  $tf = $top.GetFolder; $len = (Get-Item -LiteralPath $src).Length
  St @{ busy = $true; phase = 'vcf'; done = 0; total = 1; msg = "USB로 $name 보내는 중 ($([math]::Round($len/1MB,1))MB)" }
  $tf.CopyHere($src, 4 + 16 + 512 + 1024)
  $ok = $false; for ($w = 0; $w -lt 900; $w++) { Start-Sleep -Milliseconds 200; $it = $tf.ParseName($name); if ($it -and [int64]("0" + $it.ExtendedProperty('System.Size')) -eq $len) { $ok = $true; break } }
  if (-not $ok) { St @{ busy = $false; vcfLast = @{ ok = $false; at = (Now); msg = "USB로 $name 를 다 보내지 못했습니다. 선을 확인하고 다시 놓아 주세요 (모바일 폰 연락처는 그대로입니다)" } }; return }
  $mkd = Join-Path $env:TEMP ('cu_vm_' + [Guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Force -Path $mkd | Out-Null
  $mk = Join-Path $mkd '_더하기파일.txt'; [IO.File]::WriteAllText($mk, "$name`n$(Now)", (New-Object Text.UTF8Encoding($false)))
  $tf.CopyHere($mk, 4 + 16 + 512 + 1024); Start-Sleep -Seconds 2
  St @{ busy = $false; vcfLast = @{ ok = $true; at = (Now); msg = "USB로 $name 를 모바일 폰에 보냈습니다. 모바일 폰 앱 화면에 살펴본 결과가 나오면 [➕ 더하기]를 눌러 주세요 (앱이 켜져 있어야 합니다)" } }
}
# ---------- Ver0.194 (대표님 지시: 6번에 놓은 파일들은 PC에 모아 두었다가 모바일 폰이 이어지면 한꺼번에 옮겨 차례로 더하기) ----------
# 보관 폴더\6번_더할파일 에 있는 파일을 모두 USB로 모바일 폰 Download\묶인연락처풀기_PC에서\가져올파일 에 넣고(크기 확인),
# _더하기파일.txt = 첫 파일 / 보낸 시각 / auto / 나머지 파일 → 모바일 폰 앱이 차례로 살피고 저절로 더한다(기존 연락처는 그대로). 다 건너간 파일은 6번_더할파일\보낸것 으로 옮긴다.
$sendVcfAll = {
  param($SF, $finderText, $vq, $mode)
  if ($mode -ne 'check') { $mode = 'auto' }
  . ([ScriptBlock]::Create($finderText))
  function Now { return [DateTimeOffset]::Now.ToUnixTimeMilliseconds() }
  function St($o) { try { if (Test-Path $SF) { $old = Get-Content $SF -Raw -Encoding UTF8 | ConvertFrom-Json; if ($old.last -and -not $o.last) { $o.last = $old.last } } } catch { }; [IO.File]::WriteAllText($SF, ($o | ConvertTo-Json -Compress -Depth 4), [Text.Encoding]::UTF8) }
  function Sub($f, $name) {
    $it = $f.ParseName($name); if ($it) { return $it }
    try { $f.NewFolder($name) } catch { }
    for ($w = 0; $w -lt 50 -and -not $it; $w++) { Start-Sleep -Milliseconds 200; $it = $f.ParseName($name) }
    if (-not $it) { $tmp = Join-Path $env:TEMP ('cu_mk_' + [Guid]::NewGuid().ToString('N')); $tf = Join-Path $tmp $name; New-Item -ItemType Directory -Force -Path $tf | Out-Null; New-Item -ItemType File -Force -Path (Join-Path $tf '.keep') | Out-Null; $f.CopyHere($tf, 4 + 16 + 512 + 1024); for ($w = 0; $w -lt 100 -and -not $it; $w++) { Start-Sleep -Milliseconds 300; $it = $f.ParseName($name) } }
    return $it
  }
  $fs = @(Get-ChildItem -LiteralPath $vq -File | Where-Object { $_.Name -notlike '*.받는중' } | Sort-Object LastWriteTime); $n = $fs.Count
  if ($n -eq 0) { St @{ busy = $false; vcfLast = @{ ok = $true; at = (Now); msg = '보낼 파일이 없습니다' } }; return }
  $sh = New-Object -ComObject Shell.Application
  St @{ busy = $true; phase = 'vcf'; done = 0; total = $n; msg = "USB로 연락처 파일 ${n}개 보내는 중: 모바일 폰 Download 폴더를 찾는 중…" }
  $dl = FindDL $sh
  if (-not $dl) { St @{ busy = $false; vcfLast = @{ ok = $false; at = (Now); msg = '모바일 폰의 Download 폴더를 찾지 못했습니다. 모바일 폰 알림에서 [파일 전송]을 골라 주세요. 파일은 PC에 그대로 있습니다' } }; return }
  $top = Sub $dl.GetFolder '묶인연락처풀기_PC에서'; if ($top) { $top = Sub $top.GetFolder '가져올파일' }
  if (-not $top) { St @{ busy = $false; vcfLast = @{ ok = $false; at = (Now); msg = '모바일 폰에 가져올파일 폴더를 만들지 못했습니다. 파일은 PC에 그대로 있습니다' } }; return }
  $tf = $top.GetFolder; $k = 0
  foreach ($f in $fs) {
    $k++; $len = $f.Length; $it = $tf.ParseName($f.Name)
    if (-not ($it -and [int64]("0" + $it.ExtendedProperty('System.Size')) -eq $len)) {
      St @{ busy = $true; phase = 'vcf'; done = $k - 1; total = $n; cur = $f.Name; msg = "USB로 보내는 중 $k / ${n}: $($f.Name) ($([math]::Round($len/1MB,1))MB)" }
      $tf.CopyHere($f.FullName, 4 + 16 + 512 + 1024)
      $ok = $false; for ($w = 0; $w -lt 900; $w++) { Start-Sleep -Milliseconds 200; $it = $tf.ParseName($f.Name); if ($it -and [int64]("0" + $it.ExtendedProperty('System.Size')) -eq $len) { $ok = $true; break } }
      if (-not $ok) { St @{ busy = $false; vcfLast = @{ ok = $false; at = (Now); msg = "USB가 끊겨 $($f.Name) 를 다 보내지 못했습니다. 파일은 PC에 그대로 있고, 다시 이어지면 저절로 이어서 보냅니다" } }; return }
    }
  }
  $mkd = Join-Path $env:TEMP ('cu_vm_' + [Guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Force -Path $mkd | Out-Null
  $mk = Join-Path $mkd '_더하기파일.txt'; $rest = @($fs | Select-Object -Skip 1 | ForEach-Object { $_.Name })
  [IO.File]::WriteAllText($mk, "$($fs[0].Name)`n$(Now)`n$mode" + $(if ($rest.Count) { "`n" + ($rest -join "`n") } else { '' }), (New-Object Text.UTF8Encoding($false)))
  $tf.CopyHere($mk, 4 + 16 + 512 + 1024); Start-Sleep -Seconds 2
  $sent = Join-Path $vq '보낸것'; New-Item -ItemType Directory -Force -Path $sent | Out-Null
  foreach ($f in $fs) { try { Move-Item -LiteralPath $f.FullName -Destination (Join-Path $sent $f.Name) -Force } catch { } }
  if ($mode -eq 'check') { St @{ busy = $false; vcfLast = @{ ok = $true; batch = $true; at = (Now); msg = "USB로 연락처 파일 ${n}개를 모바일 폰에 옮겼습니다. 모바일 폰 앱이 차례로 살펴보고(넣지 않음) 파일마다 숫자를 화면에 보여 줍니다" } }; return }
  St @{ busy = $false; vcfLast = @{ ok = $true; batch = $true; at = (Now); msg = "USB로 연락처 파일 ${n}개를 모바일 폰에 옮겼습니다. 모바일 폰 앱이 차례로 살피고 저절로 더합니다 (앱이 켜져 있어야 합니다. 꺼져 있었으면 켜는 대로 시작합니다). 기존 연락처는 그대로입니다" } }
}
# ---------- Ver0.116: PC판 창이 닫혀 있어도(윈도우 시작 때 저절로 켜짐) 도우미가 직접 와이파이로 모바일 폰 백업을 받는다 ----------
# 모바일 폰 주소·열쇠·보관 폴더는 PC판 창이 /wifiset 으로 알려 준 것(wifi.json)을 쓴다. 바뀐 것만 받는다(크기 + SHA-256 지문값, 사진은 이름의 지문값).
# 받은 바이트는 지문값을 확인한 뒤에만 제자리에 놓는다. PC판 창이 열려 있으면(2분 안에 물었으면) 창이 받으므로 도우미는 쉰다.
$wf = Join-Path $D 'wifi.json'; $wsf = Join-Path $D 'wifi_status.json'; $wjob = $null; $wLast = [DateTime]::MinValue
$wsync = {
  param($cfgText, $SF, $finderText)
  try { . ([ScriptBlock]::Create($finderText)) } catch { }
  $ErrorActionPreference = 'SilentlyContinue'
  function St($o) { [IO.File]::WriteAllText($SF, ($o | ConvertTo-Json -Compress -Depth 4), [Text.Encoding]::UTF8) }
  function Now { return [DateTimeOffset]::Now.ToUnixTimeMilliseconds() }
  $cfg = $cfgText | ConvertFrom-Json; $tok = $cfg.tok; $root = $cfg.root
  if (-not $tok -or -not $root -or -not (Test-Path -LiteralPath $root)) { St @{ busy = $false; last = @{ ok = $false; at = (Now); msg = '보관 폴더나 짝 맺은 열쇠가 없어 쉽니다 (PC판 창을 한 번 열어 주세요)' } }; return }
  $hc = New-Object Net.Http.HttpClient; $hc.Timeout = [TimeSpan]::FromSeconds(4)
  function Hello($a) { try { $j = $hc.GetStringAsync("http://$a/hello?t=$tok").Result | ConvertFrom-Json; if ($j.app -eq 'contact-unlink' -and $j.known) { return $j } } catch { }; return $null }
  $addr = $cfg.addr; $h = $null; if ($addr) { $h = Hello $addr }
  if (-not $h) { # 주소가 바뀌었으면 같은 공유기 안에서 다시 찾는다
    $hc2 = New-Object Net.Http.HttpClient; $hc2.Timeout = [TimeSpan]::FromMilliseconds(1500)
    $pre = @(Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | ForEach-Object { ($_.IPAddress -split '\.')[0..2] -join '.' }) | Select-Object -Unique
    foreach ($p in $pre) { $ts = @{}; for ($i = 1; $i -lt 255; $i++) { $ts["$p.$($i):8765"] = $hc2.GetStringAsync("http://$p.$($i):8765/hello?t=$tok") }
      try { [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($ts.Values), 3000) | Out-Null } catch { }
      foreach ($k in $ts.Keys) { $tk = $ts[$k]; if ($tk.Status -eq 'RanToCompletion') { try { $j = $tk.Result | ConvertFrom-Json; if ($j.app -eq 'contact-unlink' -and $j.known) { $addr = $k; $h = $j; break } } catch { } } }
      if ($h) { break } }
  }
  if (-not $h) { St @{ busy = $false; seen = $false; last = @{ ok = $false; at = (Now); msg = '모바일 폰을 찾지 못했습니다 (같은 와이파이, 모바일 폰 앱이 켜져 있어야 합니다)' } }; return }
  $hc.Timeout = [TimeSpan]::FromMinutes(10)
  St @{ busy = $true; addr = $addr; phone = $h.name; done = 0; total = 0; msg = '모바일 폰이 파일 목록과 지문값을 만드는 중…' }
  $list = $hc.GetStringAsync("http://$addr/list?t=$tok").Result | ConvertFrom-Json
  $B = Join-Path $root '묶인연락처풀기'; New-Item -ItemType Directory -Force -Path (Join-Path $B '사진원본') | Out-Null
  try { $null = Tidy $B } catch { }   # Ver0.177
  $wren = @{}; try { $rf0 = Join-Path $B '.이름바꾸기.txt'; if (Test-Path -LiteralPath $rf0) { foreach ($x in [IO.File]::ReadAllLines($rf0, [Text.Encoding]::UTF8)) { $a = $x.Split("`t"); if ($a.Count -ge 2 -and $a[0] -and $a[1]) { $wren[$a[0]] = $a[1] } } } } catch { }   # Ver0.181
  $need = @(); $n = 0; $seenP = @{}
  foreach ($f in $list) { if ($seenP[$f.p]) { continue }; $seenP[$f.p] = 1; $n++
    $lp = Join-Path $B ($f.p -replace '/', '\'); $ok = $false
    if (-not (Test-Path -LiteralPath $lp) -and $f.p -notmatch '/' -and $wren.ContainsKey($f.p)) { $lp = Join-Path $B $wren[$f.p] }   # Ver0.181: 오래된백업으로 옮겼거나 이름을 붙인 백업
    if (Test-Path -LiteralPath $lp) { $fi = Get-Item -LiteralPath $lp; if ($fi.Length -eq [int64]$f.size) { $nm = [IO.Path]::GetFileName($lp); if ($nm.Length -ge 64 -and $nm.Substring(0, 64) -match '^[0-9a-f]{64}$') { $ok = $nm.Substring(0, 64) -eq $f.sha } else { $ok = (Get-FileHash -LiteralPath $lp -Algorithm SHA256).Hash.ToLower() -eq $f.sha } } }
    if (-not $ok) { $need += $f }
    if ($n % 500 -eq 0) { St @{ busy = $true; addr = $addr; phone = $h.name; done = 0; total = $list.Count; msg = "PC에 이미 있는 것 확인 중 $n / $($list.Count)" } } }
  $done = 0; $bad = 0; $bytes = 0; $t0 = [DateTime]::Now; $sha = [Security.Cryptography.SHA256]::Create()
  foreach ($f in $need) {
    $lp = Join-Path $B ($f.p -replace '/', '\'); $tmp = "$lp.받는중"
    try {
      $buf = $hc.GetByteArrayAsync("http://$addr/file?t=$tok&p=" + [Uri]::EscapeDataString($f.p)).Result
      $hs = -join ($sha.ComputeHash($buf) | ForEach-Object { $_.ToString('x2') })
      if ($buf.Length -ne [int64]$f.size -or $hs -ne $f.sha) { throw '받은 바이트가 모바일 폰 원본과 다릅니다' }
      [IO.File]::WriteAllBytes($tmp, $buf); Move-Item -LiteralPath $tmp -Destination $lp -Force; $bytes += $buf.Length
    } catch { $bad++; Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    $done++
    if ($done % 20 -eq 0 -or $done -eq $need.Count) { $sec = ([DateTime]::Now - $t0).TotalSeconds; St @{ busy = $true; addr = $addr; phone = $h.name; done = $done; total = $need.Count; msg = "받는 중 $done / $($need.Count) ($([math]::Round($bytes/1MB,1))MB, 초당 $([math]::Round($bytes/1MB/[math]::Max($sec,0.1),1))MB)" + $(if ($bad) { " · 문제 ${bad}개" } else { '' }) } }
  }
  if ($bad -eq 0) { try { $hc.GetStringAsync("http://$addr/done?t=$tok&n=$($need.Count)").Result | Out-Null } catch { } }
  St @{ busy = $false; addr = $addr; phone = $h.name; last = @{ ok = ($bad -eq 0); at = (Now); files = $list.Count; got = $need.Count; bad = $bad; msg = "PC판 창 없이 저절로 받음: 전체 $($n)개 중 새로 생기거나 바뀐 것 $($need.Count)개" + $(if ($bad) { ", 문제 ${bad}개 (다음 번에 다시 받습니다)" } else { ', 모두 지문값 확인' }) } }
}
function WifiTick {
  if ($script:wjob -and $script:wjob.State -eq 'Running') { return }
  if ($script:wPause) { return }   # Ver0.179: 멈춤을 누른 뒤에는 와이파이도 저절로 받지 않는다 (작업 표시줄 메뉴 [지금 와이파이로 백업 받기]나 PC판 [모바일 폰에서 받기]로 다시)
  if ((([DateTime]::Now - $script:seen).TotalMinutes -lt 2) -and (([DateTime]::Now - $script:helpAt).TotalMinutes -ge 1)) { return }       # PC판 창이 열려 있으면 창이 받는다 (Ver0.189: 창이 허락이 없어 맡기면 창이 열려 있어도 도우미가 받는다)
  if (-not (Test-Path $wf)) { return }
  $want = $false; try { $c = Get-Content $wf -Raw -Encoding UTF8 | ConvertFrom-Json; if ($c.addr -and $c.tok) { $j = Invoke-RestMethod -Uri "http://$($c.addr)/hello?t=$($c.tok)" -TimeoutSec 2; $want = [bool]$j.want } } catch { }
  if ($want -or ([DateTime]::Now - $script:wLast).TotalMinutes -ge 30) {
    $script:wLast = [DateTime]::Now
    if ($script:wjob) { Remove-Job $script:wjob -Force -ErrorAction SilentlyContinue }
    $script:wjob = Start-Job -ScriptBlock $wsync -ArgumentList (Get-Content $wf -Raw -Encoding UTF8), $wsf, $finder.ToString()
  }
}
$wTick = [DateTime]::MinValue
$helpAt = [DateTime]::MinValue   # Ver0.189: PC판 창이 보관 폴더 허락이 없어 도우미에게 받기를 맡긴 마지막 시각
# Ver0.183: 날짜 폴더마다 그 백업이 쓰는 사진 원본을 뒤에서 채운다 (예전에는 USB 받기 뒤에만 채워서, 창이 정리한 날짜 폴더에는 사진원본이 빠져 있었음)
$fillJob = $null; $fillAt = [DateTime]::MinValue; $fillWant = $true
function FillStart {
  if ($script:fillJob -and $script:fillJob.State -eq 'Running') { return }
  if (($script:job -and $script:job.State -eq 'Running') -or ($script:wjob -and $script:wjob.State -eq 'Running')) { return }   # 백업을 받는 중이면 끝난 뒤에
  if ($script:fillJob) { try { Remove-Job $script:fillJob -Force } catch { } }
  $roots = @((JP (Target) '묶인연락처풀기')); try { $wc = Get-Content $wf -Raw -Encoding UTF8 | ConvertFrom-Json; if ($wc.root -and $wc.root -ne (Target)) { $roots += (JP $wc.root '묶인연락처풀기') } } catch { }
  $script:fillJob = Start-Job -ScriptBlock { param($fs, $roots) . ([ScriptBlock]::Create($fs)); foreach ($B in $roots) { if (-not [IO.Directory]::Exists($B)) { continue }; foreach ($dd in @([IO.Directory]::GetDirectories($B))) { if ([IO.Path]::GetFileName($dd) -match '^\d{4}년 .*연락처 백업$') { try { $null = FillPh $B $dd } catch { } } } } } -ArgumentList $finder.ToString(), $roots
  $script:fillWant = $false; $script:fillAt = [DateTime]::Now
}
$lastFound = $false; $vqAt = [DateTime]::MinValue; $backAfter = $false; $jobCopy = $false; $lastR = $null; $lastDv = $null   # Ver0.208/0.209
$uTick = [DateTime]::MinValue; $pTick = [DateTime]::MinValue; $uWas = $false   # Ver0.166: 처음 켤 때 이미 꽂혀 있어도 창 없이 뒤에서 받는다 (창은 열지 않음)
function DevOf($r) {   # Ver0.122: 모바일 폰 앱이 적어 둔 _기기번호.txt (같은 기종이라도 기계마다 번호가 다름)
  try { $di = $null; foreach ($y in $r.cu.GetFolder.Items()) { if ($y.Name -eq '_기기번호.txt' -or $y.Name -eq '_기기번호') { $di = $y; break } }
        if ($di) { $key = "$($r.phone)|$($di.ModifyDate)|$($di.Size)"; if ($script:devKey -ne $key) { $tmpD = Join-Path $D 'devtmp'; Remove-Item $tmpD -Recurse -Force; New-Item -ItemType Directory -Force -Path $tmpD | Out-Null
            $sh.NameSpace($tmpD).CopyHere($di, 0x614); $tf2 = Join-Path $tmpD '_기기번호.txt'; for ($i = 0; $i -lt 30 -and -not (Test-Path $tf2); $i++) { Start-Sleep -Milliseconds 100 }; Start-Sleep -Milliseconds 200
            if (Test-Path $tf2) { $ln = @((Get-Content $tf2 -Raw -Encoding UTF8) -split "`n"); $script:devVal = @($ln[0].Trim(), $(if ($ln.Count -gt 1) { $ln[1].Trim() } else { '' })); $script:devKey = $key } }
          if ($script:devKey -eq $key) { return @($script:devVal[0], $script:devVal[1]) } } } catch { }
  return @('', '')
}
# ---------- Ver0.166 (대표님 지시): PC판 창을 열지 않아도, USB를 꽂으면 도우미가 뒤에서 바뀐 것만 저절로 받는다 ----------
# 보관 위치를 한 번이라도 정했으면(usb_target.txt) 창을 열지 않고 바로 받는다. 처음이면 예전처럼 창을 연다.
# 다른 기계(기기 번호가 대표님 모바일 폰과 다름)면 받지 않는다. 끊기면 꽂혀 있는 동안 45초 뒤 저절로 이어서(이번 연결에서 6번까지).
$aoff = Join-Path $D 'usb_auto_off.txt'; $devsF = Join-Path $D 'usb_devs.txt'
$resAt = [DateTime]::MinValue; $resHold = $false; $autoN = 0; $autoAt = [DateTime]::MinValue; $autoOk = $false; $uiOpened = $false; $plugAt = [DateTime]::Now
$helpStart = [DateTime]::Now
# 진행 창이 떠도 지금 쓰는 창(탐색기 등)에서 손을 빼앗지 않게: 눌러야만 앞으로 오는 창
try { Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition 'namespace CU { public class NAForm : System.Windows.Forms.Form { protected override bool ShowWithoutActivation { get { return true; } } protected override System.Windows.Forms.CreateParams CreateParams { get { System.Windows.Forms.CreateParams p = base.CreateParams; p.ExStyle |= 0x08 | 0x80; return p; } } } }' } catch { }
# ---------- Ver0.168 (대표님 지시): 이번 백업 파일에 이름(이슈 메모) 붙이기 ----------
# 백업 파일 3개(.json, _글자만.vcf, _확인결과.txt)를 "원래이름_붙인이름"으로 PC에서만 바꾼다. 모바일 폰 파일은 그대로.
# 원래 이름 → 바꾼 이름을 .이름바꾸기.txt 에 적어 두어, 다음 USB·와이파이 백업이 같은 파일을 다시 받지 않게 한다.
$pendLabel = ''; $labBase = ''; $labNow = ''
function CleanLabel($l) { $x = ("$l" -replace '[\\/:*?"<>|\r\n\t]', ' ').Trim(); if ($x.Length -gt 40) { $x = $x.Substring(0, 40) }; return $x }
function ApplyLabel($label) {
  $label = CleanLabel $label; if (-not $label) { return '' }
  $dst = Join-Path (Target) '묶인연락처풀기'; if (-not (Test-Path -LiteralPath $dst)) { return '' }
  $mapF = Join-Path $dst '.이름바꾸기.txt'; $map = [ordered]@{}
  if (Test-Path -LiteralPath $mapF) { foreach ($x in [IO.File]::ReadAllLines($mapF, [Text.Encoding]::UTF8)) { $a = $x.Split("`t"); if ($a.Count -ge 2) { $map[$a[0]] = $a[1] } } }
  $orig = $script:labBase
  if (-not $orig) { $best = ''; $bt = ''
    foreach ($fi in ([IO.DirectoryInfo]$dst).EnumerateFiles('연락처백업_*.json')) { $m = [regex]::Match($fi.Name, '^(연락처백업_.*_(\d{8}_\d{6}))\.json$'); if ($m.Success -and $m.Groups[2].Value -gt $bt) { $bt = $m.Groups[2].Value; $best = $m.Groups[1].Value } }
    $orig = $best }
  if (-not $orig) { return '' }
  $cur = $orig; if ($map.Contains("$orig.json")) { $cur = $map["$orig.json"] -replace '\.json$', '' }
  $new = $orig + '_' + $label
  foreach ($suf in @('.json', '_글자만.vcf', '_확인결과.txt')) {
    $from = Join-Path $dst ($cur + $suf); $to = Join-Path $dst ($new + $suf)
    if ((Test-Path -LiteralPath $from) -and $from -ne $to) { try { Move-Item -LiteralPath $from -Destination $to -Force; $map[$orig + $suf] = $new + $suf } catch { } }
    elseif (Test-Path -LiteralPath $to) { $map[$orig + $suf] = $new + $suf }
  }
  $sb = New-Object Text.StringBuilder; foreach ($k in $map.Keys) { [void]$sb.Append($k).Append("`t").Append($map[$k]).Append("`n") }
  WTxt $mapF $sb.ToString() (New-Object Text.UTF8Encoding($false))
  $script:labBase = $orig; $script:labNow = $new; $script:pendLabel = ''
  $ni.ShowBalloonTip(4000, '묶인 연락처 풀기 PC', "백업 파일 이름을 바꿨습니다: $new", 'Info')
  return $new
}
function SetLabel($label) {   # 받는 중이면 끝난 뒤에, 아니면 바로 바꾼다
  $label = CleanLabel $label; if (-not $label) { return }
  if ($script:job -and $script:job.State -eq 'Running') { $script:pendLabel = $label } else { [void](ApplyLabel $label) }
}
function AskLabel {
  Add-Type -AssemblyName Microsoft.VisualBasic
  return [Microsoft.VisualBasic.Interaction]::InputBox("이번 백업 파일에 붙일 이름(이슈 메모)을 적어 주세요.`n예: 김사장 번호 바뀜`n`n비워 두면 이름 없이 그대로 둡니다. 모바일 폰 파일은 바뀌지 않고 PC에 받은 백업 파일 이름만 바뀝니다.", '묶인 연락처 풀기 PC · 백업 이름 붙이기', '')
}
function StartCopy($label) {
  $script:userStop = $false   # Ver0.179: 손으로 시작하면 멈춤을 푼다
  $T = Target; New-Item -ItemType Directory -Force -Path $T | Out-Null
  Remove-Item (Join-Path $T '.stop') -Force -ErrorAction SilentlyContinue; Remove-Item $sf -Force -ErrorAction SilentlyContinue
  $script:job = Start-Job -ScriptBlock $copy -ArgumentList $T, $sf, $finder.ToString(); $script:jobCopy = $true
  $script:autoN = [math]::Max(1, $script:autoN + 1); $script:autoAt = [DateTime]::Now; $script:pfHide = $false; $script:cdAt = $null
  $l = CleanLabel $label; if ($l) { $script:pendLabel = $l }
}
$cdAt = $null; $cdStop = $false
function MyDevs { if (Test-Path $devsF) { return @(Get-Content $devsF -Encoding UTF8 | Where-Object { $_ }) }; return @() }
# Ver0.209 (점검: WPD 모바일 폰이 오류 상태면 USB 살피기가 멈추고 도우미 전체가 대답하지 않다가 꺼짐):
# 모바일 폰(USB) 살피기는 도우미와 따로 도는 작은 일꾼이 4초마다 하고 결과만 파일(usb_poll.json)에 적는다. 도우미는 그 파일만 읽어 절대 멈추지 않는다.
# 일꾼이 45초 넘게 아무것도 적지 못하면(모바일 폰이 대답하지 않음) 도우미가 일꾼을 끝내고 새로 켠다.
$pollF = Join-Path $D 'usb_poll.json'; $pollBusyF = Join-Path $D 'usb_poll_busy'; $pollJob = $null; $pollHung = 0; $pollHungAt = [DateTime]::MinValue
$pollSb = {
  param($PF, $BF, $finderText, $DD)
  . ([ScriptBlock]::Create($finderText))
  $sh = New-Object -ComObject Shell.Application; $devKey = ''; $devVal = @('', '')
  function W($o) { try { [IO.File]::WriteAllText($PF, ($o | ConvertTo-Json -Compress), [Text.Encoding]::UTF8) } catch { } }
  while ($true) {
    $o = @{ at = [DateTimeOffset]::Now.ToUnixTimeMilliseconds(); has = $false; phone = ''; mtp = $false; found = $false; dev = ''; devModel = ''; stage = 'devs' }
    try { foreach ($d0 in $sh.NameSpace(17).Items()) { if ($d0.IsFolder -and "$($d0.Path)" -match 'usb#|wpdbusenum|\\\\\?\\') { $o.has = $true; $o.phone = $d0.Name; break } } } catch { }
    W $o
    if ($o.has -and -not (Test-Path $BF)) {   # 도우미가 USB로 일하는 중이면 모바일 폰 폴더는 훑지 않는다(받는 속도를 빼앗지 않게)
      try { $r = FindCU $sh; $o.mtp = [bool]$r.mtp; $o.found = [bool]$r.cu
        if ($r.cu) { $di = $null; foreach ($y in $r.cu.GetFolder.Items()) { if ($y.Name -eq '_기기번호.txt' -or $y.Name -eq '_기기번호') { $di = $y; break } }
          if ($di) { $key = "$($r.phone)|$($di.ModifyDate)|$($di.Size)"; if ($devKey -ne $key) { $tmpD = Join-Path $DD 'devtmp'; Remove-Item $tmpD -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force -Path $tmpD | Out-Null
              $sh.NameSpace($tmpD).CopyHere($di, 0x614); $tf2 = Join-Path $tmpD '_기기번호.txt'; for ($i = 0; $i -lt 30 -and -not (Test-Path $tf2); $i++) { Start-Sleep -Milliseconds 100 }; Start-Sleep -Milliseconds 200
              if (Test-Path $tf2) { $ln = @((Get-Content $tf2 -Raw -Encoding UTF8) -split "`n"); $devVal = @($ln[0].Trim(), $(if ($ln.Count -gt 1) { $ln[1].Trim() } else { '' })); $devKey = $key } }
            if ($devKey -eq $key) { $o.dev = $devVal[0]; $o.devModel = $devVal[1] } } } } catch { }
      $o.stage = 'full'
    } elseif ($o.has) { $o.stage = 'busy' }
    $o.at = [DateTimeOffset]::Now.ToUnixTimeMilliseconds(); W $o
    Start-Sleep -Seconds 4
  }
}
$pollLast = $null
function PollGet { try { if (Test-Path $pollF) { $script:pollLast = Get-Content $pollF -Raw -Encoding UTF8 | ConvertFrom-Json } } catch { }; return $script:pollLast }
function PollTick {
  try { if ($script:job -and $script:job.State -eq 'Running') { if (-not (Test-Path $pollBusyF)) { [IO.File]::WriteAllText($pollBusyF, '1') } } elseif (Test-Path $pollBusyF) { Remove-Item $pollBusyF -Force } } catch { }
  $age = 999; try { if (Test-Path $pollF) { $age = ([DateTime]::Now - (Get-Item $pollF).LastWriteTime).TotalSeconds } } catch { }
  $alive = $script:pollJob -and $script:pollJob.State -eq 'Running'
  if ($alive -and $age -lt 45) { return }
  if ($alive) { $script:pollHung++; $script:pollHungAt = [DateTime]::Now; try { Stop-Job $script:pollJob; Remove-Job $script:pollJob -Force } catch { }   # 모바일 폰이 대답하지 않아 일꾼이 멈춤 → 끝내고 새로
    try { $ni.ShowBalloonTip(5000, '묶인 연락처 풀기 PC', '모바일 폰이 USB로 대답하지 않습니다(멈춤). 다시 이어서 살핍니다. 오래 가면 USB 선을 뽑았다 꽂아 주세요', 'Warning') } catch { } }
  elseif ($script:pollJob) { try { Remove-Job $script:pollJob -Force } catch { } }
  try { Remove-Item $pollF -Force -ErrorAction SilentlyContinue } catch { }
  $script:pollJob = Start-Job -ScriptBlock $pollSb -ArgumentList $pollF, $pollBusyF, $finder.ToString(), $D
}
# 도우미가 쓰는 모바일 폰 상태 (FindCU 와 같은 모양, cu 는 찾았는지만)
function PollR { $p = PollGet; $fresh = $p -and ([DateTimeOffset]::Now.ToUnixTimeMilliseconds() - [int64]$p.at) -lt 45000; if (-not $fresh) { return @{ phone = ''; mtp = $false; cu = $null; has = $false } }
  return @{ phone = "$($p.phone)"; mtp = [bool]$p.mtp; cu = $(if ($p.found) { $true } else { $null }); has = [bool]$p.has } }
function PollDv { $p = PollGet; if ($p -and $p.dev) { return @("$($p.dev)", "$($p.devModel)") }; return @('', '') }
function DevName { try { foreach ($d0 in $script:sh.NameSpace(17).Items()) { if ($d0.IsFolder -and "$($d0.Path)" -match 'usb#|wpdbusenum|\\\\\?\\') { return $d0.Name } } } catch { }; return '' }
# Ver0.208 (대표님: 3번 빠른 백업이 1/450에서 10분 넘게 멈춤): 파일 하나를 받다가 2분 넘게 아무 소식이 없으면 그 파일을 적어 두고 끝낸 뒤 다시 시작한다. 다음에는 그 파일을 건너뛴다
function Watch {
  if (-not ($script:job -and $script:job.State -eq 'Running' -and $script:jobCopy -and (Test-Path $sf))) { return }
  $age = ([DateTime]::Now - (Get-Item $sf).LastWriteTime).TotalSeconds; if ($age -lt 120) { return }
  $cur = ''; try { $cur = "$((Get-Content $sf -Raw -Encoding UTF8 | ConvertFrom-Json).cur)" } catch { }
  if (-not $cur) { return }   # 파일을 받는 중이 아니면(큰 폴더 목록 읽기 등) 예전처럼 10분까지 기다린다
  try { Stop-Job $script:job; Remove-Job $script:job -Force } catch { }; $script:job = $null; $script:jobCopy = $false
  try { Add-Content -LiteralPath (Join-Path (Target) '.건너뛸파일.txt') -Value $cur -Encoding UTF8 } catch { }
  try { [IO.File]::WriteAllText($sf, (@{ busy = $false; last = @{ ok = $false; at = [DateTimeOffset]::Now.ToUnixTimeMilliseconds(); msg = "USB로 $cur 를 받다가 2분 넘게 멈춰, 그 파일은 건너뛰고 45초 뒤 다시 시작합니다" } } | ConvertTo-Json -Compress -Depth 4), [Text.Encoding]::UTF8) } catch { }
  $script:autoN = 1; $script:autoOk = $false; $script:autoAt = [DateTime]::Now
  try { $ni.ShowBalloonTip(5000, '묶인 연락처 풀기 PC', "USB 백업이 $cur 에서 2분 넘게 멈춰, 그 파일만 건너뛰고 다시 시작합니다", 'Info') } catch { }
}
# Ver0.209 (대표님: 6번 파란 칸에 놓으면 저절로): 6번에 받아 둔 파일이 있고 모바일 폰이 USB로 보이면 빠른 백업보다 먼저 보낸다. 다 보내면 백업을 다시 이어서 한다
function VqAuto {
  if ($script:userStop -or ([DateTime]::Now - $script:vqAt).TotalSeconds -lt 60) { return $false }
  $vqd = Join-Path (Target) '6번_더할파일'; if (-not (Test-Path -LiteralPath $vqd)) { return $false }
  if (-not @(Get-ChildItem -LiteralPath $vqd -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*.받는중' }).Count) { return $false }
  $r0 = PollR; if (-not $r0.cu) { if (-not ($script:job -and $script:job.State -eq 'Running' -and $script:lastFound)) { return $false } }   # 일하는 중에는 일꾼이 폴더를 훑지 않으므로 지난번 결과를 쓴다
  $dv = PollDv; $mine = @(MyDevs); if ($dv[0] -and $mine.Count -and -not ($mine -contains $dv[0])) { return $false }
  $script:vqAt = [DateTime]::Now
  if ($script:job -and $script:job.State -eq 'Running') { if (-not $script:jobCopy) { return $false }; try { Stop-Job $script:job; Remove-Job $script:job -Force } catch { }; $script:backAfter = $true }   # 명령 먼저: 빠른 백업은 잠깐 미룬다
  Remove-Item $sf -Force -ErrorAction SilentlyContinue
  $script:job = Start-Job -Name 'cuvq' -ScriptBlock $sendVcfAll -ArgumentList $sf, $finder.ToString(), $vqd, 'auto'; $script:jobCopy = $false; $script:backAfter = $true
  try { $ni.ShowBalloonTip(5000, '묶인 연락처 풀기 PC', '6번에 받아 둔 연락처 파일을 USB로 모바일 폰에 보냅니다. 모바일 폰 앱이 차례로 더합니다', 'Info') } catch { }
  return $true
}
function AutoUsb {
  try { if (VqAuto) { return } } catch { }
  if ($script:job -and $script:job.State -eq 'Running') { return }
  # Ver0.193: 5번 되살리기를 보내다 USB가 끊겼거나 PC·모바일 폰이 꺼졌다 켜졌으면, 다시 이어지자마자 남은 것만 이어서 보낸다 (멈춤 단추를 눌렀으면 하지 않음)
  $resF = Join-Path $env:LOCALAPPDATA 'ContactUnlinkPC\보내기이어하기.json'
  if ((Test-Path $resF) -and -not $script:userStop -and -not $script:resHold) {
    if (([DateTime]::Now - $script:resAt).TotalSeconds -lt 30) { return }
    $r0 = PollR; if (-not $r0.phone) { return }
    $script:resAt = [DateTime]::Now; $T = Target; Remove-Item (Join-Path $T '.stop') -Force -ErrorAction SilentlyContinue
    $body = [IO.File]::ReadAllText($resF, [Text.Encoding]::UTF8)
    $script:job = Start-Job -ScriptBlock $send -ArgumentList $T, $sf, $finder.ToString(), $body; $script:jobCopy = $false; $script:autoN = 6
    try { $ni.ShowBalloonTip(5000, '묶인 연락처 풀기 PC', '5번 되살리기를 멈춘 곳부터 이어서 모바일 폰으로 보냅니다', 'Info') } catch { }
    return
  }
  # Ver0.179 (대표님: 멈춤을 누르면 저절로 다시 시작하지 말 것): 멈춤을 누른 뒤에는 USB를 뽑거나 [바로 시작]·[지금 바로 시작]을 누를 때까지 쉰다
  if ($script:userStop) { $r0 = $null; try { $r0 = PollR } catch { }; if (-not ($r0 -and $r0.cu)) { $script:userStop = $false; $script:autoN = 0; $script:autoOk = $false; $script:cdAt = $null; $script:cdStop = $false }; return }
  if ($script:job -and $script:autoN -gt 0 -and (Test-Path $sf)) { try { $st0 = Get-Content $sf -Raw -Encoding UTF8 | ConvertFrom-Json; if ($st0.last -and $st0.last.ok) { if (-not $script:autoOk) { $script:autoOk = $true; $dv0 = $script:autoDev; if ($dv0 -and -not ((MyDevs) -contains $dv0)) { Add-Content -Path $devsF -Value $dv0 -Encoding UTF8 } } } } catch { } }
  if ($script:autoOk -or $script:autoN -ge 6 -or (Test-Path $aoff)) { return }
  if (([DateTime]::Now - $script:autoAt).TotalSeconds -lt $(if ($script:autoN) { 45 } else { 0 })) { return }
  if (([DateTime]::Now - $script:seen).TotalSeconds -lt 20 -and $script:autoN -eq 0) { $script:cdAt = $null; return }   # PC판 창이 열려 있으면 창이 10, 9, … 1을 보여 주고 시작한다
  $r = PollR; if (-not $r.cu) { return }
  if (-not (Test-Path $tf)) { if (-not $script:uiOpened -and ([DateTime]::Now - $script:helpStart).TotalSeconds -gt 30) { $script:uiOpened = $true; $ni.ShowBalloonTip(5000, '묶인 연락처 풀기 PC', 'USB로 모바일 폰이 꽂혔습니다. 처음 한 번만 PC 보관 위치를 정하도록 PC판 창을 엽니다', 'Info'); & $openUi }; return }
  $dv = PollDv; $mine = @(MyDevs)
  if ($dv[0] -and $mine.Count -and -not ($mine -contains $dv[0])) { if (-not $script:uiOpened) { $script:uiOpened = $true; $ni.ShowBalloonTip(6000, '묶인 연락처 풀기 PC', "다른 기계의 모바일 폰이라 저절로 받지 않습니다 ($($dv[1]))", 'Warning') }; return }
  $script:autoDev = $dv[0]
  if ($script:autoN -eq 0) {   # Ver0.168: 처음에는 작은 창에 10, 9, … 1을 보여 준 뒤 시작 (그 사이 [지금 바로 시작 (수동)]으로 이름을 붙여 시작할 수 있음)
    if ($script:cdStop) { return }
    if (-not $script:cdAt) { $script:cdAt = [DateTime]::Now; $script:pfHide = $false; return }
    if (([DateTime]::Now - $script:cdAt).TotalSeconds -lt 10) { return }
  }
  if ($script:autoN -eq 0) { try { SelfUpd $true } catch { } }   # Ver0.170: 꽂을 때마다 먼저 새 판 확인(3분에 한 번). 새 판이면 바꿔 다시 켠 뒤 그 새 판이 백업한다
  StartCopy ''
  $ni.ShowBalloonTip(5000, '묶인 연락처 풀기 PC', $(if ($script:autoN -gt 1) { '모바일 폰 대답이 늦어 멈췄던 백업을 이어서 받습니다 (창은 열지 않습니다)' } else { 'USB 모바일 폰: 바뀐 연락처 백업만 뒤에서 받습니다. 사진·동영상을 복사하시면 그동안 쉬어 속도를 빼앗지 않습니다' }), 'Info')
}
# 작은 진행 창 (오른쪽 아래, 다른 창을 가리지 않게 누르기 전에는 앞으로 나오지 않음): 지금 하는 일 · 막대 · %
$pf = $null; $pfHide = $false; $pfEnd = [DateTime]::MinValue
function PForm {
  if ($script:pf -and -not $script:pf.IsDisposed) { return }
  $f = $null; try { $f = New-Object CU.NAForm } catch { }; if (-not $f) { $f = New-Object System.Windows.Forms.Form; $f.TopMost = $true }
  $f.Text = '묶인 연락처 풀기 PC · USB 백업'; $f.FormBorderStyle = 'FixedToolWindow'; $f.ShowInTaskbar = $false
  $f.StartPosition = 'Manual'; $f.ClientSize = New-Object System.Drawing.Size(600, 160); $wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea; $f.Location = New-Object System.Drawing.Point(($wa.Right - 606), ($wa.Bottom - 180))
  $fn = New-Object System.Drawing.Font('Malgun Gothic', 9.5)
  $lb = New-Object System.Windows.Forms.Label; $lb.Font = $fn; $lb.SetBounds(10, 8, 580, 80)
  $pb = New-Object System.Windows.Forms.ProgressBar; $pb.SetBounds(10, 92, 520, 20); $pb.Maximum = 1000
  $pc = New-Object System.Windows.Forms.Label; $pc.Font = New-Object System.Drawing.Font('Malgun Gothic', 10, [System.Drawing.FontStyle]::Bold); $pc.SetBounds(534, 92, 60, 22); $pc.TextAlign = 'MiddleRight'
  $b1 = New-Object System.Windows.Forms.Button; $b1.Text = 'PC판 창 열기'; $b1.Font = $fn; $b1.SetBounds(10, 122, 104, 30); $b1.add_Click({ & $openUi })
  $b4 = New-Object System.Windows.Forms.Button; $b4.Text = '지금 바로 시작 (수동)'; $b4.Font = $fn; $b4.SetBounds(256, 122, 160, 30)
  $b4.add_Click({ $l = AskLabel; if (-not ($script:job -and $script:job.State -eq 'Running')) { StartCopy $l } else { SetLabel $l } })   # Ver0.171: 자동이 실패해 멈춘 뒤에도 바로 시작
  # Ver0.171 (대표님 지시): 이름을 묻지 않고 바로 시작하는 단추
  $b5 = New-Object System.Windows.Forms.Button; $b5.Text = '▶ 바로 시작 (이름 그대로)'; $b5.Font = $fn; $b5.SetBounds(120, 122, 130, 30)
  $b5.add_Click({ if (-not ($script:job -and $script:job.State -eq 'Running')) { $script:cdStop = $false; StartCopy '' } })
  $b2 = New-Object System.Windows.Forms.Button; $b2.Text = '■ 멈춤'; $b2.Font = $fn; $b2.SetBounds(422, 122, 90, 30)
  $b2.add_Click({ $script:userStop = $true; if ($script:job -and $script:job.State -eq 'Running') { New-Item -ItemType File -Force -Path (Join-Path (Target) '.stop') | Out-Null } else { $script:cdStop = $true; $script:pfHide = $true; $script:pf.Hide() } })
  $b3 = New-Object System.Windows.Forms.Button; $b3.Text = '닫기'; $b3.Font = $fn; $b3.SetBounds(518, 122, 72, 30); $b3.add_Click({ $script:pfHide = $true; $script:pf.Hide() })
  # 지침 32: 설명은 마우스가 2초 머물러야 뜬다
  $tt = New-Object System.Windows.Forms.ToolTip; $tt.InitialDelay = 2000; $tt.ReshowDelay = 2000; $tt.AutoPopDelay = 30000
  $tt.SetToolTip($b1, '묶인 연락처 풀기 PC판 창을 엽니다. 거기서 3번 칸에 같은 진행이 자세히 보이고, 백업이 끝나면 그 백업으로 이름을 바꾸거나 메모를 적을 수 있습니다.')
  $tt.SetToolTip($b2, '10초 세기 중에는 이번 연결에서 저절로 시작하지 않게 막습니다. 받는 중에는 지금 받는 백업을 멈춥니다. 이미 받은 것은 PC에 그대로 남고, 다음에 USB를 꽂으면 남은 것만 이어서 받습니다. 모바일 폰 쪽 파일은 읽기만 하므로 아무것도 바뀌지 않습니다.')
  $tt.SetToolTip($b3, '이 작은 창만 닫습니다. 백업은 뒤에서 계속되고, 작업 표시줄 오른쪽 아래 아이콘에 마우스를 올리면 몇 % 했는지 보입니다.')
  $tt.SetToolTip($b4, '10초 세기 중에는: 기다리지 않고 바로 시작합니다. 먼저 이번 백업 파일에 붙일 이름(이슈 메모, 예: 김사장 번호 바뀜)을 적는 칸이 뜹니다. 받는 중이거나 끝난 뒤에는 [✎ 이름 붙이기]로 바뀌어, 이번 백업 파일 이름을 그때그때 바꿀 수 있습니다. PC에 받은 파일 이름만 바뀌고 모바일 폰 파일은 그대로입니다.')
  $tt.SetToolTip($pb, '이번 USB 백업이 얼마나 됐는지입니다. ① 바뀐 것 목록 받기 → ② PC에 이미 있는지 견주기 → ③ 바뀐 것만 받기 순서로 찹니다.')
  $tt.SetToolTip($lb, '지금 하는 일입니다. "양보 중"이면 사진·동영상 복사가 돌고 있어 그 속도를 빼앗지 않게 쉬는 중이고, 복사가 끝나면 저절로 이어서 받습니다.')
  $tt.SetToolTip($b5, '이름(이슈 메모)을 묻지 않고 지금 바로 USB 백업을 시작합니다. 백업 파일 이름은 날짜·시간 그대로입니다. 자동 시작이 실패해 멈췄을 때도 이 단추로 다시 시작합니다. 이름은 나중에 [✎ 이름 붙이기]로 붙일 수 있습니다.')
  $f.Controls.AddRange(@($lb, $pb, $pc, $b1, $b5, $b4, $b2, $b3)); $f.Tag = @{ lb = $lb; pb = $pb; pc = $pc; b2 = $b2; b4 = $b4; b5 = $b5 }
  $f.add_FormClosing({ param($s0, $e0) $e0.Cancel = $true; $script:pfHide = $true; $s0.Hide() })
  $script:pf = $f
}
function PTick {
  $run = $script:job -and $script:job.State -eq 'Running'
  $st = $null; try { if (Test-Path $sf) { $st = Get-Content $sf -Raw -Encoding UTF8 | ConvertFrom-Json } } catch { }
  if ($script:pendLabel -and -not $run -and $st -and $st.last) { try { [void](ApplyLabel $script:pendLabel) } catch { } }   # Ver0.168: 받기가 끝나면 적어 둔 이름을 붙인다
  $counting = $script:cdAt -and -not $script:cdStop -and $script:autoN -eq 0
  if ($counting -and -not $script:pfHide) {
    PForm; $g = $script:pf.Tag; $left = [math]::Max(1, 10 - [int]([DateTime]::Now - $script:cdAt).TotalSeconds)
    $g.lb.Text = "USB로 모바일 폰을 찾았습니다.`n⏱ $left 초 뒤 저절로 바뀐 것만 백업합니다. 이번 백업에 이름(이슈 메모)을 붙이려면 [지금 바로 시작 (수동)]을 누르세요."
    $g.pb.Value = 0; $g.pc.Text = "⏱ $left"; $g.b2.Enabled = $true; $g.b2.Text = '■ 멈춤'; $g.b4.Text = '지금 바로 시작 (수동)'; $g.b4.Enabled = $true; $g.b5.Enabled = $true
    if (-not $script:pf.Visible) { $script:pf.Show() }
    return
  }
  if ($run) { $script:pfEnd = [DateTime]::Now }
  $show = ($run -or ([DateTime]::Now - $script:pfEnd).TotalSeconds -lt 25) -and $script:autoN -gt 0 -and -not $script:pfHide -and ([DateTime]::Now - $script:seen).TotalSeconds -gt 10   # PC판 창이 열려 있으면 창에 보이므로 띄우지 않는다
  if (-not $show) { if ($script:pf -and $script:pf.Visible) { $script:pf.Hide() }; return }
  PForm; $g = $script:pf.Tag
  $p = 0; $tx = '준비 중…'
  if ($st) {
    $w = $null; if ($st.phase) { $w = @{ list = @(0, 10); check = @(10, 30); copy = @(30, 98); compare = @(90, 100); walk = @(0, 95) }["$($st.phase)"] }; if (-not $w) { $w = @(0, 0) }
    $sp = $(if ($st.total) { [math]::Min(1, $st.done / [math]::Max(1, $st.total)) } else { 0 }); $p = $w[0] + ($w[1] - $w[0]) * $sp
    if ($run) { $tx = "지금 하는 일: USB로 바뀐 것만 백업`n" + $st.msg } elseif ($st.last) { $p = $(if ($st.last.ok) { 100 } else { $p }); $tx = $(if ($st.last.ok) { '백업 끝: ' } else { '백업 멈춤: ' }) + $st.last.msg }
  }
  if ($script:labNow) { $tx += "`n파일 이름: $($script:labNow)" } elseif ($script:pendLabel) { $tx += "`n끝나면 붙일 이름: $($script:pendLabel)" }
  $g.lb.Text = $tx; $g.pb.Value = [int]([math]::Max(0, [math]::Min(1000, $p * 10))); $g.pc.Text = ('{0:0}%' -f $p); $g.b2.Enabled = [bool]$run; $g.b2.Text = '■ 멈춤'; $g.b4.Text = $(if ($run) { '✎ 이름 붙이기' } else { '지금 바로 시작 (수동)' }); $g.b4.Enabled = $true; $g.b5.Enabled = -not $run
  if (-not $script:pf.Visible) { $script:pf.Show() }
  $ni.Text = ('묶인 연락처 풀기 PC · USB 백업 ' + ('{0:0}%' -f $p)).Substring(0, [math]::Min(63, ('묶인 연락처 풀기 PC · USB 백업 ' + ('{0:0}%' -f $p)).Length))
}
# ---------- Ver0.166: 도우미도 스스로 새 판으로 (창을 열지 않아도). 30분마다 살피고, 받는 일이 없을 때만 바꿔 다시 켠다 ----------
$updAt = [DateTime]::Now.AddMinutes(-28)
# Ver0.170 (대표님 지시): 지금 돌고 있는 도우미의 지문값. 디스크의 도우미 파일이 (PC판 [업데이트] 등으로) 바뀌었는데 예전 판이 계속 돌면 일이 없을 때 저절로 새 판으로 다시 켠다
$myHash = ''; try { $myHash = (Get-FileHash (Join-Path $D '묶인연락처풀기_PC.bat') -Algorithm SHA256).Hash.ToLower() } catch { }
function SelfRestart {
  $bat = Join-Path $D '묶인연락처풀기_PC.bat'
  HLog '[끝] 새 판으로 바꾸려고 스스로 다시 켬'; $ni.Visible = $false; try { $L.Stop(); $L.Close() } catch { }
  # Ver0.200: 실행기를 거치지 않고 새 도우미를 바로 켠다 (실행기를 거치면 그 사이 다른 실행기가 새 도우미를 끄는 일이 있었음)
  $hc2 = "`$s=[IO.File]::ReadAllText('$bat',[Text.Encoding]::UTF8); `$m='#=='+'HELP=='; iex `$s.Substring(`$s.LastIndexOf(`$m)+`$m.Length)"
  $okS = $false; try { Start-Process -FilePath 'powershell.exe' -WindowStyle Hidden -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-Command',$hc2) -ErrorAction Stop; $okS = $true } catch { HLog ('[오류] 새 도우미를 켜지 못함: ' + "$_") }
  # Ver0.211 (점검: 0.209가 스스로 다시 켜며 끝났는데 새 도우미가 뜨지 않음): 윈도우 작업 스케줄러 지킴이도 바로 한 번 돌린다. 지킴이는 이 프로그램과 따로 떠서, 새 도우미가 대답하지 않으면 켠다
  try { schtasks.exe /Run /TN 'ContactUnlinkHelperGuard' 2>$null | Out-Null; HLog "[다시 켜기] 새 도우미 직접 켜기=$okS, 지킴이도 돌림" } catch { }
  [Environment]::Exit(0)
}
# Ver0.180 (대표님: 아이콘 그림 위에 무엇인지 글자로): 새 아이콘 파일을 받아 바탕화면·시작 메뉴 바로가기와 알림 영역 아이콘을 바꾼다 (그림은 그대로, 글자만 더함)
function IconUpd($base) {
  try {
    $ic2 = Join-Path $D 'contact-unlink-pc-180.ico'
    if (-not (Test-Path $ic2)) { $t2 = "$ic2.new"; Invoke-WebRequest -Uri ($base + 'download/pc/contact-unlink-pc-180.ico') -OutFile $t2 -UseBasicParsing -TimeoutSec 60; if ((Get-Item $t2).Length -gt 1000) { Move-Item -Force $t2 $ic2 } else { Remove-Item $t2 -Force } }
    if (-not (Test-Path $ic2)) { return }
    $w2 = New-Object -ComObject WScript.Shell; $chg = $false
    foreach ($dir in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
      $lp2 = Join-Path $dir '묶인 연락처 풀기 PC.lnk'; if (-not (Test-Path $lp2)) { continue }
      $l2 = $w2.CreateShortcut($lp2); if ($l2.IconLocation -notlike "*contact-unlink-pc-180.ico*") { $l2.IconLocation = $ic2; $l2.Save(); $chg = $true } }
    if ($chg) { try { $ni.Icon = New-Object System.Drawing.Icon $ic2 } catch { }; try { Start-Process -FilePath 'ie4uinit.exe' -ArgumentList '-show' -WindowStyle Hidden } catch { } }
  } catch { }
}
try { IconUpd 'https://raw.githubusercontent.com/ds4eqm-lgtm/contact-unlink/main/' } catch { }   # 도우미가 켜질 때 한 번
function SelfUpd($force) {
  if (([DateTime]::Now - $script:updAt).TotalMinutes -lt $(if ($force) { 3 } else { 30 })) { return }; $script:updAt = [DateTime]::Now
  # Ver0.199 (점검: 0/10에서 멈춘 백업이 30분 동안 새 판을 막음): 하는 일이 10분 넘게 아무 소식이 없으면 멈춘 것으로 보고 끝낸 뒤 새 판으로 바꾼다. 받은 것은 PC에 남고 다음에 이어서 한다
  if ($script:job -and $script:job.State -eq 'Running') { $stl = 0; try { $stl = ([DateTime]::Now - (Get-Item $sf).LastWriteTime).TotalMinutes } catch { }; if ($stl -gt 10) { try { Stop-Job $script:job; Remove-Job $script:job -Force } catch { }; $script:job = $null } }
  if (($script:job -and $script:job.State -eq 'Running') -or ($script:wjob -and $script:wjob.State -eq 'Running')) { $script:updAt = [DateTime]::Now.AddMinutes(-25); return }
  $base = 'https://raw.githubusercontent.com/ds4eqm-lgtm/contact-unlink/main/'; $html = Join-Path $D 'contact-unlink-pc.html'; $vf = Join-Path $D 'ver.txt'; $bat = Join-Path $D '묶인연락처풀기_PC.bat'
  $j = Invoke-RestMethod -Uri ($base + 'app/version.json?t=' + [DateTime]::Now.Ticks) -TimeoutSec 15
  function VN($v) { $p = "$v".Split('.'); return [int]$p[0] * 1000 + [int]$p[1] }
  $cur = '0.0'; if (Test-Path $vf) { $cur = (Get-Content $vf -Raw).Trim() }
  IconUpd $base
  if ($j.pc -and ((VN $j.pc) -gt (VN $cur) -or ($j.pcSha -and (Test-Path $html) -and (Get-FileHash $html -Algorithm SHA256).Hash.ToLower() -ne "$($j.pcSha)".ToLower()))) { $tmp = "$html.new"; Invoke-WebRequest -Uri ($base + 'download/pc/contact-unlink-pc.html?t=' + [DateTime]::Now.Ticks) -OutFile $tmp -UseBasicParsing -TimeoutSec 120
    if ((Get-FileHash $tmp -Algorithm SHA256).Hash.ToLower() -eq "$($j.pcSha)".ToLower()) { Move-Item -Force $tmp $html; Set-Content -Path $vf -Value $j.pc -Encoding ASCII } else { Remove-Item $tmp -Force } }
  if ($j.batSha -and ((Get-FileHash $bat -Algorithm SHA256).Hash.ToLower() -ne "$($j.batSha)".ToLower())) { $tb = "$bat.new"; Invoke-WebRequest -Uri ($base + 'download/pc/' + [Uri]::EscapeDataString('묶인연락처풀기_PC.bat') + '?t=' + [DateTime]::Now.Ticks) -OutFile $tb -UseBasicParsing -TimeoutSec 60
    if ((Get-FileHash $tb -Algorithm SHA256).Hash.ToLower() -eq "$($j.batSha)".ToLower()) { Move-Item -Force $tb $bat; $ni.ShowBalloonTip(3000, '묶인 연락처 풀기 PC', "PC 도우미를 새 판 Ver$($j.pc)(으)로 바꿉니다 (받기 100% → 설치 중)", 'Info'); Start-Sleep -Seconds 3; SelfRestart } else { Remove-Item $tb -Force } }
  try { if ($script:myHash -and (Get-FileHash $bat -Algorithm SHA256).Hash.ToLower() -ne $script:myHash) { $ni.ShowBalloonTip(3000, '묶인 연락처 풀기 PC', 'PC 도우미 파일이 새 판으로 바뀌어 있어 새 판으로 다시 켭니다', 'Info'); Start-Sleep -Seconds 2; SelfRestart } } catch { }
}
function Reply($ctx, $obj) {
  $b = [Text.Encoding]::UTF8.GetBytes(($obj | ConvertTo-Json -Compress -Depth 4))
  $ctx.Response.Headers.Add('Access-Control-Allow-Origin', '*'); $ctx.Response.Headers.Add('Access-Control-Allow-Private-Network', 'true')
  $ctx.Response.ContentType = 'application/json; charset=utf-8'; $ctx.Response.OutputStream.Write($b, 0, $b.Length); $ctx.Response.Close()
}
while ($L.IsListening) {
  $a = $L.BeginGetContext($null, $null)
  while (-not $a.AsyncWaitHandle.WaitOne(200)) { [System.Windows.Forms.Application]::DoEvents()
    if (([DateTime]::Now - $uTick).TotalSeconds -ge 4) { $uTick = [DateTime]::Now; try { PollTick } catch { }; try { $pr0 = PollR; $has = $pr0.has; if ($pr0.cu) { $script:lastFound = $true } elseif ((PollGet).stage -eq 'full') { $script:lastFound = $false }
        if ($has -and -not $uWas) { $plugAt = [DateTime]::Now; $autoN = 0; $autoOk = $false; $uiOpened = $false; $autoAt = [DateTime]::MinValue; $cdAt = $null; $cdStop = $false; $labBase = ''; $labNow = '' }   # 새로 꽂을 때마다 처음부터 셈
        if ($has) { try { AutoUsb } catch { } }   # Ver0.166: 창을 열지 않고 도우미가 바로 받는다 (예전 Ver0.122는 창을 열었음)
        $uWas = $has } catch { } }
    if (([DateTime]::Now - $pTick).TotalMilliseconds -ge 1000) { $pTick = [DateTime]::Now; try { PTick } catch { }
      try { Watch } catch { }
      if ($script:backAfter -and -not ($script:job -and $script:job.State -eq 'Running')) { $script:backAfter = $false; $script:autoN = 1; $script:autoOk = $false; $script:autoAt = [DateTime]::Now } }   # Ver0.209: 6번을 먼저 보낸 뒤 미뤘던 빠른 백업을 이어서
    if (([DateTime]::Now - $updAt).TotalMinutes -ge 30) { try { SelfUpd } catch { } }
    if (([DateTime]::Now - $wTick).TotalSeconds -ge 60) { $wTick = [DateTime]::Now; HAlive; try { WifiTick } catch { }; if ($fillWant -or ([DateTime]::Now - $fillAt).TotalMinutes -ge 30) { try { FillStart } catch { } }
      try { if (Test-Path $wsf) { $ws1 = Get-Content $wsf -Raw -Encoding UTF8 | ConvertFrom-Json; $tx = $(if ($ws1.busy) { '받는 중: ' + $ws1.msg } elseif ($ws1.last) { '마지막: ' + $ws1.last.msg } else { '자동 백업 대기 중' }); $ni.Text = ('묶인 연락처 풀기 PC · ' + $tx).Substring(0, [math]::Min(63, ('묶인 연락처 풀기 PC · ' + $tx).Length)) } } catch { } } }   # Ver0.116: 창이 닫혀도 끝내지 않고 1분마다 모바일 폰을 살펴 저절로 백업
  $ctx = $L.EndGetContext($a); $seen = [DateTime]::Now
  $path = $ctx.Request.Url.AbsolutePath
  try {
    if ($ctx.Request.HttpMethod -eq 'OPTIONS') { Reply $ctx @{}; continue }
    if ($path -eq '/usb') {
      # Ver0.208: 일하는 동안(USB로 받는 중)에는 모바일 폰 폴더를 다시 훑지 않는다. 모바일 폰이 한 번에 한 가지씩만 대답해서 도우미가 몇 분씩 멈췄다(6번이 기다리기만 함)
      $r = PollR; if (-not $r.cu -and $r.has -and $script:lastFound -and $job -and $job.State -eq 'Running') { $r.cu = $true; $r.mtp = $true }   # Ver0.209: 모바일 폰 살피기는 따로 도는 일꾼이 한다(도우미는 멈추지 않음)
      $o = @{ ok = $true; phone = $r.phone; mtp = $r.mtp; found = [bool]$r.cu; target = (Target); targetNew = -not (Test-Path (Target)) }
      # Ver0.122: 모바일 폰 앱이 적어 둔 _기기번호.txt 를 읽어 어느 기계인지 알려 준다 (같은 기종이라도 기계마다 번호가 다름)
      if ($r.cu) { $dv = PollDv; $o.dev = $dv[0]; $o.devModel = $dv[1] }
      if (([DateTime]::Now - $pollHungAt).TotalSeconds -lt 60) { $o.usbHang = '모바일 폰이 USB로 대답하지 않아(멈춤) 다시 이어서 살피는 중입니다. 오래 가면 USB 선을 뽑았다 꽂아 주세요' }
      # Ver0.128: 복사하다 USB가 뽑혀 멈춰 버린 일(3분 넘게 소식 없음)은 끝내서, 다시 꽂으면 새로 이어서 시작하게 한다
      # Ver0.166: 예전에는 3분 동안 소식이 없으면(모바일 폰이 큰 폴더 목록을 늦게 줄 때도) 끊김으로 보고 끝내 버려 "연결이 끊겼습니다"가 자꾸 떴다.
      #  이제는 모바일 폰이 정말 안 보일 때(1분)만, 또는 30분 넘게 아무 소식이 없을 때만 끝낸다
      if ($job -and $job.State -eq 'Running' -and (Test-Path $sf)) { $stale = ([DateTime]::Now - (Get-Item $sf).LastWriteTime).TotalSeconds; if ((-not $r.phone -and $stale -gt 60) -or $stale -gt 600) { try { Stop-Job $job; Remove-Job $job -Force } catch { }; $job = $null } }
      $o.autoRun = [bool]$script:autoN; $o.userStop = [bool]$script:userStop; $o.wPause = [bool]$script:wPause; $o.autoOff = (Test-Path $aoff); $o.ver = '0.401'; $o.label = $labNow; $o.pendLabel = $pendLabel
      if (Test-Path $sf) { $st = Get-Content $sf -Raw -Encoding UTF8 | ConvertFrom-Json; $o.busy = [bool]$st.busy -and $job -and $job.State -eq 'Running'; $o.phase = $st.phase; $o.done = $st.done; $o.total = $st.total; $o.msg = $st.msg; $o.cur = $st.cur; $o.resumed = $st.resumed; $o.fast = [bool]$st.fast; $o.yield = [bool]$st.yield; if ($st.last) { $o.last = $st.last }; if ($st.vcfLast) { $o.vcfLast = $st.vcfLast }; if ($st.sendLast) { $o.sendLast = $st.sendLast } }
      Reply $ctx $o
    } elseif ($path -eq '/pick') {
      Add-Type -AssemblyName System.Windows.Forms
      $fb = New-Object System.Windows.Forms.FolderBrowserDialog; $fb.Description = '모바일 폰 백업을 보관할 PC 폴더를 골라 주세요'; $fb.SelectedPath = (Target); $fb.ShowNewFolderButton = $true
      $own = New-Object System.Windows.Forms.Form; $own.TopMost = $true
      if ($fb.ShowDialog($own) -eq 'OK') { [IO.File]::WriteAllText($tf, $fb.SelectedPath, [Text.Encoding]::UTF8); Reply $ctx @{ target = $fb.SelectedPath } } else { Reply $ctx @{ target = '' } }
      $own.Dispose()
    } elseif ($path -eq '/copy') {
      if (-not ($job -and $job.State -eq 'Running')) {
        $T = Target; New-Item -ItemType Directory -Force -Path $T | Out-Null; [IO.File]::WriteAllText($tf, $T, [Text.Encoding]::UTF8)
        Remove-Item (Join-Path $T '.stop') -Force; Remove-Item $sf -Force
        $job = Start-Job -ScriptBlock $copy -ArgumentList $T, $sf, $finder.ToString(); $jobCopy = $true
        $autoN = [math]::Max(1, $autoN); $autoAt = [DateTime]::Now; $pfHide = $false; $cdAt = $null   # Ver0.166: 창에서 시작한 것도 이번 연결의 백업으로 센다(끝난 뒤 도우미가 또 하지 않게)
        $m1 = [regex]::Match($ctx.Request.Url.Query, 'label=([^&]*)'); if ($m1.Success) { $l1 = CleanLabel ([Uri]::UnescapeDataString($m1.Groups[1].Value.Replace('+', ' '))); if ($l1) { $pendLabel = $l1 } }   # Ver0.168: [지금 바로 시작 (수동)]에서 적은 이름
      }
      Reply $ctx @{ ok = $true }
    } elseif ($path -eq '/open' -or $path -eq '/where') {
      # Ver0.73/0.86: 보관 폴더를 찾아 윈도우 탐색기로 연다(/where 는 경로만 알려 줌). u=1 이면 USB 보관 위치, 아니면 프로그램 창이 고른 폴더(표시 파일 m, 폴더 이름 n 으로 찾음).
      # Ver0.86 고침: HttpListener 의 QueryString 은 한글 주소를 윈도우 기본 글자(CP949)로 풀어 깨졌다 → 주소를 UTF-8로 직접 푼다. 표시 파일 이름도 영문으로.
      $q = @{}; foreach ($kv in $ctx.Request.Url.Query.TrimStart('?').Split('&')) { $e = $kv.IndexOf('='); if ($e -gt 0) { $q[$kv.Substring(0, $e)] = [Uri]::UnescapeDataString($kv.Substring($e + 1).Replace('+', ' ')) } }
      $dir = ''
      if ($q['u']) { $dir = Target; New-Item -ItemType Directory -Force -Path $dir | Out-Null }
      else {
        $m = "$($q['m'])"; $n = "$($q['n'])"; $rf = Join-Path $D 'root_path.txt'
        $p0 = "$($q['p'])"; if ($p0 -and $p0 -notmatch '[\*\?"<>|]' -and (Test-Path -LiteralPath $p0 -PathType Container)) { $dir = $p0 }   # Ver0.174: PC판이 알고 있는 전체 경로면 찾지 않고 바로 연다
        if (-not $dir -and $m -match '^_cu_mark_[a-z0-9]+\.txt$') {
          if (Test-Path $rf) { $c = (Get-Content $rf -Raw -Encoding UTF8).Trim(); if ($c -and (Test-Path -LiteralPath (Join-Path $c $m))) { $dir = $c } }
          $roots = @([Environment]::GetFolderPath('MyDocuments'), [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('UserProfile')) + @(Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -and $_.Free -ne $null } | ForEach-Object { $_.Root })
          $roots = @($roots | Where-Object { $_ } | Select-Object -Unique)
          if (-not $dir) { foreach ($r0 in $roots) { $hit = Get-ChildItem -LiteralPath $r0 -Filter $m -File -Recurse -Depth 6 -Force -ErrorAction SilentlyContinue | Select-Object -First 1; if ($hit) { $dir = $hit.DirectoryName; break } } }
          # 표시 파일을 못 찾으면, 같은 이름이면서 안에 묶인연락처풀기 폴더가 있는 폴더를 찾는다
          if (-not $dir -and $n) { foreach ($r0 in $roots) { $hit = Get-ChildItem -LiteralPath $r0 -Directory -Recurse -Depth 5 -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq $n -and (Test-Path -LiteralPath (Join-Path $_.FullName '묶인연락처풀기')) } | Select-Object -First 1; if ($hit) { $dir = $hit.FullName; break } } }
          if ($dir) { [IO.File]::WriteAllText($rf, $dir, [Text.Encoding]::UTF8) }
        }
      }
      if ($dir -and (Test-Path -LiteralPath $dir)) {
        $root = $dir; $in = Join-Path $dir '묶인연락처풀기'; if (Test-Path -LiteralPath $in) { $dir = $in }   # 백업이 실제로 든 안쪽 폴더를 연다
        if ($path -eq '/open') { Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $dir + '"'); try { Start-Sleep -Milliseconds 700; (New-Object -ComObject WScript.Shell).AppActivate((Split-Path $dir -Leaf)) | Out-Null } catch { } }   # Ver0.174: 탐색기 창을 앞으로
        Reply $ctx @{ ok = $true; path = $dir; root = $root }
      } else { Reply $ctx @{ ok = $false; why = 'notfound' } }
    } elseif ($path -eq '/tophone') {
      if (-not ($job -and $job.State -eq 'Running')) {
        $sr = New-Object IO.StreamReader($ctx.Request.InputStream, [Text.Encoding]::UTF8); $body = $sr.ReadToEnd(); $sr.Close()
        $T = Target; Remove-Item (Join-Path $T '.stop') -Force
        try { [IO.File]::WriteAllText((Join-Path $env:LOCALAPPDATA 'ContactUnlinkPC\보내기이어하기.json'), $body, (New-Object Text.UTF8Encoding($false))) } catch { }   # Ver0.193: PC가 꺼지거나 끊겨도 이어서 보내려고 적어 둔다
        $job = Start-Job -ScriptBlock $send -ArgumentList $T, $sf, $finder.ToString(), $body; $jobCopy = $false
        $autoN = 6   # Ver0.166: 되살리기(PC → 모바일 폰) 중인 연결에서는 저절로 받지 않는다
        Reply $ctx @{ ok = $true }
      } else { Reply $ctx @{ ok = $false; err = '다른 일(백업)을 하는 중입니다. 끝나면 다시 눌러 주세요' } }
    } elseif ($path -eq '/resstop' -or $path -eq '/resgo' -or $path -eq '/resdone') {   # Ver0.193: PC판 창이 와이파이로 이어 보내는 동안은 USB 이어하기를 쉬고, 다 보내면 이어하기 기록을 지운다
      $script:resHold = ($path -eq '/resstop'); if ($path -eq '/resdone') { Remove-Item (Join-Path $env:LOCALAPPDATA 'ContactUnlinkPC\보내기이어하기.json') -Force -ErrorAction SilentlyContinue }
      Reply $ctx @{ ok = $true }
    } elseif ($path -eq '/fsls' -or $path -eq '/fsstat' -or $path -eq '/fsget') {   # Ver0.196: 폴더 허락이 없는 PC판 창 대신 보관 폴더를 읽어 준다 (읽기만, 보관 폴더 안만)
      $m1 = [regex]::Match($ctx.Request.Url.Query, 'p=([^&]*)'); $rp = $(if ($m1.Success) { [Uri]::UnescapeDataString($m1.Groups[1].Value.Replace('+', ' ')) } else { '' })
      if ($rp -match '\.\.' -or $rp -match ':') { Reply $ctx @{ ok = $false }; continue }
      $fp = Join-Path (Target) ($rp -replace '/', '\')
      if ($path -eq '/fsls') {
        if (Test-Path -LiteralPath $fp -PathType Container) { $l = @(Get-ChildItem -LiteralPath $fp -Force | ForEach-Object { @{ n = $_.Name; d = $_.PSIsContainer; size = $(if ($_.PSIsContainer) { 0 } else { $_.Length }); t = [int64](($_.LastWriteTimeUtc - [DateTime]'1970-01-01').TotalMilliseconds) } }); Reply $ctx @{ ok = $true; list = $l } } else { Reply $ctx @{ ok = $false; list = @() } }
      } elseif ($path -eq '/fsstat') {
        if (Test-Path -LiteralPath $fp -PathType Leaf) { $gi = Get-Item -LiteralPath $fp -Force; Reply $ctx @{ ok = $true; size = $gi.Length; t = [int64](($gi.LastWriteTimeUtc - [DateTime]'1970-01-01').TotalMilliseconds) } } else { Reply $ctx @{ ok = $false } }
      } else {
        $ctx.Response.Headers.Add('Access-Control-Allow-Origin', '*'); $ctx.Response.Headers.Add('Access-Control-Allow-Private-Network', 'true')
        if (Test-Path -LiteralPath $fp -PathType Leaf) { $ctx.Response.ContentType = 'application/octet-stream'; $fsr = [IO.File]::OpenRead($fp); try { $mx = [regex]::Match($ctx.Request.Url.Query, 'max=(\d+)'); if ($mx.Success) { $bb = New-Object byte[] ([math]::Min([int64]$mx.Groups[1].Value, $fsr.Length)); $nr = $fsr.Read($bb, 0, $bb.Length); $ctx.Response.ContentLength64 = $nr; $ctx.Response.OutputStream.Write($bb, 0, $nr) } else { $ctx.Response.ContentLength64 = $fsr.Length; $fsr.CopyTo($ctx.Response.OutputStream) } } finally { $fsr.Close() }; $ctx.Response.Close() } else { $ctx.Response.StatusCode = 404; $ctx.Response.Close() }
      }
    } elseif ($path -like '/vq*') {   # Ver0.194: 6번 칸 PC 보관함 (모바일 폰 연결 없이 모아 두기)
      $vq = Join-Path (Target) '6번_더할파일'; New-Item -ItemType Directory -Force -Path $vq | Out-Null
      $m1 = [regex]::Match($ctx.Request.Url.Query, 'n=([^&]*)'); $nm = $(if ($m1.Success) { ([Uri]::UnescapeDataString($m1.Groups[1].Value.Replace('+', ' ')) -replace '[\\/:*?"<>|]', '_').Trim() } else { '' })
      if ($path -eq '/vqput') {
        if (-not $nm) { $nm = 'PC에서보낸연락처.vcf' }
        $vp = Join-Path $vq $nm; $tmpP = $vp + '.받는중'; $fs = [IO.File]::Create($tmpP); $ctx.Request.InputStream.CopyTo($fs); $fs.Close()
        if (Test-Path -LiteralPath $vp) { if ((Get-Item -LiteralPath $vp).Length -eq (Get-Item -LiteralPath $tmpP).Length) { Remove-Item -LiteralPath $tmpP -Force } else { $b0 = [IO.Path]::GetFileNameWithoutExtension($nm); $e0 = [IO.Path]::GetExtension($nm); $i0 = 2; while (Test-Path -LiteralPath (Join-Path $vq "$b0 ($i0)$e0")) { $i0++ }; $nm = "$b0 ($i0)$e0"; Move-Item -LiteralPath $tmpP -Destination (Join-Path $vq $nm) } } else { Move-Item -LiteralPath $tmpP -Destination $vp }
        Reply $ctx @{ ok = $true; n = $nm }
      } elseif ($path -eq '/vqlist') {
        $l = @(Get-ChildItem -LiteralPath $vq -File | Where-Object { $_.Name -notlike '*.받는중' } | Sort-Object LastWriteTime | ForEach-Object { @{ n = $_.Name; size = $_.Length } })
        # Ver0.210 (점검: 보낸것 으로 옮긴 5개가 PC 목록에 남은 것으로 보임): 보낸것·끝낸것·못한것·뺀것 에 있는 이름도 함께 알려 준다
        $sub0 = @{}; foreach ($k0 in @('보낸것', '끝낸것', '못한것', '뺀것')) { $p0 = Join-Path $vq $k0; $sub0[$k0] = @(if (Test-Path $p0) { Get-ChildItem -LiteralPath $p0 -File | ForEach-Object { @{ n = $_.Name; size = $_.Length; t = [DateTimeOffset]::new($_.LastWriteTime).ToUnixTimeMilliseconds() } } }) }
        Reply $ctx @{ ok = $true; dir = $vq; files = $l; busy = [bool]($job -and $job.State -eq 'Running'); sent = $sub0['보낸것']; fin = $sub0['끝낸것']; bad = $sub0['못한것']; gone = $sub0['뺀것'] }
      } elseif ($path -eq '/vqget') {
        $vp = Join-Path $vq $nm; $bb = [IO.File]::ReadAllBytes($vp)
        $ctx.Response.Headers.Add('Access-Control-Allow-Origin', '*'); $ctx.Response.Headers.Add('Access-Control-Allow-Private-Network', 'true'); $ctx.Response.ContentType = 'application/octet-stream'; $ctx.Response.OutputStream.Write($bb, 0, $bb.Length); $ctx.Response.Close()
      } elseif ($path -eq '/vqdone') {
        $sub = $(if ($ctx.Request.Url.Query -match 'r=bad') { '못한것' } else { '끝낸것' }); $sd = Join-Path $vq $sub; New-Item -ItemType Directory -Force -Path $sd | Out-Null
        try { Move-Item -LiteralPath (Join-Path $vq $nm) -Destination (Join-Path $sd $nm) -Force } catch { }; Reply $ctx @{ ok = $true }
      } elseif ($path -eq '/vqdel') {   # 보관함에서 빼기 (지우지 않고 뺀것 으로 옮김)
        $sd = Join-Path $vq '뺀것'; New-Item -ItemType Directory -Force -Path $sd | Out-Null; try { Move-Item -LiteralPath (Join-Path $vq $nm) -Destination (Join-Path $sd $nm) -Force } catch { }; Reply $ctx @{ ok = $true }
      } elseif ($path -eq '/vqusb') {
        if ($job -and $job.State -eq 'Running' -and $jobCopy) { try { Stop-Job $job; Remove-Job $job -Force } catch { }; $job = $null; $jobCopy = $false; $backAfter = $true }   # Ver0.208 명령 먼저: 빠른 백업은 미루고 6번부터
        if ($job -and $job.State -eq 'Running' -and $job.Name -eq 'cuvq') { Reply $ctx @{ ok = $true; already = $true } }   # 도우미가 이미 저절로 보내는 중
        elseif ($job -and $job.State -eq 'Running') { Reply $ctx @{ ok = $false; err = '5번 되살리기를 보내는 중입니다. 끝나면 저절로 보냅니다' } }
        else { Remove-Item $sf -Force -ErrorAction SilentlyContinue; $vqAt = [DateTime]::Now; $backAfter = $true; $job = Start-Job -Name 'cuvq' -ScriptBlock $sendVcfAll -ArgumentList $sf, $finder.ToString(), $vq, $(if ($ctx.Request.Url.Query -match 'm=check') { 'check' } else { 'auto' }); $autoN = [math]::Max(6, $autoN); Reply $ctx @{ ok = $true } }
      } else { Reply $ctx @{ ok = $false } }
    } elseif ($path -eq '/vcfusb') {   # Ver0.186
      if ($job -and $job.State -eq 'Running' -and $jobCopy) { try { Stop-Job $job; Remove-Job $job -Force } catch { }; $job = $null; $jobCopy = $false; $backAfter = $true }   # Ver0.208 명령 먼저
      if ($job -and $job.State -eq 'Running') { Reply $ctx @{ ok = $false; err = '다른 일(USB 백업)을 하는 중입니다. 끝나면 다시 놓아 주세요' } }
      else {
        $m1 = [regex]::Match($ctx.Request.Url.Query, 'n=([^&]*)'); $nm = $(if ($m1.Success) { [Uri]::UnescapeDataString($m1.Groups[1].Value.Replace('+', ' ')) } else { 'PC에서보낸연락처.vcf' })
        $nm = ($nm -replace '[\\/:*?"<>|]', '_').Trim(); if (-not $nm) { $nm = 'PC에서보낸연락처.vcf' }
        $vd = Join-Path $D 'vcfusb'; Remove-Item $vd -Recurse -Force; New-Item -ItemType Directory -Force -Path $vd | Out-Null; $vp = Join-Path $vd $nm
        $fs = [IO.File]::Create($vp); $ctx.Request.InputStream.CopyTo($fs); $fs.Close()
        Remove-Item $sf -Force
        $job = Start-Job -ScriptBlock $sendVcf -ArgumentList $sf, $finder.ToString(), $vp, $nm; $jobCopy = $false
        $autoN = [math]::Max(6, $autoN)   # 이 연결에서는 저절로 백업 받기를 하지 않는다(보내기와 겹치지 않게)
        Reply $ctx @{ ok = $true }
      }
    } elseif ($path -eq '/arch') { $an = 0; foreach ($rt in @((Target))) { try { $an += Arch (JP $rt '묶인연락처풀기') $false } catch { } }; try { $wc = Get-Content $wf -Raw -Encoding UTF8 | ConvertFrom-Json; if ($wc.root -and $wc.root -ne (Target)) { $an += Arch (JP $wc.root '묶인연락처풀기') $false } } catch { }; $fillWant = $true; Reply $ctx @{ ok = $true; moved = $an }   # Ver0.181, Ver0.183 정리한 날짜 폴더에 사진 원본 채우기 예약
    } elseif ($path -eq '/wpause') { $script:wPause = ($ctx.Request.Url.Query -match 'on=1'); Reply $ctx @{ ok = $true; wPause = $script:wPause }   # Ver0.179
    } elseif ($path -eq '/wifi') {
      # Ver0.112: 이 PC가 붙은 와이파이(이름·세기·대역·채널)와 주변 와이파이(이름별 가장 센 것, 센 순서)
      $o = @{ ok = $true; near = @() }
      $txt = (netsh wlan show interfaces) 2>$null
      foreach ($ln in $txt) {
        if ($ln -match '^\s*SSID\s*:\s*(.+)$') { $o.ssid = $Matches[1].Trim() }
        elseif ($ln -match ':\s*(\d+)%\s*$') { $o.pct = [int]$Matches[1] }
        elseif ($ln -match '^\s*(Radio type|무선 장치 유형|라디오 유형)\s*:\s*(.+)$') { $o.radio = $Matches[2].Trim() }
        elseif ($ln -match '^\s*(Channel|채널)\s*:\s*(\d+)') { $o.ch = [int]$Matches[2] }
        elseif ($ln -match '^\s*(Band|대역)\s*:\s*(.+)$') { $o.band = $Matches[2].Trim() }
        elseif ($ln -match '^\s*(Receive rate|수신 속도)[^:]*:\s*([\d.]+)') { $o.mbps = [double]$Matches[2] }
      }
      if (-not $o.band -and $o.ch) { $o.band = $(if ($o.ch -gt 14) { '5GHz' } else { '2.4GHz' }) }
      $best = @{}; $cur = $null; $raw = (netsh wlan show networks mode=bssid) 2>$null
      foreach ($ln in $raw) {
        if ($ln -match '^\s*SSID\s+\d+\s*:\s*(.*)$') { $cur = $Matches[1].Trim(); if ($cur -and -not $best.ContainsKey($cur)) { $best[$cur] = @{ ssid = $cur; pct = 0; ch = 0 } } }
        elseif ($cur -and $ln -match ':\s*(\d+)%\s*$') { $v = [int]$Matches[1]; if ($v -gt $best[$cur].pct) { $best[$cur].pct = $v; $best[$cur].hold = $true } else { $best[$cur].hold = $false } }
        elseif ($cur -and $ln -match '^\s*(Channel|채널)\s*:\s*(\d+)') { if ($best[$cur].hold) { $best[$cur].ch = [int]$Matches[2] } }
      }
      $o.near = @($best.Values | Sort-Object { -$_.pct } | Select-Object -First 8 | ForEach-Object { @{ ssid = $_.ssid; pct = $_.pct; ch = $_.ch } })
      if (-not $o.near.Count -and ("$raw" -match '위치|location')) { $o.locOff = $true }
      if (-not $o.ssid -and -not $txt) { $o.wired = $true }
      Reply $ctx $o
    } elseif ($path -eq '/wifiset') {
      # Ver0.116: PC판 창이 모바일 폰 주소·열쇠·보관 폴더 전체 경로를 알려 준다(창이 닫혀도 도우미가 저절로 받게)
      $sr = New-Object IO.StreamReader($ctx.Request.InputStream, [Text.Encoding]::UTF8); $body = $sr.ReadToEnd(); $sr.Close()
      $o = $body | ConvertFrom-Json; if ($o.tok -and $o.root) { [IO.File]::WriteAllText($wf, $body, [Text.Encoding]::UTF8) }
      Reply $ctx @{ ok = $true }
    } elseif ($path -eq '/wifigo') {   # Ver0.189: PC판 창이 보관 폴더 허락 없이 도우미에게 와이파이 받기를 맡긴다 (go=1 이면 바로 받기)
      $script:helpAt = [DateTime]::Now
      if ($ctx.Request.Url.Query -match 'go=1') { $script:wPause = $false; $script:wLast = [DateTime]::MinValue; try { WifiTick } catch { } }
      Reply $ctx @{ ok = $true; running = [bool]($script:wjob -and $script:wjob.State -eq 'Running') }
    } elseif ($path -eq '/wifist') {
      $o = @{ ok = $true; running = [bool]($wjob -and $wjob.State -eq 'Running') }; if (Test-Path $wsf) { $o.st = Get-Content $wsf -Raw -Encoding UTF8 | ConvertFrom-Json }
      Reply $ctx $o
    } elseif ($path -eq '/update') {
      # Ver0.110: PC판 [업데이트 확인]/[업데이트]: 새 판이 있으면 받고, 지문값(SHA-256)이 맞을 때만 바꾼다. 화면은 다시 읽으면 새 판
      $base = 'https://raw.githubusercontent.com/ds4eqm-lgtm/contact-unlink/main/'; $html = Join-Path $D 'contact-unlink-pc.html'; $vf = Join-Path $D 'ver.txt'; $bat = Join-Path $D '묶인연락처풀기_PC.bat'
      $go = $ctx.Request.Url.Query -match 'go=1'
      $j = Invoke-RestMethod -Uri ($base + 'app/version.json?t=' + [DateTime]::Now.Ticks) -TimeoutSec 20
      $cur = '0.0'; if (Test-Path $vf) { $cur = (Get-Content $vf -Raw).Trim() }
      function VN($v) { $p = "$v".Split('.'); return [int]$p[0] * 1000 + [int]$p[1] }
      $o = @{ ok = $true; latest = "$($j.pc)"; cur = $cur; done = $false }
      if ($go) {
        $tmp = "$html.new"; Invoke-WebRequest -Uri ($base + 'download/pc/contact-unlink-pc.html?t=' + [DateTime]::Now.Ticks) -OutFile $tmp -UseBasicParsing -TimeoutSec 120
        if ((Get-FileHash $tmp -Algorithm SHA256).Hash.ToLower() -eq "$($j.pcSha)".ToLower()) { Move-Item -Force $tmp $html; Set-Content -Path $vf -Value $j.pc -Encoding ASCII; $o.done = $true } else { Remove-Item $tmp -Force; $o.ok = $false; $o.err = '받은 파일의 지문값이 맞지 않아 바꾸지 않았습니다. 잠시 뒤 다시 해 주세요' }
        try { if ($j.batSha -and ((Get-FileHash $bat -Algorithm SHA256).Hash.ToLower() -ne "$($j.batSha)".ToLower())) { $tb = "$bat.new"; Invoke-WebRequest -Uri ($base + 'download/pc/' + [Uri]::EscapeDataString('묶인연락처풀기_PC.bat') + '?t=' + [DateTime]::Now.Ticks) -OutFile $tb -UseBasicParsing -TimeoutSec 60; if ((Get-FileHash $tb -Algorithm SHA256).Hash.ToLower() -eq "$($j.batSha)".ToLower()) { Move-Item -Force $tb $bat; $o.bat = $true } else { Remove-Item $tb -Force } } } catch { }
      }
      Reply $ctx $o
    } elseif ($path -eq '/killjob') {   # Ver0.200: 멈춘(또는 도는) 2번 자동 백업을 바로 끝낸다. 5번 보내기는 끝내지 않는다. 받은 것은 PC에 남고 다음에 이어서 한다
      $ph0 = ''; try { $ph0 = (Get-Content $sf -Raw -Encoding UTF8 | ConvertFrom-Json).phase } catch { }
      if ($job -and $job.State -eq 'Running' -and $ph0 -ne 'send') { try { Stop-Job $job; Remove-Job $job -Force } catch { }; $job = $null; $autoN = 6; try { [IO.File]::WriteAllText($sf, (@{ busy = $false; last = @{ ok = $false; resume = $true; stopped = $true; msg = '5번 되살리기를 먼저 하려고 자동 백업을 멈췄습니다. 받은 것은 PC에 남았고, 다음에 이어서 합니다' } } | ConvertTo-Json -Compress -Depth 4), [Text.Encoding]::UTF8) } catch { } }
      Reply $ctx @{ ok = $true }
    } elseif ($path -eq '/ping') { Reply $ctx @{ ok = $true; ver = '0.401'; pid = $PID }   # Ver0.200: 실행기가 새 판 도우미가 살아 있는지 묻는다
    } elseif ($path -eq '/restart') {
      # Ver0.166: [업데이트] 뒤 PC 도우미도 새 판으로 다시 켠다 (받는 중이면 하지 않음)
      if (($job -and $job.State -eq 'Running') -or ($wjob -and $wjob.State -eq 'Running')) { Reply $ctx @{ ok = $false; busy = $true } } else { Reply $ctx @{ ok = $true }; Start-Sleep -Milliseconds 300; SelfRestart }
    } elseif ($path -eq '/label') {
      # Ver0.168: 이번(또는 가장 최근) 백업 파일에 이름 붙이기. 받는 중이면 끝난 뒤 바꾼다
      $m1 = [regex]::Match($ctx.Request.Url.Query, 'l=([^&]*)'); $nw = ''
      if ($m1.Success) { $l1 = CleanLabel ([Uri]::UnescapeDataString($m1.Groups[1].Value.Replace('+', ' '))); if ($l1) { if ($job -and $job.State -eq 'Running') { $pendLabel = $l1 } else { $nw = ApplyLabel $l1 } } }
      Reply $ctx @{ ok = $true; now = $nw; pending = $pendLabel }
    } elseif ($path -eq '/autoset') {
      # Ver0.166: PC판 창의 [모두 자동] 칸을 도우미도 따른다 (끄면 USB를 꽂아도 저절로 받지 않음)
      if ($ctx.Request.Url.Query -match 'on=0') { [IO.File]::WriteAllText($aoff, 'off') } else { Remove-Item $aoff -Force -ErrorAction SilentlyContinue }
      Reply $ctx @{ ok = $true }
    } elseif ($path -eq '/devset') {
      # Ver0.166: PC판 창이 기억한 대표님 모바일 폰 기기 번호를 도우미에게도 알려 준다 (다른 기계면 저절로 받지 않게)
      $q = $ctx.Request.Url.Query; $m0 = [regex]::Match($q, 'd=([^&]*)'); if ($m0.Success) { $ds = @([Uri]::UnescapeDataString($m0.Groups[1].Value).Split(',') | Where-Object { $_ -match '^[0-9A-Za-z]{4,40}$' }); $all = @(@(MyDevs) + $ds | Select-Object -Unique); if ($all.Count) { [IO.File]::WriteAllLines($devsF, [string[]]$all, (New-Object Text.UTF8Encoding($false))) } }
      Reply $ctx @{ ok = $true }
    } elseif ($path -eq '/mkshort') {   # Ver0.218 (대표님: PC판 오른쪽 위 바탕화면 바로가기 단추): 고른 곳에 바로가기를 만들고 새 아이콘으로 바꾼다
      $q = $ctx.Request.Url.Query; $batS = Join-Path $D '묶인연락처풀기_PC.bat'; $icS = Join-Path $D 'contact-unlink-pc-180.ico'; if (-not (Test-Path $icS)) { $icS = Join-Path $D 'contact-unlink-pc.ico' }
      $pl = @{ desk = (Join-Path ([Environment]::GetFolderPath('Desktop')) '묶인 연락처 풀기 PC.lnk'); start = (Join-Path ([Environment]::GetFolderPath('Programs')) '묶인 연락처 풀기 PC.lnk'); boot = (Join-Path ([Environment]::GetFolderPath('Startup')) '묶인 연락처 풀기 PC (자동 백업).lnk') }
      if ($q -match 'check=1') { Reply $ctx @{ ok = $true; desk = (Test-Path $pl.desk); start = (Test-Path $pl.start); boot = (Test-Path $pl.boot) } }
      else {
        $wsS = New-Object -ComObject WScript.Shell; $done = @(); $note = @()
        foreach ($k in @('desk', 'start', 'boot')) { if ($q -notmatch "$k=1") { continue }
          try { $lS = $wsS.CreateShortcut($pl[$k]); $lS.TargetPath = $batS; $lS.WorkingDirectory = $D; $lS.WindowStyle = 7; if ($k -eq 'boot') { $lS.Arguments = '/bg' }; if (Test-Path $icS) { $lS.IconLocation = $icS }; $lS.Description = '묶인 연락처 풀기 PC판'; $lS.Save(); $done += $k } catch { $note += "$k 실패: $_" } }
        $pinBar = $false; $pinStart = $false
        foreach ($pv in @(@('bar', 'taskbarpin'), @('startpin', 'startpin'))) { if ($q -notmatch "$($pv[0])=1") { continue }
          try { $src = $(if (Test-Path $pl.start) { $pl.start } else { $pl.desk }); $sh = New-Object -ComObject Shell.Application; $it = $sh.Namespace((Split-Path $src)).ParseName((Split-Path $src -Leaf)); $vb = @($it.Verbs() | Where-Object { ($_.Name -replace '&', '') -match '작업 표시줄에 고정|Pin to tas|시작 화면에 고정|Pin to Start' -and (($pv[1] -eq 'taskbarpin' -and ($_.Name -replace '&', '') -match '작업 표시줄|tas') -or ($pv[1] -eq 'startpin' -and ($_.Name -replace '&', '') -match '시작|Start')) }); if ($vb.Count) { $vb[0].DoIt(); if ($pv[1] -eq 'taskbarpin') { $pinBar = $true } else { $pinStart = $true } } } catch { } }
        try { Start-Process -FilePath 'ie4uinit.exe' -ArgumentList '-show' -WindowStyle Hidden } catch { }
        HLog ('[바로가기] 만듦: ' + ($done -join ',') + ' 작업표시줄=' + $pinBar + ' 시작화면=' + $pinStart)
        Reply $ctx @{ ok = $true; done = $done; bar = $pinBar; startPin = $pinStart; note = ($note -join '; ') } }
    } elseif ($path -eq '/stop') { if ($ctx.Request.Url.Query -notmatch 'upd=1') { $script:userStop = $true; $script:wPause = $true }; New-Item -ItemType File -Force -Path (Join-Path (Target) '.stop') | Out-Null; Reply $ctx @{ ok = $true }
    } else { Reply $ctx @{ ok = $false } }
  } catch { try { Reply $ctx @{ ok = $false; err = "$_" } } catch { } }
}
HLog "[끝] 도우미 문(8766)이 닫혀 끝남 (IsListening=$($L.IsListening))"
