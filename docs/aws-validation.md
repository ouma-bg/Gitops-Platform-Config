# AWS Academy : état de validation et procédure

## Blocage de persistance confirmé

Le sandbox Cloud Developing a été vérifié mais est exclu : il supprime les
ressources à l'expiration de session. Voir [les accès vérifiés et les solutions
académiques persistantes](aws-academic-access.md). Aucun déploiement AWS n'a été
exécuté. Le verrou persistent_environment_confirmed reste false.

## État réel

La branche `feat/aws-deployment-validation` part de `origin/feat/phase8-aws`
(`453fa92`). Les trois dépôts ont été clonés et examinés : configuration GitOps,
Sample-Microservice (Dockerfile et pipeline CI) et documentation. Le rapport et
la présentation fournis décrivent AWS comme du code livré, à valider.

Validé sur le poste : init et validate des deux étapes Terraform, rendu Kustomize
des trois environnements AWS et de la racine, signature Cosign et attestation
CycloneDX du digest partagé avec main :
`sha256:57a8458fc248f6fc1f2d8596b90a7b084bec58b36397f85196d974efa30e4095`.

L'identité STS Academy, LabInstanceProfile/LabRole, l'inventaire EC2/EBS et la
lecture AMI ont ensuite été vérifiés réellement. Aucun EC2 ni volume EBS présent.
Les API Service Quotas et AWS Budgets sont refusées. Le budget Vocareum affichait
0 USD utilisés sur 40 USD. Le plan complet a réussi (9 ajouts, aucune modification
ou suppression), mais vise le sandbox temporaire exclu : il a été archivé hors du
répertoire Terraform et ne doit pas être appliqué.

Le compte persistant adéquat, son financement, sa durée, ses quotas et son plan
restent à vérifier. EC2, SSM opérationnel, k3s Ready, Argo CD, disponibilité et
résilience ne sont pas déployés ni testés sur AWS. Les preuves locales restent
hors Git dans les livrables ; aucun résultat de déploiement n'est revendiqué.

## Corrections préparées

| Défaut observé | Correction |
|---|---|
| AWS absent de main | Réutilisation de la branche AWS existante |
| Ancien manifest applicatif sur phase8 | Restauration du manifest actuellement publié sur main |
| Applications enfants suivent main | Applications AWS dédiées suivant la branche de validation |
| HTTPRoute sans Gateway ni contrôleur | Retrait dans les seuls overlays AWS ; accès de démonstration par tunnel |
| ServiceMonitor sans Prometheus | Retrait dans AWS ; pas de faux monitoring annoncé |
| EIP et API publique dans le bootstrap | Tunnel SSM, aucune entrée publique et aucune EIP |
| Tous ports autorisés entre nœuds | TCP 6443/10250 et UDP 8472 limités au SG des nœuds |
| Provisioner bash obligatoire sur Windows | Récupération kubeconfig séparée et script PowerShell |
| Suppression implicite du kubeconfig au destroy | Retrait du provisioner de suppression locale |
| Fin de session supposée supprimer AWS | Conservation des états et inventaire avant nettoyage |
| Coût ne comptant qu'une IPv4 | Trois adresses IPv4 publiques comptées |
| t3 Unlimited potentiellement facturé | CPU Standard explicite ; débit CPU à mesurer |

La release k3s `v1.37.4+k3s1` existe dans le dépôt officiel. Les charts Argo CD
`10.20.12` et argocd-apps `2.0.10` existent dans l'index officiel. La compatibilité
d'exécution de cette combinaison reste à prouver.

## Accès sécurisé au Learner Lab

1. Démarrer le lab, relever les crédits, les régions et les limites EC2 autorisés.
2. Copier les trois champs temporaires AWS Details dans `~/.aws/credentials`,
   sous `[academy]` : access key, secret key et session token. Aucun secret dans
   chat, tfvars, commande journalisée ou GitHub. Protéger ce fichier par ACL.
3. Installer Terraform >= 1.7, AWS CLI, plugin Session Manager et kubectl.
   Python/boto3 permettent le script de contrôle fourni. PowerShell 7 recommandé.
4. Définir AWS_PROFILE=academy et la région autorisée, puis exécuter :

```powershell
aws sts get-caller-identity --profile academy
python terraform/scripts/aws-preflight.py --profile academy --region us-east-1 --out <CHEMIN_PRIVE_HORS_GIT>/aws-preflight.json
```

Un refus d'une API de lecture est un contrôle non vérifié. Les lectures réussies
ne prouvent pas les droits de création ou PassRole. Confirmer le profil existant
LabInstanceProfile et le budget dans Academy ; ne créer aucun rôle IAM.
L'inventaire fourni est initial : paginer les réponses avant de certifier la
capacité disponible à l'échelle de tout le compte.

## Plan et coût prévisionnel

Par défaut : VPC, un subnet public, Internet Gateway, table de routage et
association, SG, deux EC2 t3.small (un serveur et un worker), deux volumes
racine gp3 chiffrés de 20 Go, et un jeton aléatoire Terraform. Aucun NAT,
LoadBalancer ou EIP. Sortie Internet via deux IPv4 publiques consommant des crédits.

| Poste | Hypothèse Linux us-east-1 à confirmer | USD/h |
|---|---|---:|
| EC2 | 2 × 0,0208 | 0,0416 |
| IPv4 publiques | 2 × 0,005 | 0,0100 |
| gp3 | 40 Go × 0,08 USD/mois / 730 h | 0,0044 |
| Total indicatif | Hors transferts et taxes | 0,0560 |

Environ 0,22 USD/4 h ou 1,34 USD/24 h ; ce n'est pas un devis ni un relevé de
crédits Academy. EBS peut rester facturé après arrêt des EC2. Sources :
[EC2 T3](https://aws.amazon.com/ec2/instance-types/t3/),
[IPv4](https://aws.amazon.com/vpc/pricing/), [EBS](https://aws.amazon.com/ebs/pricing/).

```powershell
cd terraform/environments/aws/01-cluster
terraform fmt -check
terraform init -input=false
terraform validate
terraform plan -input=false -out=tfplan
terraform show -no-color tfplan
```

Présenter le plan COMPLET, les quotas et le budget ; attendre l'approbation
explicite avant `terraform apply tfplan`. Les plans et états contiennent des
données sensibles et doivent rester privés. Ne jamais supprimer les états à la
fin d'une session Academy.

## SSM, k3s et bootstrap

Après apply approuvé, attendre SSM Online et cloud-init terminé. Examiner les
erreurs sans publier user-data ni jeton. Récupérer le kubeconfig puis ouvrir le
tunnel dans un terminal maintenu ouvert :

```powershell
$server = terraform output -raw server_instance_id
./fetch-kubeconfig.ps1 -InstanceId $server -Profile academy -Region us-east-1
aws ssm start-session --profile academy --region us-east-1 --target $server --document-name AWS-StartPortForwardingSession --parameters '{"portNumber":["6443"],"localPortNumber":["16443"]}'
```

Le script refuse d'écraser un kubeconfig existant et applique les ACL Windows.
Dans un autre terminal, toujours préciser le fichier et le contexte AWS :

```powershell
$k = "$env:USERPROFILE/.kube/gitops-aws"
kubectl --kubeconfig $k --context gitops-aws wait --for=condition=Ready nodes --all --timeout=600s
kubectl --kubeconfig $k --context gitops-aws get nodes -o wide
kubectl --kubeconfig $k --context gitops-aws top nodes
```

Vérifier aussi le nombre de nœuds attendu (2 par défaut). Le tunnel doit rester
ouvert pendant l'utilisation des providers Helm/Kubernetes.
[Documentation SSM](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-sessions-start.html)
et [ports k3s](https://docs.k3s.io/installation/requirements).

Avant bootstrap, la branche doit être publiée avec approbation sur un dépôt
accessible en écriture. La session GitHub du poste utilise un compte distinct du
propriétaire : vérifier les droits. Aucun push automatique. Si le dépôt ou la
révision change, mettre à jour toutes les sources Application et les AppProjects.
Le pipeline existant ouvre des PR vers main : promouvoir les changements validés
vers la branche AWS avant de tester une nouvelle release.

```powershell
cd ../02-bootstrap
terraform init -input=false
terraform validate
terraform plan -out=tfplan
# Après revue et approbation du deuxième plan : terraform apply tfplan
kubectl --kubeconfig $k --context gitops-aws -n argocd get applications
kubectl --kubeconfig $k --context gitops-aws get pods,svc,hpa,pdb -A
kubectl --kubeconfig $k --context gitops-aws top pods -A
```

## Profil léger et sécurité

Les overlays AWS réutilisent les overlays locaux et retirent HTTPRoute et
ServiceMonitor, faute de contrôleurs. Aucun hostname app.localhost ou certificat
de passerelle locale n'est annoncé comme une route AWS fonctionnelle. k3s conserve
metrics-server : ne pas ajouter son manifest spécifique à kind.

Les volumes sont chiffrés, IMDSv2 requis avec hop limit 1 et encryption des Secrets
k3s activée. Le rôle Academy peut rester très permissif : auditer son contenu.
Le jeton k3s est présent dans l'état et EC2 user-data ; restreindre ces accès.
Le kubeconfig est administrateur. SSM Run Command transporte et peut conserver
ses certificats : restreindre les droits SSM et ne jamais exporter cette sortie
dans les preuves ou captures.

Prometheus, Grafana, Loki, Alertmanager et Kyverno ne sont pas sélectionnés au
départ. Leur impossibilité d'installation n'est pas démontrée : mesurer d'abord
`top nodes`, `top pods -A` et les ressources allouées. Les sept pods applicatifs
minimaux demandent 896 Mi de RAM ; les HPA permettent quatorze pods. Argo CD,
k3s et le système consomment de la marge supplémentaire. Proposer ensuite une
extension avec limites mémoire et rétention courte, après analyse de capacité.

Cosign et le SBOM ont été vérifiés depuis le poste. Sans Kyverno, aucune
vérification des signatures à l'admission AWS n'est revendiquée. L'identité
attendue par la politique locale correspond au workflow vérifié. Les namespaces
gardent PSA restricted ; les NetworkPolicies et PSA doivent être testées sur AWS.

## Démonstration et validation réelle à effectuer

Dans un terminal maintenu ouvert, puis un second pour les requêtes :

```powershell
kubectl --kubeconfig $k --context gitops-aws -n dev port-forward --address 127.0.0.1 svc/sample-microservice 8080:80
Invoke-RestMethod http://127.0.0.1:8080/health
Invoke-WebRequest http://127.0.0.1:8080/dashboard
Invoke-WebRequest http://127.0.0.1:8080/metrics
```

Reproduire sur staging et prod avec ports distincts. L'accès est limité au poste,
via SSM et TLS Kubernetes. Pour Argo CD, port-forward local du service vers
8081:443. Ne jamais capturer ses secrets initiaux ou AWS Details.

| Test | Preuve à conserver | État |
|---|---|---|
| Nœuds Ready | Nombre attendu, état et IDs EC2/SSM | Non exécuté |
| dev/staging/prod accessibles | Rollout, endpoints et réponses HTTP par namespace | Non exécuté |
| Argo Healthy et Synced | Statuts, révision et absence de conditions d'erreur pour chaque app | Non exécuté |
| Nouvelle version signée | Cosign/SBOM du nouveau digest puis révision et rollout | Non exécuté |
| Self-healing | Annotation suivie par Git modifiée puis restaurée ; éviter replicas gérées par HPA | Non exécuté |
| Remplacement d'un pod | Un pod dev supprimé après accord, nouvel UID Ready | Non exécuté |
| Rollback Git | Revert de release approuvé, digest initial et HTTP rétablis | Non exécuté |
| PSA/NetworkPolicy | Rejet d'un workload non conforme et accès réseau autorisé/interdit | Non exécuté |
| Monitoring/alertes | Non disponibles dans le profil initial, hors métriques k3s et endpoint app | Non déployé |

Les mutations de démonstration et publications nécessitent l'approbation du
propriétaire. Utiliser des images de test vérifiées. Ne déclarer aucun test
réussi par simple inspection YAML ; conserver commande datée, code de sortie et
résultat expurgé, puis compléter ce tableau.

## Nettoyage après approbation uniquement

1. Sauvegarder les preuves expurgées et relever les IDs depuis les états AWS.
2. Depuis AWS/01-cluster uniquement : `terraform plan -destroy -out=destroy.tfplan`.
3. Présenter les suppressions et vérifier qu'elles visent le VPC AWS du projet.
4. Après accord explicite : `terraform apply destroy.tfplan`.
5. Vérifier l'absence des EC2, ENI, volumes, adresses et du VPC identifiés, ainsi
   que des éventuelles ressources créées manuellement depuis Kubernetes.
6. Conserver l'état bootstrap comme historique privé ; utiliser un nouvel état
   pour une reconstruction plutôt que supprimer aveuglément les anciens fichiers.
7. Après accord, retirer le seul kubeconfig AWS et les identifiants Academy
   expirés. Consulter le budget avec son délai de mise à jour.

Ne jamais exécuter la procédure locale kind. Une session Academy terminée ne
prouve pas que les ressources ont été supprimées.
