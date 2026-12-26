param([Parameter(Mandatory)][string]$ServerIp,
      [Parameter(Mandatory)][string]$PrivateKeyPath,
      [Parameter(Mandatory)][string]$KnownHostsPath,
      [string]$OutputPath="$env:USERPROFILE\.kube\gitops-azure")
$ErrorActionPreference='Stop'
if(Test-Path -LiteralPath $OutputPath){throw 'Refusing to overwrite an existing kubeconfig'}
if(-not(Test-Path -LiteralPath $KnownHostsPath)){throw 'Verify the SSH host key through Azure Run Command before connecting'}
# Store stdout only in memory; never print client certificates or private keys.
$content=ssh -i $PrivateKeyPath -o BatchMode=yes -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$KnownHostsPath" "azureadmin@$ServerIp" 'sudo cat /etc/rancher/k3s/k3s.yaml'
if($LASTEXITCODE -ne 0){throw 'Authenticated SSH kubeconfig retrieval failed'}
$text=($content -join "`n").Replace('https://127.0.0.1:6443','https://127.0.0.1:16444') -replace ': default(?=\s|$)', ': gitops-azure'
if($text -notmatch 'certificate-authority-data:'){throw 'No valid kubeconfig returned'}
New-Item -ItemType Directory -Force (Split-Path -Parent $OutputPath) | Out-Null
[IO.File]::WriteAllText($OutputPath,'')
$identity=[Security.Principal.WindowsIdentity]::GetCurrent().Name
icacls $OutputPath /inheritance:r /grant:r "${identity}:F" 'SYSTEM:F' | Out-Null
if($LASTEXITCODE -ne 0){throw 'Could not protect kubeconfig; no credentials written'}
[IO.File]::WriteAllText($OutputPath,$text)
Write-Host 'Isolated Azure kubeconfig saved. Start an SSH tunnel on 127.0.0.1:16444.'
