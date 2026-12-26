param([Parameter(Mandatory)][string]$InstanceId,
      [string]$Region = 'us-east-1',
      [string]$Profile = 'academy',
      [string]$OutputPath = "$env:USERPROFILE\.kube\gitops-aws")
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputPath) { throw 'Output already exists. Choose a new dedicated AWS kubeconfig path.' }
$parameters = '{"commands":["test -s /etc/rancher/k3s/k3s.yaml && cat /etc/rancher/k3s/k3s.yaml"]}'
# Certificate and key material must never be written to the terminal or evidence.
$commandId = aws ssm send-command --region $Region --profile $Profile --instance-ids $InstanceId --document-name AWS-RunShellScript --parameters $parameters --query Command.CommandId --output text
if ($LASTEXITCODE -ne 0) { throw 'SSM command submission failed' }
aws ssm wait command-executed --region $Region --profile $Profile --command-id $commandId --instance-id $InstanceId
if ($LASTEXITCODE -ne 0) { throw 'SSM command did not succeed; check cloud-init and k3s without printing credentials' }
$result = aws ssm get-command-invocation --region $Region --profile $Profile --command-id $commandId --instance-id $InstanceId --output json | ConvertFrom-Json
if ($LASTEXITCODE -ne 0 -or $result.Status -ne 'Success' -or $result.StandardOutputContent -notmatch 'certificate-authority-data:') { throw 'No valid kubeconfig returned' }
$text = $result.StandardOutputContent.Replace('https://127.0.0.1:6443','https://127.0.0.1:16443') -replace ': default(?=\s|$)', ': gitops-aws'
$parent = Split-Path -Parent $OutputPath
New-Item -ItemType Directory -Path $parent -Force | Out-Null
[IO.File]::WriteAllText($OutputPath, '')
$identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
icacls $OutputPath /inheritance:r /grant:r "${identity}:F" 'SYSTEM:F' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Could not protect kubeconfig ACL; no credentials written' }
[IO.File]::WriteAllText($OutputPath, $text)
Write-Host "AWS-only kubeconfig saved. Start the SSM tunnel on local port 16443."
