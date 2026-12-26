[CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
param([Parameter(Mandatory)][string]$SubscriptionId,
      [string]$ResourceGroup='rg-gitops-azure',
      [ValidateSet('Status','Start','Deallocate')][string]$Action='Status')
$ErrorActionPreference='Stop'
$account=az account show --subscription $SubscriptionId --output json --only-show-errors | ConvertFrom-Json
if($LASTEXITCODE -ne 0 -or $account.id -ne $SubscriptionId){throw 'Azure subscription mismatch'}
$nodes=az vm list --subscription $SubscriptionId --resource-group $ResourceGroup --output json --only-show-errors | ConvertFrom-Json
if($LASTEXITCODE -ne 0 -or @($nodes).Count -eq 0){throw 'No project VMs found'}
foreach($node in ($nodes | Sort-Object name)){
  if($node.tags.Project -ne 'gitops-platform'){throw 'Resource group includes an unexpected VM; stop'}
  if($Action -eq 'Status'){
    az vm get-instance-view --subscription $SubscriptionId --resource-group $ResourceGroup --name $node.name --query 'instanceView.statuses' --output table
  } elseif($PSCmdlet.ShouldProcess("$SubscriptionId/$ResourceGroup/$($node.name)",$Action)){
    if($Action -eq 'Start'){
      $policy=az rest --method get --url "https://management.azure.com/subscriptions/$SubscriptionId`?api-version=2022-12-01" --output json --only-show-errors | ConvertFrom-Json
      if($LASTEXITCODE -ne 0 -or $policy.subscriptionPolicies.spendingLimit -ne 'On' -or $policy.subscriptionPolicies.quotaId -ne 'AzureForStudents_2018-01-01'){throw 'Students financial guard failed'}
      $budget=az rest --method get --url "https://management.azure.com/subscriptions/$SubscriptionId/providers/Microsoft.Consumption/budgets/gitops-academic-credit-guard?api-version=2024-08-01" --query properties.currentSpend --output json --only-show-errors | ConvertFrom-Json
      if($LASTEXITCODE -ne 0){throw 'Cannot read the academic budget; refusing to start'}
      if($null -ne $budget -and $budget.amount -ge 80){throw 'Reserve guard: observed consumption reached USD 80; do not start'}
      # The installed systemd timer fires four hours after every VM boot.
      # A self-scoped managed identity calls ARM deallocate; no user token is
      # stored on the VM and Spain Central's unsupported schedules are avoided.
      if(-not $node.identity.principalId){throw 'Self-deallocation identity missing; refusing to start'}
      az vm start --subscription $SubscriptionId --resource-group $ResourceGroup --name $node.name --only-show-errors
    } else {
      # OS and managed data disks remain allocated and continue consuming credit.
      az vm deallocate --subscription $SubscriptionId --resource-group $ResourceGroup --name $node.name --only-show-errors
    }
    if($LASTEXITCODE -ne 0){throw 'VM action failed; inspect state before continuing'}
  }
}
