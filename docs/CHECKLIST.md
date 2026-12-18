# BookGo — Plan de réalisation

**Références :** PRD v1.2, SFD v1.0, TECHNICAL-SPEC v1.3, API-CONTRACTS v1.0, DATABASE v1.0, DESIGN v1.0

Chaque jalon livre une fonctionnalité complète, du backend à l'écran. On termine un jalon avant de commencer le suivant.

## Avancement

- [x] Jalon 0 — Préparation
- [x] Jalon 1 — Socle backend
- [x] Jalon 2 — Comptes et connexion
- [x] Jalon 3 — Livres
- [x] Jalon 4 — Emprunts
- [x] Jalon 5 — Livreurs
- [x] Jalon 6 — Demande de livraison et affectation
- [x] Jalon 7 — Collecte, remise et paiement
- [x] Jalon 8 — Retour, annulation et signalement
- [x] Jalon 9 — Administration web
- [ ] Jalon 10 — Recette finale

## Règles

1. Cocher une case seulement quand sa définition de « terminé » est remplie, dans la même modification que le code.
2. Cocher un jalon ci-dessus seulement quand toutes ses cases sont cochées.
3. Si une vérification n'a pas pu être faite, laisser la case vide et écrire la raison à côté.
4. Si une case cochée ne fonctionne plus, la décocher.

### Terminé, pour un écran Flutter

1. La maquette est faite avec le skill `bookgo-screens` et validée par l'équipe.
2. Le code suit le skill `flutter-apply-architecture-best-practices`, avec Riverpod comme indiqué dans `CLAUDE.md`.
3. Les tests du repository, du ViewModel et de l'écran passent, y compris les états chargement, vide et erreur.
4. **Le rendu a été regardé :** des captures de l'écran Flutter réel, à 360 px, à 412 px et avec le texte à 200 %, correspondent à la maquette. Les tests « golden » de Flutter peuvent les produire sans appareil.
5. `flutter analyze` ne signale rien et `flutter test` passe en entier.

### Terminé, pour le backend

1. Les règles métier et les droits d'accès sont testés, y compris les refus.
2. Les routes, champs et codes d'erreur correspondent à `API-CONTRACTS.md` et à la documentation OpenAPI.
3. Les migrations s'exécutent sur une base PostgreSQL vide et Hibernate valide le schéma.
4. `./mvnw verify` passe dans le service.

### Terminé, pour un jalon

1. Toutes ses cases sont cochées et les tests des jalons précédents passent toujours.
2. Son scénario de vérification a été exécuté avec l'application mobile (ou web) et le vrai backend, pas avec des données simulées.
3. `CLAUDE.md` décrit l'état réel du projet et les commandes qui fonctionnent.

## Jalon 0 — Préparation

- [x] Projet Flutter créé, avec thème, client API, stockage du jeton et routeur ; analyse, tests et build Android réussis
- [x] Guide de design et skill de maquettes
- [x] Police Figtree intégrée à l'application à la place de Roboto
- [x] Application lancée dans le navigateur ; l'essai sur un téléphone est prévu au jalon 10
- [x] Docker démarré, dans une version compatible avec `TECH-STACK.md`
- [x] Java 21 utilisé pour le backend
- [x] Version de Flutter décidée : 3.47.7, la version installée
- [x] Premier commit Git

### Décisions à prendre

Ces choix ne bloquent pas le jalon 0. Chacun a sa case au début du jalon indiqué ; une fois pris, l'écrire dans le document concerné.

| Sujet | Proposition | Avant le |
|---|---|---|
| Données manquantes dans l'API (`DESIGN.md`, section 11) | Ajouter le livre et le nom de l'emprunteur à `BorrowingDto`, le livre et le nom du livreur à `DeliveryDto` | Jalon 4 |
| Durée d'emprunt | Aucune date limite dans le MVP | Jalon 4 |
| Prix minimum initial | 10,00 MAD | Jalon 6 |
| Codes | Six chiffres, 5 essais | Jalon 6 |
| Outils React | Vite et TypeScript | Jalon 9 |

## Jalon 1 — Socle backend

- [x] `config-server` : lit `backend/config-repo/` et distribue la configuration (8888)
- [x] `backend/config-repo/` : un fichier commun et un fichier par service, sans aucun secret
- [x] `discovery-server` : registre Eureka (8761)
- [x] `api-gateway` : routes publiques déclarées une par une, CORS, `/internal/**` inaccessible (8080)
- [x] `user-service`, `book-service` et `delivery-service` : squelettes en couches, configurés par le Config Server et enregistrés dans Eureka
- [x] PostgreSQL : trois bases, avec un utilisateur limité par base
- [x] `docker-compose.yml` avec tags d'images explicites, volumes et ordre de démarrage (Config Server, Eureka, puis le reste), et `.env.example`
- [x] Format d'erreur commun et documentation OpenAPI dans chaque service
- [x] Tests d'intégration sur un vrai PostgreSQL, car les index uniques partiels en dépendent
- [x] Les tests de chaque service passent sans Config Server démarré
- [x] **Vérification :** `docker compose up --build` démarre tout, chaque service reçoit sa configuration du Config Server, les trois services apparaissent dans Eureka et une route `/internal` appelée par la Gateway est refusée

## Jalon 2 — Comptes et connexion

- [x] Décision prise : le jeton dure 3 heures, sans renouvellement

**Backend (user-service)**
- [x] Migration `V1__create_users_and_roles.sql`
- [x] Inscription : crée toujours un MEMBER, email unique, mot de passe haché avec BCrypt
- [x] Connexion et JWT, avec vérification dans la Gateway et dans les services
- [x] Consultation et modification de son profil ; compte suspendu refusé
- [x] Création contrôlée du premier compte ADMIN
- [x] Endpoint interne `/internal/users/{id}`, avec identifiants de service

**Mobile**
- [x] S01 — Connexion
- [x] S02 — Inscription
- [x] S03 — Profil et déconnexion ; la barre d'onglets de la maquette arrive au jalon 3 et « Devenir livreur » au jalon 5, avec M09
- [x] Redirection selon la session ; retour à la connexion quand le jeton expire

**Vérification**
- [x] TEST-01 : inscription puis connexion d'un membre sur l'application

## Jalon 3 — Livres

- [x] Décision prise : dix catégories, états Neuf, Bon état, Usagé et Abîmé, couverture JPEG ou PNG de 5 Mo maximum

**Backend (book-service)**
- [x] Migration `V1__create_books.sql`
- [x] Publication, modification et retrait logique, réservés au propriétaire
- [x] Catalogue paginé, recherche par titre ou auteur, filtre par catégorie, `owner=me`
- [x] Couverture : contrôle du format et de la taille, nom généré par le serveur, volume persistant

**Mobile**
- [x] Barre d'onglets de l'espace membre
- [x] M01 — Accueil
- [x] M02 — Détail du livre (« Demander l'emprunt » est ajouté au jalon 4)
- [x] M03 — Ma bibliothèque
- [x] M04 — Ajouter ou modifier un livre, avec reprise si l'envoi de la photo échoue

**Vérification**
- [x] TEST-02 : un membre publie un livre avec sa photo, un autre le trouve par recherche

## Jalon 4 — Emprunts

- [x] Décision prise : titre, couverture et noms ajoutés à l'API ; pas de durée d'emprunt

**Backend (book-service)**
- [x] Migration `V2__create_borrowings.sql`, avec l'index unique partiel sur `book_id`
- [x] Demande d'emprunt : refus pour son propre livre, réutilisation d'une demande déjà en attente
- [x] Acceptation : livre et emprunt mis à jour dans une seule transaction, avec verrou
- [x] Refus, annulation sans mission liée, liste et détail selon le rôle
- [x] Test de concurrence : deux acceptations simultanées, une seule réussit

**Mobile**
- [x] Demande d'emprunt depuis M02, et rappel de la demande ou de l'emprunt en cours
- [x] M05 — Mes emprunts : envoyées, reçues et historique
- [x] M06 — Détail de l'emprunt : vues propriétaire et emprunteur ; « Organiser la livraison » arrive au jalon 6 avec M07, et les textes des statuts BORROWED et RETURNING aux jalons 7 et 8

**Vérification**
- [x] TEST-03 : demande, acceptation, puis livre affiché « Réservé »

## Jalon 5 — Livreurs

- [x] Décision prise : deux moyens de transport (moto ou scooter, voiture) et nouvelle candidature possible après un refus

**Backend (user-service)**
- [x] Migration `V2__create_drivers.sql`
- [x] Candidature : un seul profil par compte
- [x] Approbation ou refus par un ADMIN ; l'approbation ajoute DRIVER et conserve MEMBER, dans la même transaction
- [x] Disponibilité, réservée aux livreurs approuvés et actifs
- [x] Endpoints internes d'éligibilité, dont la recherche par compte (`by-user`)

**Mobile**
- [x] M09 — Candidature livreur et suivi de la réponse
- [x] Passage entre l'espace membre et l'espace livreur, et barre d'onglets livreur ; les onglets Missions et Historique restent vides jusqu'à L01 (jalon 6) et L04 (jalon 7)

**Vérification**
- [x] TEST-05 : candidature envoyée, approuvée par l'API d'administration, espace livreur accessible après reconnexion

## Jalon 6 — Demande de livraison et affectation

- [x] Décision prise : prix minimum initial de 10,00 MAD ; codes à six chiffres, 5 essais

**Backend**
- [x] Migrations `V1`, `V2` et `V3` de delivery-service
- [x] Consultation et modification du prix minimum
- [x] Book Service : `reserve-delivery` et `sync`, idempotents
- [x] Création d'une mission avec `Idempotency-Key`, sous l'UUID réservé ; prix figés ; prix inférieur au minimum refusé
- [x] `pending_sync` écrit dans la transaction locale et tâche planifiée de reprise
- [x] Missions disponibles sans adresse précise, refus sans effet pour les autres livreurs
- [x] Acceptation par mise à jour conditionnelle ; `driver_id` contient `drivers.id`
- [x] Deux codes chiffrés générés à l'affectation ; chaque membre ne lit que le sien, jamais le livreur ni l'administrateur
- [x] Test de concurrence : deux livreurs acceptent, un seul obtient la mission
- [x] Test de reprise : Book Service arrêté puis relancé, sans doublon

**Mobile**
- [x] M07 — Demande de livraison, ouverte par « Organiser la livraison » de M06 ; le retour arrive au jalon 8
- [x] M08 — Suivi de livraison, avec le code, ouvert par « Suivre la livraison » de M06 ; « Annuler la livraison » et « Signaler un problème » arrivent au jalon 8
- [x] L01 — Accueil livreur et disponibilité
- [x] L02 — Détail de la mission ; L03 remplace la mission acceptée au jalon 7

**Vérification**
- [x] TEST-04 : un prix inférieur au minimum est refusé
- [x] TEST-06 : une mission n'est affectée qu'à un seul livreur

## Jalon 7 — Collecte, remise et paiement

- [x] Décision prise : un code bloqué après 5 essais le reste, le livreur déclare un échec ; son motif est visible des deux membres

**Backend (delivery-service)**
- [x] Vérification de la collecte, départ, vérification de la remise, dans cet ordre uniquement
- [x] Code incorrect sans changement de statut, usage unique, blocage après le nombre d'essais, aucun code dans les journaux
- [x] Remise aller : `OUTBOUND_RECEIVED` rend l'emprunt et le livre BORROWED, même sans paiement
- [x] Paiement simulé du montant figé, enregistré une seule fois, puis mission COMPLETED
- [x] Échec de mission : le livre reste indisponible

**Mobile**
- [x] L03 — Mission en cours, une étape à la fois
- [x] L04 — Historique
- [x] M06 et M08 à jour après la remise

**Vérification**
- [x] TEST-07 : codes faux et codes justes, à la collecte et à la remise
- [x] TEST-08 : paiement simulé enregistré une seule fois

## Jalon 8 — Retour, annulation et signalement

- [x] Décision prise : pour un retour, l'emprunteur paie le livreur en espèces à la collecte ; le livreur enregistre le paiement après la remise, comme à l'aller
- [x] Décision prise : seul l'emprunteur annule une mission, et seulement avant l'affectation ; l'emprunt s'annule ensuite par la route existante
- [x] Décision prise : un signalement n'est lu que par son auteur et les administrateurs ; M10 montre aussi les signalements déjà envoyés pour l'emprunt
- [x] Décision prise : six motifs (livre abîmé, livre perdu, personne absente, retard, problème de paiement, autre) ; les deux routes `/internal/deliveries/**` sont retirées du contrat, aucun service ne les appelle

**Backend**
- [x] Mission RETURN : adresses et participants inversés, emprunt RETURNING
- [x] Remise retour : `RETURN_RECEIVED` termine l'emprunt et rend le livre AVAILABLE
- [x] Annulation d'une mission avant affectation, puis de l'emprunt ; réservation libérée seulement après la mission
- [x] Création et liste des signalements, réservées aux participants

**Mobile**
- [x] « Organiser le retour » depuis M06, avec M07 et M08
- [x] Annulation d'une mission et d'un emprunt
- [x] M10 — Signalement, accessible depuis M06, M08 et L03

**Vérification**
- [x] TEST-09 : retour complet, avec un autre livreur que l'aller
- [x] TEST-10 : le livre restitué peut être emprunté à nouveau

## Jalon 9 — Administration web

`DESIGN.md` (section 12) et les maquettes de `design/admin/` décrivent ces écrans ; le skill `bookgo-screens` reste pour le mobile.

- [x] Décision prise : outils React — Vite, TypeScript, React Router, SWR, CSS avec les variables des tokens, Vitest et Testing Library ; Node.js 24 installé avec nvm (24.24.0). Le skill `vercel-react-best-practices` guide le code. Les versions exactes s'ajoutent à `TECH-STACK.md` à la création du projet
- [x] Décision prise : un compte ADMIN ne peut pas être suspendu (409 `INVALID_ACCOUNT_STATE`) ; un signalement reçoit une seule réponse (409 `INVALID_INCIDENT_STATE`) ; A03 montre les emprunts et les livraisons, sans la liste des livres
- [x] Décision prise : en développement, Vite renvoie `/api` vers la Gateway (port 8080), donc le CORS ne change pas ; le jeton est gardé dans `sessionStorage`
- [x] Maquettes A01 à A05 validées par l'équipe (`design/admin/A01-A05.html`, 21 états à 1 280 px)

**Backend**
- [x] Listes d'administration : comptes, candidatures, emprunts, livraisons, signalements
- [x] Suspension d'un compte et traitement d'un signalement

**Web**
- [x] Projet React créé, avec `package-lock.json`, tests et règles de design (tokens identiques à ceux des maquettes et aucune couleur hors tokens, vérifiés par un test)
- [x] Connexion réservée au rôle ADMIN
- [x] A01 — Utilisateurs
- [x] A02 — Livreurs
- [x] A03 — Supervision, sans aucun code de vérification
- [x] A04 — Tarification
- [x] A05 — Signalements

**Vérification**
- [x] TEST-11 : un membre signale un problème, l'administrateur le traite ; l'auteur lit la réponse, et une deuxième réponse est refusée
- [x] Un nouveau prix minimum ne change pas les missions existantes
- [x] Chaque écran a été regardé dans le navigateur, avec les états chargement, vide et erreur ; le chargement et l'erreur sont provoqués en retenant ou en refusant les requêtes dans Chrome

## Jalon 10 — Recette finale

- [ ] TEST-12 : pour chaque rôle, les accès interdits sont refusés
- [ ] TEST-01 à TEST-12 rejoués à la suite, en partant de bases vides
- [ ] Parcours complet aller et retour sur un téléphone, avec deux membres et deux livreurs
- [ ] Données conservées après le redémarrage de Docker
- [ ] Aucun secret, mot de passe ou code dans Git ou dans les journaux
- [ ] Photo de couverture prise avec l'appareil photo et choisie dans la galerie, sur un téléphone
- [ ] Application lancée sur iOS, ou choix de présenter uniquement Android
- [ ] Données de démonstration prêtes pour la soutenance
- [ ] `README.md` : installation testée en suivant uniquement ses instructions
- [ ] Documents et OpenAPI conformes au code livré
