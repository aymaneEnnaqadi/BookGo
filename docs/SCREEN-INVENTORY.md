# BookGo — Inventaire des écrans

**Version :** 1.0  
**Références :** PRD v1.2 et SFD v1.0

## 1. Écrans communs

| ID | Écran | Fonctionnalités |
|---|---|---|
| S01 | Connexion | Email, mot de passe, authentification. |
| S02 | Inscription | Informations personnelles et création du compte. |
| S03 | Profil | Consultation, modification du profil et déconnexion. |

## 2. Espace membre — Flutter

| ID | Écran | Fonctionnalités |
|---|---|---|
| M01 | Accueil | Catalogue, recherche et filtres par catégorie. |
| M02 | Détail du livre | Photo, description, propriétaire, disponibilité et demande d'emprunt. |
| M03 | Ma bibliothèque | Consultation et gestion des livres personnels. |
| M04 | Ajouter / modifier un livre | Formulaire de publication et de modification. |
| M05 | Mes emprunts | Demandes envoyées, demandes reçues et historique. |
| M06 | Détail de l'emprunt | Informations, acceptation, refus, statut et organisation du retour. |
| M07 | Demande de livraison | Adresses, prix minimum, montant supplémentaire et confirmation. |
| M08 | Suivi de livraison | Statut, livreur affecté, codes autorisés et historique. |
| M09 | Candidature livreur | Formulaire de candidature et suivi de la validation. |
| M10 | Signalement | Motif, description et envoi du signalement. |

### Navigation principale

- Accueil.
- Bibliothèque.
- Activité.
- Profil.

## 3. Espace livreur — Flutter

| ID | Écran | Fonctionnalités |
|---|---|---|
| L01 | Accueil livreur | Disponibilité, missions disponibles. |
| L02 | Détail de la mission | Informations générales, prix, acceptation ou refus. |
| L03 | Mission en cours | Adresses, étapes, vérification des codes, paiement simulé et signalement. |
| L04 | Historique | Consultation des missions terminées ou échouées. |

### Navigation principale

- Missions.
- Historique.
- Profil.

## 4. Espace administrateur — Web

| ID | Écran | Fonctionnalités |
|---|---|---|
| A01 | Utilisateurs | Liste des comptes et gestion des utilisateurs. |
| A02 | Livreurs | Candidatures, approbation et refus. |
| A03 | Supervision | Consultation des emprunts, livraisons et statuts. |
| A04 | Tarification | Configuration du prix minimum de livraison. |
| A05 | Signalements | Consultation et traitement des incidents. |

### Navigation principale

- Utilisateurs.
- Livreurs.
- Supervision.
- Tarification.
- Signalements.

## 5. Composants réutilisables

Les éléments suivants ne constituent pas des écrans indépendants :

- Carte de livre.
- Carte de mission.
- Badge de statut.
- Indicateur de progression de livraison.
- Formulaire de vérification de code.
- Formulaire d'adresse.
- Sélecteur de prix.
- Fenêtre de confirmation.
- Messages d'erreur.
- Indicateurs de chargement.
- États vides.

## 6. Principaux parcours de navigation

### Publication

Connexion → Bibliothèque → Ajouter un livre → Bibliothèque.

### Emprunt

Accueil → Détail du livre → Demande d'emprunt → Mes emprunts → Détail de l'emprunt.

### Livraison

Détail de l'emprunt → Demande de livraison → Suivi de livraison.

### Retour

Mes emprunts → Détail de l'emprunt → Demande de livraison → Suivi de livraison.

### Mission livreur

Accueil livreur → Détail de la mission → Mission en cours → Historique.

### Validation du livreur

Connexion administrateur → Livreurs → Approbation ou refus.

## 7. Récapitulatif

| Espace | Nombre d'écrans |
|---|---:|
| Commun | 3 |
| Membre | 10 |
| Livreur | 4 |
| Administrateur | 5 |
| Total | 22 |

Les formulaires similaires, les confirmations et les différents états sont réutilisés pour limiter le nombre d'écrans à développer. La connexion administrateur reprend le parcours d'authentification sur le web.