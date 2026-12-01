param([string]$LocalIP='192.168.1.102', [string]$BoardIP='192.168.1.10')
$ErrorActionPreference='Stop'
$udp = [Net.Sockets.UdpClient]::new([Net.IPEndPoint]::new([Net.IPAddress]::Parse($LocalIP),0))
try {
    $udp.Connect($BoardIP,1234)
    $udp.Client.ReceiveTimeout=2500
    foreach ($length in 5,64,512) {
        $sent = [byte[]]::new($length)
        [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($sent)
        $matched = $false
        for ($i=0; $i -lt 3 -and !$matched; $i++) {
            [void]$udp.Send($sent,$sent.Length)
            $peer = [Net.IPEndPoint]::new([Net.IPAddress]::Any,0)
            try { $received = $udp.Receive([ref]$peer) }
            catch [Net.Sockets.SocketException] {
                if ($_.Exception.SocketErrorCode -eq 'TimedOut') { continue }
                throw
            }
            $matched = [Convert]::ToBase64String($sent) -ceq [Convert]::ToBase64String($received)
        }
        if (!$matched) { throw "No matching echo for $length bytes from $BoardIP" }
        Write-Output "PASS $length bytes from $peer"
    }
} finally { $udp.Close() }
