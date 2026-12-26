# Azure for Students : plateforme déployée et validée

Le déploiement réel du 26 décembre 2026 utilise Spain Central, une VM
Standard_B4as_v2 (4 vCPU / 16 GiB), k3s et deux disques persistants chiffrés
de 32 Go. Les 14 applications Argo CD sont Healthy/Synced après une véritable
désallocation et un redémarrage sans reconstruction.

- [Résultats réels, différences avec kind, preuves et limites](azure-results.md)
- [Démarrer, démontrer, désallouer et préparer le nettoyage](azure-demo.md)

Le code AWS et le cluster local sont conservés. La branche feat/azure-deployment
est publiée uniquement dans le fork autorisé ouma-bg/Gitops-Platform-Config.
Le compte connecté a Read sur le dépôt principal ; Write serait nécessaire
pour y publier (Settings → Collaborators → Add people par son propriétaire).
Le fork supprime ce besoin et aucune publication n'a modifié le dépôt principal.

## Protection financière

L'API confirme AzureForStudents_2018-01-01, Enabled et spendingLimit On.
Le solde initial était 100/100 USD, expiration le 26/12/2027. Aucun moyen de
paiement personnel, offre PAYG ou service Marketplace payant n'a été ajouté.
Ne jamais retirer cette limite ni épuiser les crédits : la suspension affecterait
la disponibilité et la conservation jusqu'à la soutenance.

| Durée, 4 h facturées/jour | Consommation prévue | Avec marge de 20 USD |
|---|---:|---:|
| 30 jours | 32,59 USD | 52,59 USD |
| 45 jours | 48,89 USD | 68,89 USD |

Tarifs Spain Central : VM 0,196 USD/h, IPv4 Standard 0,005 USD/h,
deux E4 LRS 32 Go à 2,40 USD/mois chacun, provision Disk Mount
0,337339 USD/disque/mois. Les opérations sont en supplément (0,002 USD/10 000).
Disques proratisés sur une base indicative de 30 jours, sans compter de gratuité.
À 45 jours, 24 h/24 coûterait 225,29 USD hors marge et ne convient pas.
Source : [API Microsoft Retail Prices](https://prices.azure.com/api/retail/prices).

La désallocation automatique utilise une identité managée limitée à sa VM et
deux timers : cumul quotidien persistant avec seuil 3 h 45 (15 minutes réservées
à la transition Azure) et secours à quatre heures après chaque boot. Un budget
d'alerte de 80 USD est configuré. Une alerte n'est pas un plafond technique.
Contrôler le crédit après propagation des coûts et avant toute prolongation
au-delà de 45 jours. Les disques et l'IP consomment des crédits hors fonctionnement.

## Ressources et choix techniques

Le plan initial approuvé a créé 12 objets Terraform, sans modification ni
destruction. L'identité de la VM, un rôle personnalisé et son attribution ont
ensuite permis l'arrêt autonome demandé, sans service d'automatisation payant.
Le bootstrap Kubernetes a créé cinq objets Terraform pour Argo CD et le secret
Grafana. Le budget est configuré via l'API Consumption, indépendamment des états.

Spain Central est autorisée. Les quotas initiaux étaient 0/6 vCPU régionaux et
0/10 Basv2, suffisants pour quatre vCPU. Les anciennes B2s/B2ms étaient restreintes.
Une capacité immédiate lors de chaque redémarrage n'est pas garantie.

k3s permet un seul nœud et un coût maîtrisé. AKS Free laisse les nœuds, disques et
réseau payants et ajoute les contraintes du pool système ; il n'est pas déployé.
Le profil Azure ne fournit aucune haute disponibilité, même avec sept réplicas.

## Accès et secrets

NSG : SSH depuis l'administrateur /32, ports k3s uniquement en interne. API,
applications et monitoring sans accès public direct. Tunnels liés à 127.0.0.1.
Clé hôte obtenue par Run Command avant SSH. Les Secrets k3s sont chiffrés et les
disques utilisent EncryptionAtRestWithPlatformKey. Le jeton k3s, les états, plans,
clés, kubeconfig et jetons CLI restent privés. Le ZIP public ne les contient pas.

Le code partagé local/AWS garde son comportement. La seule correction partagée
hors configuration Azure est l'indentation YAML du fichier SLO, vérifiée comme
sémantiquement identique. Le traitement des séries 5xx absentes reste un patch
spécifique à Azure. Les neuf jobs de CI, y compris les piles AWS/local, réussissent.
