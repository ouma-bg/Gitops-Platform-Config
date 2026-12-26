# Validation réelle Azure du 26 décembre 2026

La plateforme fonctionne sur Azure for Students dans Spain Central. Les tests
ci-dessous ont réellement été exécutés. Le dépôt local et le code AWS sont conservés.
Le sandbox AWS temporaire a été écarté car il ne répond pas à la persistance demandée.

## Résultats

| Contrôle | Preuve et résultat |
|---|---|
| Infrastructure | Plan appliqué : 12 ajouts, 0 modification, 0 destruction initialement |
| k3s | v1.37.4+k3s1, un nœud Ready, 4 vCPU et 16 GiB |
| GitOps | 14 applications Healthy/Synced, dépôt du fork GitHub |
| HTTP | / et /health répondent en dev, staging et prod par tunnels locaux |
| Image et SBOM | Cosign valide le digest alternatif 75b9e609… et son attestation CycloneDX |
| Déploiement Git | Commit 968b5ac : autre digest signé déployé en dev, commit applicatif d77e52d observé |
| Rollback | git revert d3d5562 : digest initial 57a8458f… rétabli, deux réplicas disponibles |
| Self-healing | Limite mémoire dérivée à 192 MiB, Argo rétablit 256 MiB en environ 11 s |
| Pod supprimé | Nouveau pod de remplacement Ready en environ 6 s |
| Admission | Kyverno refuse un pod sans limite mémoire et un digest introuvable, en dry-run serveur |
| RBAC | Le ServiceAccount applicatif ne peut pas lire les Secrets |
| Réseau | Egress dev vers staging refusé ; scrapes Prometheus autorisés, cibles up=1 |
| Monitoring | Prometheus, Grafana, Alertmanager, Loki et Alloy actifs |
| Logs | Loki renvoie des flux du namespace dev |
| Alertes | Alerte synthétique AzureValidationPipeline firing et active dans Alertmanager, puis règle supprimée |
| Persistance | VM désallouée réellement puis redémarrée : même UID kube-system, mêmes IDs/uniqueIds de disques et PVC |
| Données | Même empreinte du fichier témoin sur /var/lib/rancher avant/après |
| Secrets | Chiffrement k3s Enabled ; disques EncryptionAtRestWithPlatformKey |
| CI du fork | Neuf jobs réussis : YAML, manifests, dashboards, six piles Terraform |

La CI réussie est [consultable ici](https://github.com/ouma-bg/Gitops-Platform-Config/actions/runs/51980819214).
Les captures réelles et sorties expurgées sont livrées dans azure-validation.
Les mesures de durée décrivent ces essais, sans garantie de performance future.

## Différences avec la version locale

| Sujet | Local | Azure académique |
|---|---|---|
| Nœuds | kind avec plusieurs nœuds, architecture existante conservée | k3s sur une VM unique, aucune HA |
| Réplicas minimum | Profils existants | dev 2, staging 2, prod 3 sur le même nœud |
| Accès | Routes et composants locaux existants | Services ClusterIP, tunnel SSH et port-forward uniquement |
| Stockage | Stockage local existant | OS et données sur deux disques gérés chiffrés ; local-path sur /var/lib/rancher |
| Monitoring | Configuration locale conservée | Rétention 24 h, volumes réduits, réplicas uniques |
| Alertes | Intégration locale existante | Interface Alertmanager ; aucun envoi Discord validé sur Azure |
| Secrets | Secrets locaux et clés existants | Secret Grafana propre à Azure ; aucun secret AWS dans GitHub |
| Git | Dépôt principal inchangé | Fork ouma-bg, branche feat/azure-deployment autorisée |
| Haute disponibilité | Plusieurs nœuds ne garantissent pas seuls la HA | Arrêt de la VM = indisponibilité complète jusqu'au redémarrage |

Les fenêtres SLO longues ne disposent que de l'historique réellement collecté,
avec une rétention de 24 h. Aucune affirmation de disponibilité sur 28 jours.
Un patch Azure traite l'absence de séries 5xx comme zéro erreur lorsqu'il existe
du trafic ; sans trafic le ratio reste indéfini, ce qui est attendu.

## Coûts et arrêt automatique

Offre Students Enabled, limite de dépenses On revérifiée après déploiement.
Prévision 45 jours à quatre heures facturées par jour : 48,89 USD, ou 68,89 USD
avec 20 USD de marge. Fonctionnement permanent incompatible avec les 100 USD.

Le service d'arrêt natif Microsoft.DevTestLab/schedules ne supporte pas Spain
Central et refuse une planification située dans une autre région. La solution
réelle est un timer systemd et une identité managée, sans secret stocké sur disque.
Le rôle personnalisé autorise uniquement read/deallocate sur cette VM.

Deux protections sont installées : arrêt après quatre heures de boot et contrôle
chaque minute du temps cumulé quotidien. Le cumul persiste sur le disque de
données entre redémarrages. Le seuil de 3 h 45 réserve 15 minutes pour la transition
asynchrone Azure. Le premier arrêt réel a pris environ 3 min 10 s. La durée future
de cette transition ne constitue pas une garantie. Plusieurs démarrages dans la
même journée ne réinitialisent pas le cumul. Un budget d'alerte de 80 USD complète
ces protections ; il ne bloque pas techniquement les dépenses.

La réponse API Cost Management est encore NotFound pour cet abonnement récent et
le budget ne fournit pas encore currentSpend. Aucun coût réel après déploiement
n'est inventé. Contrôler Education Hub et le budget après propagation de la
facturation, puis recalculer avant prolongation au-delà de 45 jours. La limite
Students doit rester On ; aucune carte, souscription payante ou conversion PAYG.

## Problèmes résolus

- Régions restreintes : West Europe remplacée par Spain Central autorisée.
- B2s/B2ms restreintes : B4as_v2 retenue avec quotas réels suffisants.
- Quotas vides : enregistrement des fournisseurs Compute et Network.
- Connexion SSH : correction locale du format de passphrase de la clé dédiée,
  sans modifier la clé publique de la VM ; hôte vérifié par Azure Run Command.
- Identité managée : mise à jour ciblée préalable, puis plan complet des deux
  objets RBAC ; aucune reconstruction de VM.
- Arrêt natif indisponible : timers et rôle minimal de désallocation autonome.
- CI Linux : empreintes providers Linux ajoutées ; indentation SLO corrigée sans
  changer le contenu partagé ; tous les jobs réussissent.
- SLO sans erreur : patch de recording rules limité au profil Azure.
- Données de coûts non propagées : alerte 80 USD créée, limite conservée,
  prévision documentée sans présenter celle-ci comme une facture réelle.

## Limites des validations

L'image alternative est une version signée déjà existante, pas un nouveau build.
Le test du digest introuvable prouve le refus d'une image invérifiable, sans
prétendre avoir publié une image non signée. La réception d'alerte est synthétique,
sans arrêt des applications, et n'établit pas un envoi Discord. La désallocation
a été déclenchée par le même service que le timer ; aucune attente artificielle
de quatre heures n'a été comptée comme un test. Le cumul quotidien a été inspecté,
mais son franchissement naturel sur une journée entière n'a pas été attendu.
