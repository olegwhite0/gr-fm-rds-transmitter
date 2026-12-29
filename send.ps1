param(
    [Parameter(Position=0, Mandatory=$true)]
    [ValidateSet("ps","pty","rt","ta","tp","ms","pi","af1")]
    [string]$Command,

    [Parameter(Position=1, Mandatory=$true)]
    [string]$Value,

    [string]$HostName = "localhost",
    [int]$Port = 52001
)

$payload = ""
switch ($Command) {
    "pty" {
        $n = 0
        if (-not [int]::TryParse($Value, [ref]$n)) {
            Write-Error "PTY must be a number 0..31"
            exit 1
        }
        if ($n -lt 0 -or $n -gt 31) {
            Write-Error "PTY out of range 0..31"
            exit 1
        }
        $payload = "pty $n"
    }
    "ps" {
        if ($Value.Length -gt 8) {
            Write-Warning "PS longer than 8 chars ($($Value.Length)) - may be truncated"
        }
        $payload = "ps $Value"
    }
    "rt" {
        $payload = "text$Value"
    }
    "ta" {
        if ($Value.ToLower() -notin @("true","false")) {
            Write-Error "ta must be true or false"
            exit 1
        }
        $payload = "ta $($Value.ToLower())"
    }
    "tp" {
        if ($Value.ToLower() -notin @("true","false")) {
            Write-Error "tp must be true or false"
            exit 1
        }
        $payload = "tp $($Value.ToLower())"
    }
    "ms" {
        if ($Value.ToLower() -notin @("true","false")) {
            Write-Error "ms must be true or false"
            exit 1
        }
        $payload = "ms $($Value.ToLower())"
    }
    "pi" {
        $payload = "pi $Value"
    }
    "af1" {
        $payload = "af1 $Value"
    }
}

$client = New-Object System.Net.Sockets.TcpClient($HostName, $Port)
try {
    $stream = $client.GetStream()
    $bytes = [System.Text.Encoding]::ASCII.GetBytes($payload)
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.Flush()
    Write-Host "Sent: '$payload' -> ${HostName}:${Port}"
}
finally {
    $client.Close()
}