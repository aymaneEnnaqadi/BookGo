# BookGo — Spécifications Fonctionnelles Détaillées (SFD)

**Version :** 1.0  
**Document de référence :** PRD v1.2

## 1. Authentification et gestion des comptes

### Inscription

L'utilisateur renseigne :

- Nom et prénom.
- Adresse email.
- Numéro de téléphone.
- Mot de passe.

Le système vérifie les champs obligatoires et l'unicité de l'adresse email.

### Connexion

L'utilisateur saisit son email et son mot de passe. Après authentification, il accède à son espace selon son rôle.

### Rôles

- Membre.
- Livreur.
- Administrateur.

Chaque utilisateur accède uniquement aux fonctionnalités et aux données autorisées.

## 2. Gestion des livres

### Publication

Le membre renseigne :

- Titre.
- Auteur.
- Catégorie.
- Description.
- Photo de couverture.
- État du livre.

Après validation, le livre apparaît dans le catalogue avec le statut DISPONIBLE.

### Gestion

Le propriétaire peut consulter, modifier ou retirer ses livres du catalogue.

Un livre réservé ou emprunté ne peut pas être supprimé.

### Recherche

Les membres peuvent :

- Consulter le catalogue.
- Rechercher par titre ou auteur.
- Filtrer par catégorie.
- Consulter les détails et la disponibilité du livre.

### Statuts du livre

| Statut | Description |
|---|---|
| AVAILABLE | Disponible |
| RESERVED | Réservé pour un emprunt accepté |
| BORROWED | Emprunté |
| UNAVAILABLE | Retiré du catalogue |

## 3. Gestion des emprunts

### Demande d'emprunt

1. Le membre sélectionne un livre disponible.
2. Il envoie une demande d'emprunt.
3. Le propriétaire consulte la demande.
4. Le propriétaire accepte ou refuse.
5. En cas d'acceptation, le livre devient réservé.
6. L'emprunteur peut organiser sa livraison.

### Règles métier

- Un membre ne peut pas emprunter son propre livre.
- Une demande doit être acceptée par le propriétaire.
- Un livre ne peut avoir qu'un seul emprunt actif.
- Les autres demandes ne peuvent pas être acceptées lorsque le livre est réservé. Elles restent en attente jusqu'à ce que le livre soit de nouveau disponible.
- L'emprunteur peut annuler sa demande en attente.
- Après l'acceptation, l'emprunteur ou le propriétaire peut annuler l'emprunt tant qu'aucune livraison n'existe. Le livre redevient disponible.
- Retirer un livre du catalogue refuse ses demandes en attente.
- L'emprunt n'a pas de durée imposée.
- L'emprunt est gratuit.
- La propriété du livre reste inchangée.

### Statuts de l'emprunt

| Statut | Description |
|---|---|
| PENDING | En attente de décision |
| ACCEPTED | Demande acceptée |
| REJECTED | Demande refusée |
| BORROWED | Livre reçu par l'emprunteur |
| RETURNING | Retour en cours |
| COMPLETED | Livre restitué |
| CANCELLED | Emprunt annulé |

## 4. Gestion des livreurs

### Candidature

Le candidat renseigne ses informations personnelles, son numéro de téléphone et son moyen de transport : moto ou scooter, ou voiture.

L'administrateur consulte la candidature et décide de l'accepter ou de la refuser. Il peut donner le motif d'un refus.

Après un refus, le membre peut refaire sa candidature. Un compte garde un seul profil livreur.

### Statuts de candidature

| Statut | Description |
|---|---|
| PENDING | En attente de validation |
| APPROVED | Livreur approuvé |
| REJECTED | Candidature refusée |

### Disponibilité

Un livreur approuvé peut se déclarer disponible ou indisponible.

Seuls les livreurs approuvés et disponibles peuvent accepter de nouvelles missions.

Un changement de disponibilité n'annule pas une mission déjà acceptée.

## 5. Tarification des livraisons

L'administrateur configure un prix minimum de livraison en MAD.

L'emprunteur consulte ce minimum et propose le montant qu'il souhaite payer.

**Prix proposé = Prix minimum + Montant supplémentaire**

Exemple :

| Élément | Montant |
|---|---:|
| Prix minimum | 10 MAD |
| Montant supplémentaire | 5 MAD |
| Prix final proposé | 15 MAD |

### Règles métier

- Le montant supplémentaire est facultatif et ne peut pas être négatif.
- Le prix proposé doit être supérieur ou égal au minimum en vigueur lors de la confirmation.
- Le prix confirmé est conservé pour la mission.
- Une modification du minimum par l'administrateur n'affecte pas les missions déjà confirmées.
- Le livreur peut accepter ou refuser le prix proposé.
- Le livreur ne peut pas modifier le prix.
- L'emprunteur paie les transports aller et retour.
- Les deux missions possèdent des prix distincts.

## 6. Gestion des livraisons

### Création d'une mission

Après acceptation de l'emprunt, l'emprunteur renseigne :

- Adresse de collecte chez le propriétaire, confirmée par celui-ci.
- Adresse de destination.
- Prix proposé.

Après confirmation, la mission devient disponible pour les livreurs.

### Affectation

1. Les livreurs disponibles consultent les missions proposées.
2. Un livreur sélectionne une mission.
3. Il consulte les informations générales et le prix.
4. Il accepte ou refuse la mission.
5. En cas d'acceptation, la mission lui est affectée.

### Règles métier

- Une mission appartient obligatoirement à un emprunt.
- Une mission ne peut être affectée qu'à un seul livreur.
- Le premier livreur dont l'acceptation est validée obtient la mission.
- En cas de refus, la mission reste disponible.
- En l'absence de livreur, la mission reste en attente.
- Seul le livreur affecté peut réaliser les opérations de transport.
- Les adresses précises ne sont visibles que par les participants autorisés et le livreur affecté.

## 7. Vérification et suivi des livraisons

Chaque mission possède deux codes distincts :

- Un code de collecte.
- Un code de livraison.

### Collecte

La personne qui remet le livre présente son code au livreur.

Le livreur saisit le code dans l'application. Si le code est valide, la collecte est confirmée.

### Livraison

Le destinataire présente son code au livreur.

Après validation, la réception du livre est confirmée.

### Règles métier

- La collecte doit précéder la livraison.
- Un code incorrect ne modifie pas le statut de la mission.
- Après cinq codes incorrects, le code est bloqué définitivement. Le livreur déclare un échec, dont les deux membres peuvent lire le motif.
- Chaque code correspond à une mission et une opération précises.
- Un code utilisé ne peut pas être réutilisé.
- Le livreur ne peut pas consulter directement la valeur attendue du code.
- Les opérations validées sont horodatées.

### Statuts de livraison

| Statut | Description |
|---|---|
| PENDING | En attente d'un livreur |
| ASSIGNED | Livreur affecté |
| PICKED_UP | Livre collecté |
| IN_TRANSIT | Transport en cours |
| DELIVERED | Livre livré |
| COMPLETED | Mission terminée |
| CANCELLED | Mission annulée |
| FAILED | Échec de livraison |

Les participants peuvent consulter le statut actuel et l'historique de la mission.

## 8. Retour des livres

1. Après réception du livre, l'emprunt passe au statut BORROWED.
2. L'emprunteur consulte son emprunt actif.
3. Il sélectionne « Organiser le retour ».
4. Il confirme les adresses de retour et propose un prix.
5. Une nouvelle mission est créée.
6. Un livreur accepte la mission.
7. Le livre est collecté chez l'emprunteur.
8. Le livre est livré au propriétaire.
9. Après confirmation de la restitution, l'emprunt est terminé.
10. Le livre redevient disponible.

Le livreur du retour peut être différent du livreur de l'aller.

L'emprunteur paie aussi le retour. Il donne le prix en espèces au livreur avec le livre, à la collecte ; le livreur enregistre ce paiement après la remise au propriétaire, comme pour l'aller.

Un seul retour actif est autorisé pour chaque emprunt.

## 9. Paiements simulés

Le paiement est simulé en espèces.

Après confirmation de la remise, le livreur enregistre le paiement dans l'application. Pour l'aller, l'emprunteur paie à la remise ; pour le retour, il paie à la collecte (section 8).

| Statut | Description |
|---|---|
| PENDING | Paiement non enregistré |
| PAID | Paiement simulé enregistré |

Une mission est terminée lorsque la livraison est vérifiée et le paiement simulé enregistré.

Aucun paiement bancaire réel n'est effectué.

## 10. Annulations et signalements

L'emprunteur peut annuler une mission avant son affectation. Une fois la mission aller annulée, l'emprunt peut être annulé à son tour, par l'un ou l'autre membre, et le livre redevient disponible. Une fois le retour annulé, le livre reste chez l'emprunteur, qui peut organiser un autre retour.

En cas de problème après affectation, un participant peut créer un signalement en renseignant :

- La mission ou l'emprunt concerné.
- Le motif : livre abîmé, livre perdu, personne absente, retard, problème de paiement ou autre.
- Une description du problème, de 1 000 caractères au plus.

Les participants sont les deux membres de l'emprunt et le livreur affecté ; le livreur signale toujours une mission précise. Le signalement n'est visible que de son auteur et des administrateurs. Sur l'écran de signalement, l'auteur retrouve ceux qu'il a déjà envoyés pour cet emprunt, avec leur statut et la réponse de l'administrateur.

L'administrateur consulte le signalement et enregistre son traitement.

### Statuts du signalement

| Statut | Description |
|---|---|
| OPEN | Signalement ouvert |
| RESOLVED | Signalement traité |

Une livraison échouée ne peut pas être clôturée comme réussie.

Un livre déjà collecté reste indisponible tant que sa situation n'est pas régularisée.

L'annulation d'un emprunt avant collecte libère la réservation lorsque sa livraison associée est également annulée.

## 11. Administration

L'administrateur dispose d'un espace permettant de :

- Consulter et gérer les comptes utilisateurs.
- Approuver ou refuser les candidatures des livreurs.
- Configurer le prix minimum des livraisons.
- Consulter les livres et les emprunts.
- Superviser les missions et leurs statuts.
- Consulter et traiter les signalements.

L'administrateur ne peut pas déclarer une livraison réussie sans vérification de la remise.

### Règles de l'administration

- L'espace d'administration est une application web réservée au rôle ADMIN ; un membre ou un livreur qui s'y connecte est refusé.
- Suspendre un compte l'empêche de se connecter et d'agir. Il peut encore terminer une mission acceptée et signaler un problème, car il peut avoir le livre. La réactivation lui rend l'accès.
- Un compte administrateur ne peut pas être suspendu.
- La supervision montre les emprunts et les livraisons, sans aucun code de vérification. La liste des livres n'en fait pas partie dans le MVP.
- Un signalement reçoit une seule réponse, que son auteur lit dans l'application. Le traiter ne change ni la mission ni l'emprunt.

## 12. Scénarios de validation

| ID | Scénario |
|---|---|
| TEST-01 | Inscription et connexion d'un membre. |
| TEST-02 | Publication et recherche d'un livre. |
| TEST-03 | Demande, acceptation et réservation d'un emprunt. |
| TEST-04 | Refus d'un prix inférieur au minimum configuré. |
| TEST-05 | Approbation d'un livreur par l'administrateur. |
| TEST-06 | Affectation exclusive d'une mission à un livreur. |
| TEST-07 | Vérification des codes de collecte et de livraison. |
| TEST-08 | Enregistrement du paiement simulé. |
| TEST-09 | Création et réalisation du retour d'un livre. |
| TEST-10 | Remise en disponibilité d'un livre restitué. |
| TEST-11 | Signalement d'un problème et traitement administratif. |
| TEST-12 | Protection des données et des actions selon les rôles. |