param([Parameter(Mandatory)][string]$SubscriptionId,
      [string]$Location='spaincentral',
      [Parameter(Mandatory)][string]$EvidenceDirectory)
$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Force $EvidenceDirectory | Out-Null
function Read-AzureJson {
  param([string]$Name,[string[]]$Arguments)
  $raw = & az @Arguments --only-show-errors --output json
  if($LASTEXITCODE -ne 0){ throw "Read-only Azure check failed: $Name" }
  $data = $raw | ConvertFrom-Json
  $raw | Set-Content -LiteralPath (Join-Path $EvidenceDirectory "$Name.json")
  return $data
}
$account = Read-AzureJson -Name identity -Arguments @('account','show','--subscription',$SubscriptionId)
if($account.id -ne $SubscriptionId -or $account.state -ne 'Enabled'){throw 'Unexpected or disabled subscription; stop'}
$policy = Read-AzureJson -Name subscription -Arguments @('rest','--method','get','--url',"https://management.azure.com/subscriptions/$SubscriptionId`?api-version=2022-12-01")
if($policy.subscriptionPolicies.spendingLimit -ne 'On'){throw 'Spending limit not verified On; stop before any creation'}
# Do not infer the Students offer from its display name. Check the actual offer,
# credit balance and expiry in Education Hub/Sponsorships before enabling TF.
$null = Read-AzureJson -Name locations -Arguments @('rest','--method','get','--url',"https://management.azure.com/subscriptions/$SubscriptionId/locations?api-version=2022-12-01")
$null = Read-AzureJson -Name quota -Arguments @('vm','list-usage','--subscription',$SubscriptionId,'--location',$Location)
$null = Read-AzureJson -Name sku -Arguments @('vm','list-skus','--subscription',$SubscriptionId,'--location',$Location,'--size','Standard_B4as_v2','--all')
$null = Read-AzureJson -Name policies -Arguments @('policy','assignment','list','--scope',"/subscriptions/$SubscriptionId")
$null = Read-AzureJson -Name compute-provider -Arguments @('provider','show','--subscription',$SubscriptionId,'--namespace','Microsoft.Compute')
$null = Read-AzureJson -Name network-provider -Arguments @('provider','show','--subscription',$SubscriptionId,'--namespace','Microsoft.Network')
Write-Host 'Read-only checks saved. Students offer, actual credits and expiry still require portal evidence.'
