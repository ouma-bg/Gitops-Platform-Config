# Démonstration Azure sans reconstruction

La VM est normalement désallouée après utilisation. Ses disques et configurations
restent présents. Ne pas relancer Terraform pour une séance ordinaire.

## Démarrer depuis cet environnement de travail Windows

```powershell
. ./work/Activate-AzureTools.ps1
$private = (Resolve-Path work/private).Path
./work/Gitops-Platform-Config-Azure/terraform/scripts/azure-demo.ps1 `
  -PrivateDirectory $private -StartVm
```

Azure CLI peut demander une authentification personnelle si sa session a expiré.
Utiliser exclusivement l'abonnement Students. Ne pas ajouter de carte ni de PAYG.
Les fichiers azure-gitops, azure-known-hosts et azure.kubeconfig sont privés et ne
se trouvent pas dans le dépôt ou le ZIP public. Ne pas les perdre : conserver une
copie privée sécurisée de ces fichiers et des deux états Terraform. Aucun secret
ne doit être envoyé dans le chat ou publié.

Si l'adresse IP de l'administrateur change, l'accès SSH peut être refusé : vérifier
la nouvelle adresse /32 et revoir uniquement la règle NSG via un plan Terraform.
Ne pas ouvrir SSH à Internet. La clé hôte existante a été vérifiée via Run Command.

Ouvrir les adresses locales, accessibles par le tunnel chiffré :

| Interface | Adresse |
|---|---|
| Application dev | http://127.0.0.1:18080/dashboard |
| Application staging | http://127.0.0.1:18081/dashboard |
| Application prod | http://127.0.0.1:18082/dashboard |
| Grafana | http://127.0.0.1:13000 |
| Prometheus | http://127.0.0.1:19090 |
| Alertmanager | http://127.0.0.1:19093 |

Les identifiants Grafana proviennent du Secret grafana-admin dans monitoring.
Le certificat Argo CD est auto-signé ; le port 18443 conserve ce TLS existant.
Ne pas contourner automatiquement les avertissements du navigateur. Pour la
preuve Argo, les commandes Kubernetes ci-dessous suffisent sans ouvrir l'UI.

## Séquence devant le professeur

```powershell
$k = @('--kubeconfig', "$private/azure.kubeconfig", '--context', 'gitops-azure')
kubectl @k get nodes -o wide
kubectl @k get applications -n argocd -o wide
kubectl @k get deployments,hpa,services -n dev
kubectl @k get deployments,hpa,services -n staging
kubectl @k get deployments,hpa,services -n prod
kubectl @k get validatingpolicies,imagevalidatingpolicies
kubectl @k get pvc -A
kubectl @k top nodes
```

Montrer le dashboard applicatif, le dashboard Grafana SLO et les logs Loki.
Les SLO longs ne disposent que de l'historique réellement collecté.
Dans Prometheus, chercher `up{job="sample-microservice"}` et vérifier les trois
namespaces. Alertmanager contient les alertes locales, sans webhook Discord.

Pour le test GitOps, consulter les commits 968b5ac et d3d5562 dans le fork :
l'autre digest signé a été déployé, puis git revert a restauré l'image initiale.
Pour rejouer, créer de nouveaux commits exclusivement sur le fork autorisé,
vérifier leurs signatures/SBOM et suivre les Applications ; ne pas modifier le
dépôt principal. Ne jamais détruire le cluster local pendant la soutenance.

## Fin de séance

```powershell
./work/Gitops-Platform-Config-Azure/terraform/scripts/azure-power.ps1 `
  -SubscriptionId 4b3bf7a5-d8d6-42da-a144-a38726fe437a -Action Deallocate
./work/Gitops-Platform-Config-Azure/terraform/scripts/azure-power.ps1 `
  -SubscriptionId 4b3bf7a5-d8d6-42da-a144-a38726fe437a -Action Status
```

Attendre PowerState/deallocated. Un arrêt Linux simple peut laisser la VM allouée.
Les timers protègent aussi contre l'oubli : contrôle quotidien cumulatif chaque
minute, seuil 3 h 45 pour réserver la transition Azure, et secours après quatre
heures de boot. Le cumul persiste entre démarrages sur le disque de données.
Un démarrage supplémentaire ne donne pas quatre heures supplémentaires le même
jour UTC. Le délai réel d'arrêt Azure reste asynchrone et doit être surveillé.

## Nettoyage après la soutenance, uniquement après nouvel accord

1. Exporter les preuves et sauvegardes privées nécessaires.
2. Désallouer et vérifier les ressources appartenant à rg-gitops-azure.
3. Préparer un plan de destruction et le soumettre avant application.
4. Lever délibérément les prevent_destroy uniquement après accord explicite.
5. Détruire d'abord le bootstrap puis l'infrastructure via leurs états respectifs.
6. Vérifier séparément les disques OS conservés, IP, budget et rôle personnalisé.
7. Ne supprimer ni le cluster local, ni le code AWS, ni les dépôts sources.

Aucune commande de destruction automatique n'est incluse dans cette démonstration.
