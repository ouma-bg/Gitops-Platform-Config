# Azure for Students : étude et préparation du déploiement

## État réel au 26 décembre 2026

Branche `feat/azure-deployment`, dans un worktree séparé. La branche AWS est
conservée dans le commit local 1cbdd11 ; aucun push n'a été effectué. Les fichiers
de la plateforme locale, les manifests d'origine et le code AWS sont conservés.

Azure for Students est activé : 100 USD disponibles, expiration le 26/12/2027.
Azure CLI est authentifiée ; l'API confirme Enabled, AzureForStudents_2018-01-01
et spendingLimit On. Le portail indique Owner et les permissions effectives
permettent la gestion. Aucune carte, conversion PAYG ou ressource facturable
n'a été créée. Compute et Network ont été enregistrés pour lire les quotas.

Le plan authentifié est enregistré : 12 ajouts, aucune modification ni destruction.
Profil retenu : Spain Central, Standard_B4as_v2, 4 vCPU / 16 GiB, un nœud k3s.
Quota régional : 0/6 vCPU ; famille Basv2 : 0/10. Le SKU n'a pas de restriction
Location ; zone 1 restreinte, aucune zone n'est imposée. La capacité au moment
de l'application n'est pas garantie par le catalogue ni par Terraform plan.
Les cinq régions autorisées sont germanywestcentral, denmarkeast, austriaeast,
belgiumcentral et spaincentral. West Europe n'est pas retenue.

Sources : [conditions étudiant](https://learn.microsoft.com/en-us/azure/education-hub/access-education-hub),
[épuisement des crédits](https://learn.microsoft.com/en-us/azure/cost-management-billing/manage/azurestudents-subscription-disabled),
[limite de dépenses](https://learn.microsoft.com/en-us/azure/cost-management-billing/manage/spending-limit).
Ne jamais retirer cette limite, ajouter une carte, sélectionner PAYG, un plan de
support payant ou une offre Marketplace facturée séparément. Une simple alerte
budgétaire ne remplace pas la limite de dépenses. Une désactivation à épuisement
du crédit compromet la conservation : garder une marge et vérifier l'expiration.

## k3s sur VM ou AKS

| Sujet | k3s sur VM Azure | AKS Free |
|---|---|---|
| Gestion Kubernetes | Installation et maintenance à notre charge | Plan de contrôle géré, sans SLA dans Free |
| Facturation des crédits | VM, disques, IPv4, opérations et transferts | Nœuds, disques, réseau et services annexes restent payants |
| Profil minimal étudié | Une B2s, 2 vCPU/4 GiB ; B2ms 8 GiB si capacité nécessaire | Pool système, SKU et quotas propres à AKS |
| Contraintes de taille | Dépend du SKU réellement attribuable | La page use-system-pools consultée exige 2 nœuds et 4 vCPU/4 Go par SKU, sans série B ; d'autres pages affichent des minimums différents |
| Persistance hors utilisation | Désallocation des VM et conservation des disques gérés | Arrêt du cluster possible selon ses restrictions, avec coûts résiduels à vérifier |
| Adéquation aux 100 USD | Option privilégiée pour maîtriser taille et durée | Pas retenu avant confirmation des quotas et chiffrage complet |

[Tarification AKS](https://azure.microsoft.com/en-us/pricing/details/kubernetes-service/),
[contraintes pool système](https://learn.microsoft.com/en-us/azure/aks/use-system-pools).
Le minimum réellement accepté devra être vérifié dans la région et l'abonnement.
Aucun cluster AKS n'a été créé ni présenté comme gratuit dans son ensemble.

## Infrastructure préparée

Terraform AzureRM 4.x, deux étapes : `azure/01-cluster` puis `azure/02-bootstrap`.
Un resource group, VNet 10.30.0.0/16, subnet 10.30.1.0/24, NSG, IP publique
Standard de sortie, NIC privée fixe, VM Ubuntu 22.04, disque OS géré de 32 Go,
disque de données géré de 32 Go et extension k3s sont déclarés. Le nombre de
nœuds est paramétrable ; le profil initial n'a qu'un serveur, donc aucune HA.

Le NSG autorise SSH depuis l'IPv4 administrateur /32 et les seuls ports k3s entre
nœuds. L'API Kubernetes, Argo CD et l'application n'ont aucune entrée publique.
Une clé SSH dédiée et la vérification de la clé hôte sont nécessaires. Un tunnel
SSH donne accès au kubeconfig Azure distinct sur 127.0.0.1:16444. Aucun contexte
kind ou AWS par défaut n'est modifié.

Le subnet désactive la sortie implicite et chaque NIC a une IPv4 explicite :
pas de NAT Gateway, Load Balancer ou Bastion dans le profil initial. Microsoft
requiert une sortie explicite pour les nouveaux réseaux concernés par le
changement de 2026 : [sortie Internet](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/default-outbound-access).

Les disques gérés utilisent le chiffrement Azure au repos. Le bootstrap monte
le disque de données sur /var/lib/rancher, sans reformater un disque reconnu.
k3s et son stockage local résident sur ce montage ; l'unité systemd en dépend.
Le disque OS reste également persistant. Aucun état Kubernetes n'est placé sur
le disque temporaire Azure. Le jeton k3s est sensible et présent dans l'état
Terraform : état, plans, clés et kubeconfig doivent rester privés.

Des protections prevent_destroy couvrent VM, disque de données et resource group.
La suppression du disque OS par défaut du provider est désactivée. Ces mesures
ne remplacent pas une sauvegarde. Aucun test réel de persistance n'a encore eu lieu.

## Budget : au moins 30 jours, enveloppe de calcul 45 jours

Tarifs Microsoft Retail Prices API, Spain Central, Linux à la demande :
VM 0,196 USD/h ; deux disques E4 LRS 32 Go à 2,40 USD/mois chacun ;
IPv4 Standard 0,005 USD/h. Provision conservatrice Disk Mount :
0,337339 USD/mois par disque. Opérations : 0,002 USD/10 000, en supplément.

| Durée | VM 4 h/jour, désallouée ensuite | Avec marge de 20 USD | VM 24 h/24, hors marge |
|---|---:|---:|---:|
| 30 jours | 32,59 USD | 52,59 USD | 150,19 USD |
| 45 jours | 48,89 USD | 68,89 USD | 225,29 USD |

Formule : jours × heures actives × 0,196 + jours × 24 × 0,005
+ 2 × (2,40 + 0,337339) × jours / 30.
La marge couvre opérations disque, trafic, diagnostics et temps supplémentaire ;
ce n'est pas un plafond technique. À 45 jours, environ 31,11 USD restent après
consommation de toute cette marge. Surveiller les coûts réels après installation.
Le fonctionnement permanent est incompatible avec les 100 USD.
La VM doit être désallouée après utilisation ; ce profil ne comprend pas encore
de planning automatique. Les disques et l'IP persistent et consomment des crédits.
Au-delà de 45 jours, recalcul obligatoire. Ne jamais épuiser le crédit : la
suspension de l'abonnement compromettrait la disponibilité jusqu'à la soutenance.
Source : [API tarifaire Microsoft](https://prices.azure.com/api/retail/prices).

## GitOps et profils de capacité

Le bootstrap réutilise le module Argo CD existant et suit `clusters/azure` sur
`feat/azure-deployment`. Une publication de cette branche nécessite d'abord
l'accord utilisateur et les droits sur le dépôt. Ne pas appliquer une racine
GitOps qui pointe vers une branche encore uniquement locale.

Les permissions GitHub du compte CLI connecté ont été lues : pull=true et
push=false sur le dépôt principal. Avant publication, le propriétaire devra
attribuer l'accès ou approuver une autre destination. Dans ce dernier cas, mettre
à jour les URL des applications enfants et les sourceRepos des AppProjects,
ainsi que la variable du bootstrap. Aucun fork, push ou PR n'a été créé.

Les overlays Azure réutilisent dev/staging/prod et l'image GHCR signée par le CI.
GitHub Actions et l'identité Cosign du workflow main restent inchangés. Le profil
initial conserve HPA, PDB, probes, PSA restricted et NetworkPolicies. Il retire
HTTPRoute et ServiceMonitor tant que leurs contrôleurs ne sont pas sélectionnés.
L'accès de démonstration passe par tunnel et port-forward local.

Deux profils optionnels réutilisent les déclarations existantes :

- `clusters/azure/addons/security` : Kyverno et politiques de signature/SBOM,
  sans modification de leur identité de confiance.
- `clusters/azure/addons/monitoring` : Prometheus, Grafana, Alertmanager, Loki,
  Alloy, dashboards, règles et ServiceMonitors par environnement. StorageClass
  local-path, rétention 24 h et volumes réduits. Alertmanager conserve les alertes
  dans son UI ; aucun webhook Discord local chiffré pour un autre cluster n'est réutilisé.

Ces profils ne sont pas sélectionnés dans la racine initiale. Mesurer CPU/RAM et
les requêtes avant de les activer ; le nœud 16 GiB retenu doit être mesuré avant activation complète. Pour le monitoring, activer enable_monitoring_secret dans le
bootstrap afin de générer le secret Grafana propre à Azure, puis revoir son plan.
Ni admission Kyverno, ni alertes, ni logs centralisés ne sont déclarés validés.

## Plan authentifié et approbation

Init/validate et les contrôles statiques sont réussis. Le plan authentifié
est sauvegardé avec 12 ajouts : groupe de ressources, VNet, subnet, NSG et son
association, IP, NIC, VM avec disque OS, disque de données et attachement,
extension k3s et jeton aléatoire local. Aucun apply exécuté.
Le plan binaire et les variables restent privés, hors publication.
La version locale et AWS est conservée ; branche feat/azure-deployment.
L'approbation explicite du plan est nécessaire avant création facturable.
La publication GitHub exige également un accord distinct et des droits adaptés.

## Désallocation et redémarrage, après déploiement approuvé

Utiliser `terraform/scripts/azure-power.ps1` avec l'ID d'abonnement vérifié et
l'action Status, Start ou Deallocate. Le script affiche une confirmation avant
les mutations ; aucune de ces actions n'a été exécutée sur des VM Azure.

Ne pas confondre un shutdown dans Linux et la désallocation Azure : seuls les
états facturés corrects doivent servir au budget. Disques et IP restent payants
en crédits même hors fonctionnement. [États et facturation](https://learn.microsoft.com/en-us/azure/virtual-machines/states-billing),
[disques gérés et temporaires](https://learn.microsoft.com/en-us/azure/virtual-machines/managed-disks-overview).

Le test requis est : preuve de l'état Argo et des volumes, désallocation approuvée,
preuve de l'état désalloué, redémarrage, reconnexion SSH, mêmes IDs de VM/disques,
nœuds Ready, mêmes ressources/persistance et application Healthy/Synced sans
réinstallation ni réapplication de Terraform. Une capacité de redémarrage
immédiate n'est pas garantie en cas de pénurie régionale après désallocation.

## Tests et livrables restant à réaliser

Après approbation : k3s Ready, Argo CD Synced/Healthy, HTTP par environnement,
nouveau digest signé, self-healing, rollback Git et remplacement de pod. Après
sélection des add-ons : admissions acceptées/refusées, métriques, logs, alertes.
Conserver captures et résultats réels expurgés. Les originaux du rapport et de
la présentation ne sont pas modifiés pour annoncer un déploiement inexistant ;
leurs copies finales seront mises à jour après validation réelle.

Nettoyage uniquement après accord : sauvegarder les données, afficher le plan de
destruction et lever les protections prevent_destroy de manière délibérée. Vérifier
les disques OS conservés par le provider et les IP restantes pour éviter une
consommation résiduelle. Ne jamais supprimer le cluster local ni les fichiers AWS.
