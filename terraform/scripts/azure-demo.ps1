[CmdletBinding()]
param([Parameter(Mandatory)][string]$PrivateDirectory,
      [string]$ServerIp,
      [switch]$StartVm)
$ErrorActionPreference='Stop'
$SubscriptionId='4b3bf7a5-d8d6-42da-a144-a38726fe437a'
$PrivateDirectory=(Resolve-Path $PrivateDirectory).Path
if($StartVm){ & "$PSScriptRoot/azure-power.ps1" -SubscriptionId $SubscriptionId -Action Start -Confirm:$false }
if(!$ServerIp){$ServerIp=az network public-ip show --subscription $SubscriptionId -g rg-gitops-azure -n pip-gitops-azure-0 --query ipAddress -o tsv}
$key=Join-Path $PrivateDirectory 'azure-gitops'
$known=Join-Path $PrivateDirectory 'azure-known-hosts'
$config=Join-Path $PrivateDirectory 'azure.kubeconfig'
foreach($file in @($key,$known,$config)){if(!(Test-Path $file)){throw "Required private session file missing: $file"}}
function Free-OwnPort([int]$Port){
  foreach($owner in @(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue|Select-Object -ExpandProperty OwningProcess -Unique)){
    $process=Get-CimInstance Win32_Process -Filter "ProcessId=$owner"
    if($process.CommandLine -notmatch [regex]::Escape($PrivateDirectory)){throw "Port $Port belongs to another application; stop"}
    Stop-Process -Id $owner -Force
  }
}
Free-OwnPort 16444
$sshArgs=@('-N','-L','127.0.0.1:16444:127.0.0.1:6443','-i',$key,'-o','BatchMode=yes','-o','StrictHostKeyChecking=yes','-o',"UserKnownHostsFile=$known",'-o','ExitOnForwardFailure=yes',"azureadmin@$ServerIp")
Start-Process ssh.exe -ArgumentList $sshArgs -WindowStyle Hidden -RedirectStandardError (Join-Path $PrivateDirectory 'azure-tunnel-error.txt')|Out-Null
kubectl --kubeconfig $config --context gitops-azure wait --for=condition=Ready node/gitops-azure-0 --timeout=180s
if($LASTEXITCODE -ne 0){throw 'Azure cluster unavailable; inspect the SSH tunnel and administrator /32'}
$routes=@(@('dev','sample-microservice',18080,80),@('staging','sample-microservice',18081,80),@('prod','sample-microservice',18082,80),@('monitoring','monitoring-grafana',13000,80),@('monitoring','monitoring-kube-prometheus-prometheus',19090,9090),@('monitoring','loki',13100,3100),@('monitoring','monitoring-kube-prometheus-alertmanager',19093,9093),@('argocd','argocd-server',18443,443))
foreach($route in $routes){
  Free-OwnPort $route[2]
  $args=@('--kubeconfig',$config,'--context','gitops-azure','-n',$route[0],'port-forward','--address','127.0.0.1',"svc/$($route[1])","$($route[2]):$($route[3])")
  Start-Process kubectl.exe -ArgumentList $args -WindowStyle Hidden -RedirectStandardError (Join-Path $PrivateDirectory "forward-$($route[2]).error.txt") -RedirectStandardOutput (Join-Path $PrivateDirectory "forward-$($route[2]).txt")|Out-Null
}
Write-Host 'Azure access: dev 18080, staging 18081, prod 18082, Grafana 13000, Prometheus 19090, Alertmanager 19093 (127.0.0.1 only).'
Write-Host 'Argo CD 18443 uses its original self-signed TLS certificate. Do not bypass browser security warnings automatically.'
