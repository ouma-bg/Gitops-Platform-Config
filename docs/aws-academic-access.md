# Accès AWS académique persistant : déploiement suspendu

## Décision du 26 décembre 2026

Aucun déploiement n'est autorisé dans le sandbox Cloud Developing. Son README
annonce la suppression des données et ressources à l'expiration de session.
Le projet exige désormais une conservation jusqu'à la soutenance, sans paiement
personnel ni carte bancaire. Ce sandbox ne satisfait pas la persistance demandée.

Le démarrage du sandbox et la configuration sécurisée du profil academy ont été
effectués avant cette précision. Les vérifications en lecture seule ont réussi :
identité STS voclabs du compte académique, LabInstanceProfile/LabRole existants,
inventaire EC2/EBS/VPC et lecture de l'AMI. Aucune instance ni aucun volume EBS
n'étaient présents. Service Quotas et AWS Budgets ont refusé leurs API ; le
budget visible dans Vocareum affichait 0 USD utilisés sur 40 USD. Aucun apply,
push GitHub ou changement du cluster local n'a été effectué.

Un plan préliminaire avait réussi : neuf ajouts, aucune modification et aucune
suppression, pour deux EC2 t3.small et 40 Go gp3. Ce plan n'est pas approuvé,
ne doit pas être appliqué et a été retiré du répertoire de déploiement. Il ne
constitue pas une solution persistante. Un nouveau plan devra être généré pour
le futur compte autorisé, avec son budget et ses restrictions propres.

## Accès vérifiés

| Source | Résultat observé | Limite de la conclusion |
|---|---|---|
| Academy, Tous les cours | Deux inscriptions actives : Cloud Developing 197181, Cloud Security Foundations 197179 | Aucun Learner Lab attribué au compte connecté |
| Academy, inscriptions antérieures | Sept anciens cours, aucun intitulé Learner Lab | Ne prouve pas l'absence de Learner Lab pour d'autres étudiants ou enseignants |
| Modules Cloud Developing | Sandbox temporaire explicitement non persistant | Incompatible avec le projet jusqu'à la soutenance |
| Modules Cloud Security Foundations | Laboratoires guidés ; aucun Learner Lab visible | Pas de nouvel environnement adéquat identifié |
| Gmail connecté de l'équipe | Huit invitations officielles Academy identifiées, aucune vers Learner Lab | Boîte distincte de celle du compte Academy ouvert ; pas d'accès administrateur établissement |
| Gmail du compte navigateur | Recherche ciblée tentée | Lecture finale bloquée par une interface d'extension Edge ; résultat non vérifié |

Les listes ont été lues dans les interfaces réelles. Aucune inscription, offre
ou crédit n'est inventé. L'appartenance de l'établissement à Academy est cohérente
avec les cours accessibles ; ses autres comptes et conventions de financement
ne sont pas consultables depuis un rôle étudiant.

## Solution recommandée : Learner Lab créé par l'enseignant

AWS présente Learner Lab comme un environnement durable pour des projets
enseignants, avec invitation des étudiants :
[présentation officielle](https://aws.amazon.com/training/awsacademy/).
Le guide AWS décrit la conservation des ressources entre sessions et l'arrêt
des EC2 à leur clôture ; il situe la durée du projet dans les dates de la classe :
[guide officiel, pages 1 et 16](https://d1.awsstatic.com/AWS%20Academy%20Learner%20Lab%20Educator%20Guide.pdf).
Ce guide date de 2021 : le crédit réel, la date de fin et les règles de la classe
attribuée devront être vérifiés, sans supposer que ses montants sont actuels.

L'intervention nécessaire appartient à l'enseignant ou au responsable Academy :
créer ou ouvrir une classe Learner Lab, inviter l'équipe, fixer une date de fin
postérieure à la soutenance, et confirmer le financement exclusivement pédagogique.
Un rôle étudiant ne permet pas de créer cette attribution au nom de l'établissement.
Aucun message n'a été envoyé à un tiers.

Texte proposé à transmettre à l'enseignant :

> Notre projet GitOps nécessite un AWS Academy Learner Lab persistant, distinct
> du sandbox Cloud Developing, avec conservation des EC2 et EBS entre sessions.
> Pouvez-vous nous inscrire à une classe valable jusqu'après la soutenance et
> confirmer le budget pédagogique, l'absence de paiement/carte bancaire pour
> l'équipe, ainsi que l'autorisation de deux EC2 t3.small, VPC, EBS chiffrés et SSM ?

## Autres possibilités, non activées

| Option | Adéquation | Condition avant utilisation |
|---|---|---|
| Compte AWS institutionnel dédié, financé par crédits pédagogiques | Potentiellement persistant | Attribution par l'établissement et confirmation écrite du financement, des limites et de l'absence d'obligation financière personnelle |
| AWS Educate | Formation gratuite sans carte | La page officielle ne garantit pas un hébergement libre de ce cluster jusqu'à la soutenance ; pas retenu comme remplacement persistant |
| AWS Free Tier personnel | Exclu par les consignes actuelles | Aucun compte personnel créé et aucune inscription entreprise |
| VM ou serveur pédagogique de l'école avec k3s | Repli possible sans paiement personnel si mis à disposition | Accord de l'école ; ce serait une démonstration hors AWS, à annoncer au professeur |
| Plateforme locale kind existante | Repli déjà disponible | Ne répond pas à l'exigence AWS ; conserver la distinction dans le bilan |

Sources : [AWS Educate](https://aws.amazon.com/education/awseducate/),
[AWS Free Tier FAQ](https://aws.amazon.com/free/free-tier-faqs/).
La FAQ actuelle indique que la carte n'est pas nécessaire dans la plupart des
nouvelles inscriptions, mais cela ne transforme pas une offre personnelle en
offre académique autorisée. Aucun contournement des consignes n'est proposé.

## Conservation et consommation après attribution d'un accès adapté

Prévoir les données k3s et Argo CD sur les volumes EBS conservés, puis effectuer
un véritable test stop/start sans réinstallation. EC2 conserve l'instance lors
d'un arrêt, avec possibilité de changement d'IPv4 publique au redémarrage :
[documentation AWS](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/Stop_Start.html).
Le tunnel SSM évite de dépendre d'une IP publique stable. Le maintien de l'état
applicatif reste à tester ; il n'est pas affirmé comme déjà réalisé.

La cible minimale préparée est deux t3.small, deux IPv4 de sortie et 40 Go gp3 :
environ 0,056 USD/h de crédits en fonctionnement, hors transferts, avec les
hypothèses tarifaires us-east-1 du guide AWS. Les volumes conservés représentent
environ 3,20 USD/mois même lorsque les instances sont arrêtées. Dimensionner et
réserver les crédits pour toute la période jusqu'à la soutenance. Les tarifs et
crédits doivent être revalidés dans l'environnement nouvellement attribué.

Une infrastructure conservée entre sessions n'est pas nécessairement accessible
24 h/24 : les instances peuvent être arrêtées hors session. Cette option répond
au besoin d'éviter une reconstruction, sous réserve du test stop/start et des
règles de durée du Learner Lab. Ni carte bancaire ni abonnement personnel ne sont requis
par le workflow proposé ; leur absence doit être confirmée pour l'attribution réelle.

Le verrou Terraform persistent_environment_confirmed reste false. Ne le passer
à true qu'après preuve de persistance et de financement académique, puis générer
un nouveau plan et obtenir l'approbation avant toute création AWS.
