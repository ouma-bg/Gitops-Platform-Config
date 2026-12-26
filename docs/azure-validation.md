# Validation Azure : preuves et points bloquants

## Préparation validée localement

- Terraform AzureRM : init et validate réussis pour 01-cluster et 02-bootstrap.
- terraform fmt -check -recursive : réussi sur l'arborescence Terraform.
- Kustomize : trois environnements, racine, profils sécurité et monitoring rendus.
- kubeconform : 27 objets applicatifs et 15 objets Argo CD valides, aucun ignoré.
- YAML lint : fichiers Azure et workflow modifié valides.
- Bootstrap k3s : templates serveur et agent rendus avec données de test ; bash -n
  réussi pour les deux. Aucun de ces scripts n'a été exécuté sur une VM.
- Scripts PowerShell : syntaxe analysée sans erreur.
- Comparaison Git : aucun changement des fichiers AWS/local, du module bootstrap
  partagé ou des manifests locaux d'origine par rapport à la branche AWS préservée.
- Azure CLI 2.94.1 installée dans work/tools, authentifiée sur Azure for Students.

Les journaux et rendus sont dans outputs/azure-validation de la session de travail.
Les providers de l'init Windows sont signés par HashiCorp. La commande complémentaire
providers lock pour ajouter les empreintes Linux a rencontré une erreur DNS sur
releases.hashicorp.com ; elle n'est pas comptée comme réussie. La CI distante
n'a pas été exécutée et aucune publication n'a été faite.

## Vérifications réelles actualisées

- Azure CLI authentifiée, offre AzureForStudents_2018-01-01 Enabled.
- Limite de dépenses On, crédit 100/100 USD, expiration 26/12/2027.
- Owner et permissions effectives de gestion confirmés.
- Compute et Network Registered ; aucune ressource facturable créée.
- Spain Central autorisée ; quota régional 0/6, Basv2 0/10 vCPU.
- B4as_v2 : 4 vCPU / 16 GiB, pas de restriction de région ; aucune zone imposée.
- Plan authentifié réussi : 12 ajouts, 0 modification, 0 destruction.
- Tarifs Spain Central sauvegardés dans prices-spain-*.json.
- Aucun apply, aucun push ; k3s/Argo/applications non testés sur Azure.
- Persistance après désallocation non testée ; tests à réaliser après accord.
- GitHub principal : pull=true / push=false. Publication autorisée et accès
  ou destination approuvée nécessaires avant synchronisation de la branche.

Les anciennes estimations West Europe sont remplacées par celles de Spain Central
dans azure.md. Le rapport et la présentation ne doivent pas déclarer de déploiement
réel avant les tests. Captures réelles du crédit et de l'abonnement conservées.
