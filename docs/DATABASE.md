# BookGo — Modélisation des données (ERD)

**Version :** 1.0 — proposition à valider  
**Références :** PRD v1.2, SFD v1.0, TECHNICAL-SPEC v1.3, TECH-STACK  
**SGBD :** PostgreSQL 18.7 (version de référence)

## 1. Organisation

Un conteneur PostgreSQL héberge trois bases indépendantes, avec un utilisateur PostgreSQL dédié à chacune.

| Base | Propriétaire | Domaine |
|---|---|---|
| users_db | user-service | Comptes, rôles, livreurs |
| books_db | book-service | Catalogue, emprunts |
| deliveries_db | delivery-service | Missions, prix, paiements, codes, incidents |

Les références entre microservices utilisent des UUID. Elles ne constituent pas des clés étrangères PostgreSQL et sont validées par les services propriétaires. Eureka et API Gateway n'utilisent pas de base métier.

### Conventions

- PK : clé primaire ; FK : clé étrangère locale ; REF : référence UUID externe ; UQ : unicité.
- Les clés primaires utilisent UUID, sauf la configuration singleton de tarification.
- Les dates et heures utilisent TIMESTAMPTZ. Les montants en MAD utilisent NUMERIC(10,2).
- Les colonnes sont NOT NULL par défaut dans les tableaux ci-dessous ; « NULL » identifie les valeurs facultatives.
- Les tables métier ont created_at et updated_at de type TIMESTAMPTZ (non répétés dans chaque tableau).
- Les statuts sont stockés sous forme de chaînes contrôlées par CHECK, non par ordinal Java.
- Les suppressions de comptes et de livres impliqués dans l'historique sont logiques ; les FK locales ne suppriment pas en cascade l'historique.

## 2. User Service — users_db

### 2.1 ERD

```mermaid
erDiagram
    USERS ||--|{ USER_ROLES : possede
    USERS ||--o| DRIVERS : candidate
    USERS {
        uuid id PK
        varchar full_name
        varchar email UK
        varchar phone
        varchar password_hash
        varchar status
    }
    USER_ROLES {
        uuid user_id PK,FK
        varchar role PK
    }
    DRIVERS {
        uuid id PK
        uuid user_id FK,UK
        varchar vehicle_type
        varchar application_status
        boolean available
        text rejection_reason
    }
```

### 2.2 users

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK |
| full_name | VARCHAR(120) | Non vide |
| email | VARCHAR(254) | UQ, normalisé en minuscules |
| phone | VARCHAR(25) | Contact personnel |
| password_hash | VARCHAR(255) | BCrypt, jamais le mot de passe brut |
| status | VARCHAR(20) | ACTIVE, SUSPENDED ; défaut ACTIVE |

### 2.3 user_roles

| Colonne | Type | Règle |
|---|---|---|
| user_id | UUID | FK users.id |
| role | VARCHAR(20) | MEMBER, DRIVER, ADMIN |

PK composite : (user_id, role). Les inscriptions publiques donnent MEMBER ; ADMIN est provisionné de manière contrôlée. Une approbation livreur ajoute DRIVER, sans retirer MEMBER. Chaque requête vérifie également l'état du compte et les autorisations applicables.

### 2.4 drivers

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK |
| user_id | UUID | FK users.id, UQ |
| vehicle_type | VARCHAR(40) | MOTORCYCLE, CAR |
| application_status | VARCHAR(20) | PENDING, APPROVED, REJECTED |
| available | BOOLEAN | FALSE par défaut ; TRUE seulement si APPROVED |
| rejection_reason | TEXT | NULL |
| reviewed_by | UUID | FK users.id, NULL |
| reviewed_at | TIMESTAMPTZ | NULL |

Un seul profil livreur par compte. Une nouvelle candidature après un refus réutilise la même ligne : elle repasse à PENDING et les colonnes de la décision sont vidées. Seul un livreur APPROVED et un compte ACTIVE peuvent devenir disponibles et accepter une nouvelle mission. L'approbation et l'ajout du rôle DRIVER se font dans une même transaction locale.

## 3. Book Service — books_db

### 3.1 ERD

```mermaid
erDiagram
    BOOKS ||--o{ BORROWINGS : concerne
    BOOKS {
        uuid id PK
        uuid owner_id
        varchar owner_name
        varchar title
        varchar author
        varchar category
        text description
        varchar condition
        varchar cover_path
        varchar status
    }
    BORROWINGS {
        uuid id PK
        uuid book_id FK
        uuid owner_id
        uuid borrower_id
        varchar borrower_name
        varchar status
        text owner_pickup_address
        timestamptz borrowed_at
        timestamptz returned_at
        uuid outbound_delivery_id
        uuid return_delivery_id
    }
```

### 3.2 books

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK |
| owner_id | UUID | REF users.id, propriétaire |
| owner_name | VARCHAR(120) | Copie du nom affiché, pour lire le catalogue sans appeler User Service |
| title | VARCHAR(200) | Non vide |
| author | VARCHAR(150) | Non vide |
| category | VARCHAR(80) | Code contrôlé par l'application : NOVEL, POETRY_THEATRE, YOUTH, COMICS, HISTORY, RELIGION, SELF_HELP, SCIENCE, EDUCATION, OTHER |
| description | TEXT | Description courte, 1 000 caractères maximum |
| condition | VARCHAR(30) | NEW, GOOD, USED, WORN |
| cover_path | VARCHAR(255) | Nom du fichier, généré par le serveur ; NULL avant ajout |
| status | VARCHAR(20) | AVAILABLE, RESERVED, BORROWED, UNAVAILABLE |

Une ligne représente un exemplaire physique. La couverture est stockée dans un volume persistant ; la base conserve uniquement sa référence. Un livre réservé ou emprunté n'est pas retirable. Les catégories et états du livre restent des listes simples pour éviter des tables de référence inutiles.

### 3.3 borrowings

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK |
| book_id | UUID | FK books.id |
| owner_id | UUID | REF users.id, propriétaire au moment de la demande |
| borrower_id | UUID | REF users.id |
| borrower_name | VARCHAR(120) | Copie du nom affiché au moment de la demande |
| status | VARCHAR(20) | PENDING, ACCEPTED, REJECTED, BORROWED, RETURNING, COMPLETED, CANCELLED |
| owner_pickup_address | TEXT | Adresse confirmée par le propriétaire, 300 caractères maximum ; NULL avant acceptation |
| outbound_delivery_id | UUID | REF deliveries.id, NULL |
| return_delivery_id | UUID | REF deliveries.id, NULL |
| accepted_at | TIMESTAMPTZ | NULL avant acceptation |
| borrowed_at | TIMESTAMPTZ | NULL avant réception aller |
| returned_at | TIMESTAMPTZ | NULL avant restitution vérifiée |

CHECK owner_id <> borrower_id. Le propriétaire de l'emprunt doit correspondre au propriétaire du livre. Les références aux missions servent à coordonner la création, le retour et l'annulation, sans FK interbase.

**Contrainte essentielle :** index unique partiel sur book_id lorsque status est ACCEPTED, BORROWED ou RETURNING. L'acceptation verrouille le livre, vérifie sa disponibilité, réserve le livre et accepte la demande dans une seule transaction Book Service. Les autres demandes en attente ne peuvent pas réussir tant que l'exemplaire est réservé ou emprunté : elles restent PENDING. Un second index unique partiel, sur (book_id, borrower_id) lorsque status est PENDING, empêche deux demandes en attente du même membre.

Toute modification d'un emprunt verrouille d'abord son livre, puis lit l'emprunt : les opérations sur un même livre passent donc l'une après l'autre.

L'emprunt n'a pas de durée dans cette version, donc pas de date d'échéance, de prolongation ni de pénalité.

## 4. Delivery Service — deliveries_db

### 4.1 ERD

```mermaid
erDiagram
    DELIVERIES ||--o{ VERIFICATION_CODES : verifie
    DELIVERIES ||--o| PAYMENTS : enregistre
    DELIVERIES o|--o{ INCIDENTS : signale
    DELIVERIES o|--o{ PENDING_SYNC : synchronise
    DELIVERIES {
        uuid id PK
        uuid borrowing_id
        uuid sender_id
        uuid recipient_id
        uuid payer_id
        uuid driver_id
        varchar type
        text pickup_address
        text destination_address
        numeric minimum_price
        numeric proposed_price
        varchar status
    }
    VERIFICATION_CODES {
        uuid id PK
        uuid delivery_id FK
        uuid holder_id
        varchar operation
        text code_ciphertext
        int failed_attempts
        timestamptz used_at
    }
    PAYMENTS {
        uuid id PK
        uuid delivery_id FK,UK
        numeric amount
        varchar status
    }
    PRICING_CONFIG {
        smallint id PK
        numeric minimum_price
        uuid updated_by
    }
    INCIDENTS {
        uuid id PK
        uuid delivery_id FK
        uuid borrowing_id
        uuid reporter_id
        text description
        varchar status
    }
    PENDING_SYNC {
        uuid id PK
        uuid delivery_id FK
        varchar event_type
        jsonb payload
        varchar status
    }
```

pricing_config est une configuration singleton indépendante ; son montant est copié dans la mission lors de sa confirmation, pas référencé comme prix dynamique.

### 4.2 deliveries

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK ; Idempotency-Key de la demande, réservée auprès de Book Service |
| borrowing_id | UUID | REF borrowings.id |
| type | VARCHAR(20) | OUTBOUND ou RETURN |
| sender_id | UUID | REF users.id |
| recipient_id | UUID | REF users.id |
| payer_id | UUID | REF users.id, emprunteur |
| driver_id | UUID | REF drivers.id, NULL avant affectation |
| book_title | VARCHAR(200) | Copie du titre à la confirmation |
| sender_name, recipient_name | VARCHAR(120) | Copies des noms à la confirmation |
| driver_name | VARCHAR(120) | Copie du nom à l'affectation, NULL avant |
| pickup_address | TEXT | Adresse confirmée de collecte |
| destination_address | TEXT | Adresse confirmée de remise |
| minimum_price | NUMERIC(10,2) | Minimum applicable à la confirmation ; >= 0 |
| proposed_price | NUMERIC(10,2) | Prix confirmé ; >= minimum_price |
| status | VARCHAR(20) | PENDING, ASSIGNED, PICKED_UP, IN_TRANSIT, DELIVERED, COMPLETED, CANCELLED, FAILED |
| assigned_at | TIMESTAMPTZ | NULL avant affectation |
| picked_up_at | TIMESTAMPTZ | NULL avant collecte vérifiée |
| delivered_at | TIMESTAMPTZ | NULL avant remise vérifiée |
| completed_at | TIMESTAMPTZ | NULL avant clôture |
| failure_reason | TEXT | NULL hors échec ; motif du livreur, lisible par les deux membres |

CHECK sender_id <> recipient_id et CHECK payer_id IN (sender_id, recipient_id). Le service valide l'identité de l'emprunteur, le type de mission et les participants auprès de Book Service.

CHECK driver_id renseigné sauf pour PENDING et CANCELLED. Le prix et les adresses confirmés sont conservés dans la mission. Chaque mission possède son propre montant.

Un index unique partiel sur (borrowing_id, type) excluant CANCELLED empêche deux missions non annulées du même type pour un emprunt, y compris une mission terminée ou échouée. Ce choix MVP autorise uniquement une nouvelle demande après annulation autorisée avant collecte et ne permet pas un remplacement automatique après échec.

### 4.3 verification_codes

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK |
| delivery_id | UUID | FK deliveries.id |
| holder_id | UUID | REF users.id, personne autorisée à présenter le code |
| operation | VARCHAR(20) | PICKUP ou DELIVERY |
| code_ciphertext | TEXT | Code chiffré, pas de texte clair |
| failed_attempts | INTEGER | >= 0 ; défaut 0 |
| used_at | TIMESTAMPTZ | NULL tant que non utilisé |
| blocked_at | TIMESTAMPTZ | NULL tant que non bloqué |

UQ (delivery_id, operation). Deux codes distincts sont générés par mission affectée. Le membre autorisé peut récupérer son code déchiffré via un endpoint protégé, mais le livreur ne peut pas consulter le code attendu. La clé de chiffrement (CODES_ENCRYPTION_KEY, AES-256-GCM) est conservée hors base et hors Git. Un code reste valable jusqu'à son usage ou la fin de la mission. La validation est atomique avec la transition de statut, limite les essais à 5 et refuse les codes utilisés, bloqués ou liés à une mission clôturée. Un code bloqué n'est jamais débloqué : le livreur déclare un échec. Aucun contournement de vérification.

### 4.4 payments

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK |
| delivery_id | UUID | FK deliveries.id, UQ |
| amount | NUMERIC(10,2) | >= 0, égal au proposed_price de la mission |
| status | VARCHAR(20) | PENDING ou PAID |
| paid_at | TIMESTAMPTZ | NULL avant enregistrement |

Un seul paiement simulé par mission. Il est initialisé à PENDING au moment de la confirmation ; PAID est enregistré par le livreur après la remise vérifiée. La mission passe à COMPLETED lorsque les preuves et le paiement simulé sont enregistrés.

### 4.5 pricing_config

| Colonne | Type | Règle |
|---|---|---|
| id | SMALLINT | PK, CHECK id = 1 |
| minimum_price | NUMERIC(10,2) | >= 0 ; 10.00 à l'initialisation |
| updated_by | UUID | REF users.id, NULL pour initialisation technique |
| updated_at | TIMESTAMPTZ | Date de modification |

Une seule ligne de configuration. L'administrateur modifie le prix minimum. Le prix final est validé contre la configuration au moment de la confirmation puis figé. Le montant supplémentaire est calculé par différence et ne nécessite pas de colonne.

### 4.6 incidents

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK |
| borrowing_id | UUID | REF borrowings.id |
| delivery_id | UUID | FK deliveries.id, NULL pour incident d'emprunt |
| reporter_id | UUID | REF users.id |
| category | VARCHAR(40) | BOOK_DAMAGED, BOOK_LOST, PERSON_ABSENT, DELAY, PAYMENT ou OTHER |
| description | TEXT | Obligatoire, 1 000 caractères au plus (vérifié par le service) |
| status | VARCHAR(20) | OPEN ou RESOLVED |
| resolution | TEXT | NULL avant résolution |
| resolved_by | UUID | REF users.id, NULL avant résolution |
| resolved_at | TIMESTAMPTZ | NULL avant résolution |

Si delivery_id est renseigné, la mission doit appartenir au même borrowing_id. Delivery Service vérifie l'auteur dans sa propre table `deliveries`, sans appeler Book Service : un membre doit être participant d'une mission de l'emprunt, le livreur doit être affecté à la mission indiquée, et au moins une mission concernée doit avoir eu un livreur. Le signalement ne modifie pas les preuves physiques ni la propriété du livre. Résoudre un incident ne signifie pas déclarer une mission réussie.

### 4.7 pending_sync

| Colonne | Type | Règle |
|---|---|---|
| id | UUID | PK, identifiant d'opération idempotente |
| delivery_id | UUID | FK deliveries.id, obligatoire |
| event_type | VARCHAR(40) | Type d'opération |
| payload | JSONB | Identifiants et données minimales à synchroniser |
| status | VARCHAR(20) | PENDING, PROCESSED ou FAILED (refus définitif) |
| attempts | INTEGER | >= 0 |
| next_retry_at | TIMESTAMPTZ | NULL après traitement |
| processed_at | TIMESTAMPTZ | NULL avant confirmation du service distant |

Types principaux : DELIVERY_CREATED, OUTBOUND_RECEIVED, RETURN_RECEIVED, DELIVERY_CANCELLED. Une opération est enregistrée dans la même transaction locale que le changement à synchroniser. Elle est envoyée aussitôt après, puis une tâche planifiée réessaie les opérations PENDING, avec une attente de 10 secondes qui double jusqu'à 5 minutes. Les opérations d'une mission partent dans l'ordre. Book Service valide l'identifiant de la mission courante et applique uniquement les transitions attendues ; un événement répété ne réexécute pas une opération déjà effectuée.

Les erreurs métier définitives passent l'opération à FAILED ; elles sont journalisées et signalées pour examen, sans réessais incessants.

## 5. Relations entre microservices

| Référence | Validation par |
|---|---|
| books.owner_id | User Service |
| borrowings.owner_id / borrower_id | User Service |
| borrowings.outbound_delivery_id / return_delivery_id | Delivery Service |
| deliveries.borrowing_id | Book Service |
| deliveries.sender_id / recipient_id / payer_id | Book Service et User Service |
| deliveries.driver_id | User Service |
| verification_codes.holder_id | Delivery Service, selon les participants |
| incidents.borrowing_id / reporter_id | Delivery Service, par les participants de ses missions ; reporter_id vient du jeton |

Le propriétaire et l'emprunteur ne changent pas au cours d'un emprunt. Les deux missions utilisent les mêmes participants, dans un ordre inverse. Les adresses exactes sont propres à la mission et ne sont ni publiques ni visibles dans le catalogue.

## 6. Contraintes transactionnelles et états

| Opération | Contrôle |
|---|---|
| Acceptation d'un emprunt | Verrouillage du livre + mise à jour de l'emprunt et du livre dans la même transaction |
| Confirmation d'une livraison | Validation du prêt, réservation de la référence de mission auprès de Book Service et création idempotente sous le même UUID |
| Affectation d'un livreur | UPDATE conditionnel du statut PENDING vers ASSIGNED ; une seule réussite |
| Validation d'un code | Validation, usage unique, horodatage et transition de la mission dans une transaction locale |
| Paiement simulé | Une seule ligne par mission ; modification vers PAID uniquement après remise |
| Réception aller | OUTBOUND_RECEIVED : emprunt BORROWED et livre BORROWED |
| Confirmation retour | DELIVERY_CREATED pour RETURN : emprunt RETURNING ; livre BORROWED |
| Réception retour | RETURN_RECEIVED : emprunt COMPLETED et livre AVAILABLE |
| Annulation | Avant affectation ; annulation de la mission confirmée avant libération de la réservation ou du lien au retour |
| Échec | Mission FAILED ; conserver la dernière étape vérifiée, l'emprunt et l'indisponibilité du livre |

Book Service réserve atomiquement le lien à la mission aller ou retour avant sa création définitive et refuse une deuxième réservation incompatible. Une demande répétée réutilise le même UUID. Une réservation non finalisée est conservée jusqu'à réconciliation ou annulation confirmée ; elle ne doit pas provoquer une libération automatique du livre.

L'annulation et la création de mission doivent être coordonnées via ce lien. En cas d'incertitude, le système bloque une nouvelle opération conflictuelle et signale le problème. Il n'existe pas de transaction distribuée : la cohérence entre services est assurée progressivement par la synchronisation idempotente. Les reprises avancées après un échec sont hors MVP.

La réception physique et la clôture financière simulée sont distinctes : le statut de l'emprunt évolue après vérification de la remise, même si la mission attend encore son paiement simulé.

## 7. Index principaux

| Base | Index / contrainte |
|---|---|
| users_db | users(email) UNIQUE ; drivers(user_id) UNIQUE |
| users_db | USER_ROLES PK composite (user_id, role) ; drivers(application_status, available) |
| books_db | books(owner_id) ; books(status, category) ; recherche simple par titre et auteur |
| books_db | borrowings(borrower_id, status) ; borrowings(owner_id, status) ; unique partiel actif sur book_id |
| deliveries_db | deliveries(driver_id, status) ; deliveries(status) ; deliveries(sender_id) ; deliveries(recipient_id) ; index partiel unique (borrowing_id, type) hors CANCELLED |
| deliveries_db | verification_codes(delivery_id, operation) UNIQUE ; payments(delivery_id) UNIQUE |
| deliveries_db | incidents(status) ; pending_sync(status, next_retry_at) ; pending_sync(delivery_id) |

Pour le catalogue initial, une recherche SQL insensible à la casse suffit. Aucun moteur de recherche externe n'est nécessaire.

## 8. Migrations

Chaque microservice métier conserve ses migrations Flyway dans src/main/resources/db/migration.

- user-service : V1__create_users_and_roles.sql, V2__create_drivers.sql
- book-service : V1__create_books.sql, V2__create_borrowings.sql
- delivery-service : V1__create_deliveries_and_pricing.sql, V2__create_verification_codes_and_payments.sql, V3__create_incidents_and_pending_sync.sql

Le script d'initialisation PostgreSQL crée les trois bases, leurs propriétaires et droits limités. Les migrations créent les tables et contraintes ; Hibernate valide le schéma plutôt que de le modifier automatiquement.

## 9. Points à valider avant implémentation

- Validation des flux de récupération après une annulation.

Ce document décrit les modèles logiques et contraintes proposés. Les migrations SQL effectives et les tests de concurrence seront réalisés pendant l'implémentation.
