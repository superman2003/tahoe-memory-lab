# Read three Windows samples. Keep only numeric MiB averages in private/.
$ErrorActionPreference = 'Stop'
$folder = Join-Path $PSScriptRoot 'private'
if (Test-Path -LiteralPath $folder) {
    $item = Get-Item -LiteralPath $folder -Force
    if (!$item.PSIsContainer -or $item.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint)) {throw 'Invalid private directory.'}
} else { [void][IO.Directory]::CreateDirectory($folder) }
$destination = Join-Path $folder 'windows-mib'
if (Test-Path -LiteralPath $destination) {
    $previous = Get-Item -LiteralPath $destination -Force
    if ($previous.PSIsContainer -or $previous.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint) -or
        $previous.Length -gt 60 -or ([IO.File]::ReadAllText($destination).Trim() -notmatch '^[0-9]+ [0-9]+$')) {
        throw 'Existing file is not a numeric reference.'
    }
}
$measurements = foreach ($n in 1..3) {
    $os = Get-CimInstance Win32_OperatingSystem
    $total = [long]$os.TotalVisibleMemorySize
    $free = [long]$os.FreePhysicalMemory
    if ($total -le 0 -or $free -le 0 -or $free -gt $total) {throw 'Unexpected memory counter.'}
    [double]($total - $free) / 1024
    if ($n -lt 3) {Start-Sleep -Seconds 2}
}
$used = [long][math]::Round(($measurements | Measure-Object -Average).Average)
$visible = [long][math]::Round($total/1024)
[IO.File]::WriteAllText($destination,("$used $visible" + [Environment]::NewLine),[Text.UTF8Encoding]::new($false))
"Windows reference   {0:N2} GiB in use, {1:N2} GiB visible   {2:N1}%" -f ($used/1024),($visible/1024),(100*$used/$visible)
"Saved in private/windows-mib. The file contains only two numbers."
