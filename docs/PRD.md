# BookGo — Product Requirements Document (PRD)

**Version :** 1.2  
**Projet :** Projet de fin d'année (PFA)  
**Marché cible :** Maroc

## 1. Présentation du projet

BookGo est une application mobile communautaire permettant aux particuliers de partager et d'emprunter gratuitement des livres physiques.

Elle intègre un service de livraison et de retour assuré par des livreurs. Les utilisateurs paient uniquement les frais de transport.

## 2. Problématique

- Prix élevé des livres.
- Disponibilité limitée de certains ouvrages.
- Difficulté à partager des livres entre particuliers.
- Difficulté à organiser la livraison et la restitution des livres empruntés.

## 3. Objectifs

- Faciliter l'accès aux livres.
- Encourager le partage et la réutilisation des livres.
- Simplifier les emprunts entre particuliers.
- Proposer une tarification flexible des livraisons.
- Assurer le suivi et la vérification des livraisons.
- Intégrer la logistique inverse pour la restitution des livres.

## 4. Acteurs

| Acteur | Description |
|---|---|
| Membre | Utilisateur souhaitant partager ou emprunter des livres. |
| Livreur | Utilisateur chargé de la collecte, de la livraison et du retour des livres. |
| Administrateur | Responsable de la gestion, de la tarification et de la supervision de la plateforme. |

## 5. Fonctionnalités du MVP

### 5.1 Membre

- Inscription et authentification.
- Gestion du profil.
- Publication et gestion des livres.
- Consultation et recherche de livres.
- Demande d'emprunt.
- Acceptation ou refus des demandes d'emprunt reçues.
- Organisation de la livraison du livre emprunté.
- Consultation du prix minimum et proposition du prix de livraison.
- Demande de retour du livre.
- Suivi des emprunts et des livraisons.
- Consultation de l'historique.
- Signalement des problèmes.

### 5.2 Livreur

- Inscription et candidature en tant que livreur.
- Gestion de la disponibilité.
- Consultation des missions disponibles et des prix proposés.
- Acceptation ou refus des missions.
- Vérification de la collecte et de la remise par code.
- Mise à jour du statut de livraison.
- Enregistrement du paiement simulé.
- Consultation de l'historique des missions.

### 5.3 Administrateur

- Gestion des utilisateurs.
- Approbation ou refus des candidatures des livreurs.
- Configuration du prix minimum de livraison.
- Supervision des emprunts et des livraisons.
- Consultation et traitement des signalements.

## 6. Services de livraison

| Service | Description |
|---|---|
| Livraison d'emprunt | Transport du livre du propriétaire vers l'emprunteur. |
| Livraison de retour | Restitution du livre de l'emprunteur vers son propriétaire. |

Chaque mission de livraison est obligatoirement associée à un emprunt.

Le propriétaire accepte ou refuse la demande d'emprunt. Les livreurs approuvés et disponibles acceptent ou refusent les missions de transport.

## 7. Modèle de tarification

- L'administrateur configure le prix minimum d'une livraison.
- L'emprunteur propose un prix égal ou supérieur au minimum configuré.
- Le livreur consulte le prix proposé et accepte ou refuse la mission.
- Le livreur ne peut pas modifier le prix ni proposer de contre-offre.
- Le prix d'une mission confirmée reste inchangé.
- L'emprunteur prend en charge les frais de livraison aller et retour.
- Chaque mission possède son propre prix.
- L'emprunt du livre reste gratuit.
- Les paiements sont simulés dans le cadre du PFA.

## 8. Hors périmètre du MVP

- Livraison directe indépendante d'un emprunt.
- Échanges et dons de livres.
- Paiement en ligne réel.
- Calcul des prix selon la distance.
- GPS et intégration cartographique.
- Optimisation des itinéraires.
- Affectation automatique des livreurs.
- Regroupement des livraisons.
- Commissions et gestion avancée des gains.
- Évaluations et réputation.
- Messagerie instantanée.
- Recommandations par intelligence artificielle.
- Notifications push.

## 9. Critères de réussite

- Chaque acteur accède aux fonctionnalités correspondant à son rôle.
- Un membre peut publier, rechercher et demander l'emprunt d'un livre.
- Le propriétaire peut accepter ou refuser une demande d'emprunt.
- L'administrateur peut configurer le prix minimum de livraison.
- L'emprunteur peut proposer un prix supérieur ou égal au minimum.
- Le système refuse les prix inférieurs au minimum configuré.
- Un livreur approuvé peut accepter ou refuser une mission.
- Les collectes et les remises sont vérifiées par des codes distincts.
- Un emprunteur peut recevoir puis restituer un livre.
- Un livre redevient disponible après sa restitution.
- Une mission ne peut être attribuée simultanément à plusieurs livreurs.
- Un livre ne peut être réservé ou emprunté simultanément par plusieurs membres.
- Les paiements simulés sont enregistrés.
- L'administrateur peut superviser les transactions.
- Les données sont sécurisées et persistantes.
- L'application mobile communique correctement avec le backend.

## 10. Contraintes techniques

| Composant | Technologie |
|---|---|
| Application mobile | Flutter / Dart |
| Backend | Java / Spring Boot |
| Architecture | Microservices avec Spring Cloud |
| Communication | API REST |
| Administration | Application web |
| Conteneurisation du backend | Docker Compose |

Les règles métier détaillées, les parcours utilisateurs, les interfaces et les choix d'implémentation seront définis dans les spécifications fonctionnelles et techniques.