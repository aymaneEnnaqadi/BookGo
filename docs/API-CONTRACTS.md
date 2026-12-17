# BookGo — Contrats d'API REST

**Version :** 1.0 — proposition à valider  
**Références :** PRD v1.2, SFD v1.0, TECHNICAL-SPEC v1.3, DATABASE v1.0, SCREEN-INVENTORY v1.0

## 1. Conventions

- Les applications Flutter et React passent par l'API Gateway : http://localhost:8080/api/v1 en développement sur la machine hôte. L'émulateur ou un appareil physique utilise une adresse accessible adaptée à son environnement.
- Les chemins ci-dessous sont relatifs à /api/v1, sauf les API internes.
- Format JSON UTF-8 ; dates ISO 8601 en UTC ; identifiants UUID ; montants MAD décimaux à deux chiffres, transmis sous forme de chaînes (ex. "15.00").
- Les noms de champs JSON sont en camelCase ; les statuts reprennent les énumérations de DATABASE.md.
- Authentification : Authorization: Bearer <accessToken>. Le serveur déduit l'identité du jeton et ne fait pas confiance aux identifiants d'acteur fournis par le client.
- Les opérations de lecture renvoient 200 ; les créations 201 ; les opérations sans réponse 204. Les erreurs utilisent la structure ci-dessous.
- Les listes sont paginées : page (défaut 0), size (défaut 20, maximum 100). Chaque liste possède content, page, size et totalElements.
- Les réponses ne contiennent jamais de mot de passe, de hash, de clé de chiffrement ni de code attendu destiné à un autre participant.

### Format d'erreur commun

```json
{
  "code": "DELIVERY_ALREADY_ASSIGNED",
  "message": "Cette mission est déjà attribuée.",
  "fieldErrors": [],
  "traceId": "request-id"
}
```

fieldErrors contient, si nécessaire, des objets {field, message}. Le statut HTTP est transmis par le serveur.

| HTTP | Utilisation |
|---|---|
| 400 | Données invalides, montant insuffisant, code incorrect |
| 401 | Jeton manquant, invalide ou expiré |
| 403 | Action interdite ou compte inactif |
| 404 | Ressource inexistante ou masquée à un tiers |
| 409 | Conflit de réservation, d'affectation ou de statut |
| 429 | Limite de tentatives atteinte |
| 500 | Erreur interne |
| 503 | Service nécessaire temporairement indisponible |

### Autorisations

PUBLIC : inscription et connexion. MEMBER : espace lecteur. DRIVER : espace livreur approuvé. ADMIN : espace administration. PARTICIPANT : propriétaire, emprunteur ou livreur affecté selon les droits de l'opération. SELF : titulaire du compte authentifié. Le rôle DRIVER peut être ajouté au rôle MEMBER.

## 2. User Service

### 2.1 Modèles de réponse

| DTO | Champs |
|---|---|
| UserDto | id, fullName, email, phone, roles[], status |
| DriverDto | id, userId, vehicleType, applicationStatus, available, rejectionReason (facultatif) |
| AdminDriverDto | DriverDto + compte du candidat : fullName, email, phone |
| AuthDto | accessToken, tokenType, expiresInSeconds, user (UserDto) |

vehicleType vaut MOTORCYCLE ou CAR. applicationStatus vaut PENDING, APPROVED ou REJECTED.

Les informations de profil sont accessibles uniquement au titulaire et à l'administration autorisée.

### 2.2 Endpoints

| Méthode et route | Accès | Entrée | Réponse |
|---|---|---|---|
| POST /auth/register | PUBLIC | fullName, email, phone, password | 201 UserDto |
| POST /auth/login | PUBLIC | email, password | 200 AuthDto |
| GET /users/me | SELF | — | 200 UserDto |
| PUT /users/me | SELF | fullName, email, phone | 200 UserDto |
| POST /drivers/apply | MEMBER | vehicleType | 201 DriverDto |
| GET /drivers/me | SELF | — | 200 DriverDto ; 404 si aucune candidature |
| PATCH /drivers/availability | DRIVER | available (booléen) | 200 DriverDto |
| GET /admin/users | ADMIN | page, size, status? | 200 page de UserDto, par nom |
| PATCH /admin/users/{id}/status | ADMIN | status : ACTIVE ou SUSPENDED | 200 UserDto |
| GET /admin/drivers | ADMIN | page, size, applicationStatus? | 200 page de AdminDriverDto ; candidatures en attente d'abord, puis la dernière modifiée |
| PATCH /admin/drivers/{id}/status | ADMIN | applicationStatus : APPROVED ou REJECTED, rejectionReason? | 200 AdminDriverDto |

L'inscription crée un compte MEMBER ; role n'est pas accepté dans le corps de la requête. L'approbation livreur ajoute DRIVER. Seul un livreur approuvé et actif peut passer disponible. La déconnexion supprime le jeton côté client ; aucun refresh token n'est exigé pour le MVP. Une nouvelle connexion actualise les rôles après une approbation. Le jeton dure 3 heures, sans renouvellement ; les opérations sensibles vérifient aussi l'état actuel du compte.

Candidature livreur :

- Un compte a un seul profil livreur. Après un refus, POST /drivers/apply renvoie le même profil en attente (même id) et efface l'ancienne décision. Une candidature en attente ou approuvée donne 409 DRIVER_APPLICATION_EXISTS.
- Un administrateur répond une seule fois à une candidature en attente ; une deuxième réponse donne 409 INVALID_APPLICATION_STATE. rejectionReason est facultatif (500 caractères maximum) et ignoré pour une approbation.
- PATCH /drivers/availability vérifie le rôle DRIVER du jeton, puis relit la candidature et l'état du compte.

Administration des comptes :

- Les routes /admin/** relisent le compte de l'administrateur : 403 ACCOUNT_INACTIVE s'il est suspendu.
- PATCH /admin/users/{id}/status passe un compte de ACTIVE à SUSPENDED ou l'inverse ; répéter la même décision renvoie le compte inchangé. Un compte ADMIN, y compris le sien, ne peut pas être suspendu : 409 INVALID_ACCOUNT_STATE.
- Un compte suspendu ne peut plus se connecter, et les opérations qui relisent l'état du compte le refusent avec 403 ACCOUNT_INACTIVE, même avec un jeton encore valide. Il peut terminer une mission acceptée et signaler un problème, car il peut avoir le livre. La réactivation rend l'accès sans autre changement.

Règles de saisie, appliquées à l'inscription et à la modification du profil :

| Champ | Règle |
|---|---|
| fullName | Obligatoire, 120 caractères maximum |
| email | Obligatoire, 254 caractères maximum ; enregistré en minuscules |
| phone | Obligatoire ; 9 à 15 chiffres, avec ou sans + ; espaces, points et tirets retirés |
| password | Obligatoire ; 8 caractères minimum, 72 octets maximum (limite de BCrypt) ; inscription uniquement |

Un email inconnu et un mot de passe incorrect donnent la même réponse INVALID_CREDENTIALS. ACCOUNT_INACTIVE n'est renvoyé à la connexion que si le mot de passe est correct.

Le premier compte ADMIN est créé au démarrage de User Service à partir des variables ADMIN_*, s'il n'en existe aucun. Aucune route ne permet de le créer, et un compte existant n'est jamais promu.

### 2.3 Exemple : connexion

Requête POST /auth/login :

```json
{"email":"lecteur@example.com","password":"<mot de passe>"}
```

Réponse 200 (valeurs fictives) :

```json
{
  "accessToken":"<jwt>",
  "tokenType":"Bearer",
  "expiresInSeconds":10800,
  "user":{
    "id":"10000000-0000-4000-8000-000000000001",
    "fullName":"Aymane",
    "email":"lecteur@example.com",
    "phone":"+212600000000",
    "roles":["MEMBER"],
    "status":"ACTIVE"
  }
}
```

## 3. Book Service

### 3.1 Modèles

| DTO | Champs |
|---|---|
| BookDto | id, ownerId, ownerName, title, author, category, description, condition, coverUrl (nullable), status |
| BorrowingDto | id, bookId, bookTitle, bookAuthor, bookCoverUrl (nullable), bookStatus, ownerId, ownerName, borrowerId, borrowerName, status, createdAt, acceptedAt?, borrowedAt?, returnedAt?, outboundDeliveryId?, returnDeliveryId? |
| AdminBorrowingDto | Les mêmes champs que BorrowingDto ; l'adresse du propriétaire n'y est jamais |

ownerName est un nom d'affichage ; aucun contact ou adresse n'est exposé dans le catalogue. Book Service en garde une copie, mise à jour sur tous les livres du membre quand il publie ou modifie un livre : après un changement de nom, l'ancien nom peut rester visible jusque-là. L'adresse du propriétaire confirmée à l'acceptation reste privée : aucun BorrowingDto ne la contient, et elle est transmise à Delivery Service uniquement par l'API interne.

Dans BorrowingDto, les champs book… et ownerName décrivent le livre tel qu'il est maintenant. borrowerName est le nom affiché au moment de la demande. createdAt est la date de la demande.

coverUrl (et bookCoverUrl) est relatif à /api/v1, par exemple /books/{id}/cover?v=<version>. Il change avec la photo, qui peut donc être gardée en cache ; sa lecture exige le jeton.

Règles de saisie d'un livre, à la publication et à la modification :

| Champ | Règle |
|---|---|
| title | Obligatoire, 200 caractères maximum |
| author | Obligatoire, 150 caractères maximum |
| category | Obligatoire : NOVEL, POETRY_THEATRE, YOUTH, COMICS, HISTORY, RELIGION, SELF_HELP, SCIENCE, EDUCATION ou OTHER |
| description | Obligatoire, 1 000 caractères maximum |
| condition | Obligatoire : NEW, GOOD, USED ou WORN |

Les textes affichés pour ces valeurs sont dans DESIGN.md, section 7.

### 3.2 Endpoints

| Méthode et route | Accès | Entrée | Réponse |
|---|---|---|---|
| GET /books | MEMBER | q?, category?, owner=me?, page, size | 200 page de BookDto |
| GET /books/{id} | MEMBER | — | 200 BookDto |
| POST /books | MEMBER | title, author, category, description, condition | 201 BookDto |
| PUT /books/{id} | Propriétaire | mêmes champs que création | 200 BookDto |
| DELETE /books/{id} | Propriétaire | — | 204 ; retrait logique |
| PUT /books/{id}/cover | Propriétaire | multipart/form-data, champ file | 200 BookDto |
| GET /books/{id}/cover | Membre autorisé | — | 200 image binaire |
| POST /borrowings | MEMBER | bookId | 201 BorrowingDto |
| GET /borrowings | MEMBER | scope=all/incoming/outgoing?, status? (répétable), bookId?, page, size | 200 page de BorrowingDto |
| GET /borrowings/{id} | Propriétaire ou emprunteur | — | 200 BorrowingDto |
| PATCH /borrowings/{id}/accept | Propriétaire | ownerPickupAddress | 200 BorrowingDto |
| PATCH /borrowings/{id}/reject | Propriétaire | — | 200 BorrowingDto |
| PATCH /borrowings/{id}/cancel | Emprunteur ; propriétaire après son acceptation | — | 200 BorrowingDto après annulation valide |
| GET /admin/borrowings | ADMIN | status? (répétable), page, size | 200 page de AdminBorrowingDto, du plus récent au plus ancien ; 503 si User Service ne répond pas |

La couverture est une image JPEG ou PNG de 5 Mo et 25 millions de pixels maximum ; sinon, 400 INVALID_COVER. Le contenu du fichier est vérifié, pas seulement son type annoncé. Le serveur redessine l'image en JPEG, 1 200 px au plus sur le grand côté, ce qui supprime les données cachées de la photo, dont la position GPS. Le client envoie d'abord le livre, puis la couverture.

Le catalogue ne montre que les livres AVAILABLE, du plus récent au plus ancien. q cherche dans le titre et l'auteur, sans tenir compte des majuscules. owner=me renvoie tous les livres du titulaire, quel que soit leur statut.

Publier, modifier, retirer un livre et envoyer une couverture vérifient l'état du compte auprès de User Service : 403 ACCOUNT_INACTIVE si le compte est suspendu, 503 SERVICE_UNAVAILABLE si le service ne répond pas. Un autre membre que le propriétaire reçoit 403 ACCESS_DENIED.

Le retrait est définitif : le livre passe UNAVAILABLE, reste visible pour son propriétaire et donne 404 aux autres. Répéter le retrait renvoie 204. Retirer un livre RESERVED ou BORROWED, ou modifier un livre retiré, renvoie 409 BOOK_UNAVAILABLE. Le retrait refuse les demandes encore PENDING ; leurs emprunteurs voient toujours la couverture du livre.

Demander un emprunt exige un livre AVAILABLE : 404 s'il est retiré, 409 BOOK_UNAVAILABLE s'il est RESERVED ou BORROWED, 400 OWN_BOOK_BORROWING pour son propre livre. Une demande déjà PENDING pour le même emprunteur et le même livre est réutilisée au lieu d'être recréée, sous verrou local du livre.

Accepter réserve le livre dans la même transaction. ownerPickupAddress est obligatoire, 300 caractères maximum. Les autres demandes du livre restent PENDING ; les accepter renvoie 409 BOOK_UNAVAILABLE tant que le livre n'est pas redevenu AVAILABLE. Le zéro doublon actif est aussi garanti par les contraintes du modèle.

L'emprunteur annule sa demande PENDING. Après l'acceptation, l'emprunteur ou le propriétaire peut annuler tant qu'aucune mission n'est liée, ce qui rend le livre AVAILABLE. Une annulation après collecte est interdite ; une mission liée doit être annulée avant libération de la réservation. Toute autre transition renvoie 409 INVALID_BORROWING_STATE.

Demander, accepter, refuser et annuler vérifient l'état du compte auprès de User Service, comme pour les livres. Un tiers reçoit 404 ; un participant qui n'a pas droit à l'action reçoit 403 ACCESS_DENIED.

GET /borrowings va du plus récent au plus ancien ; avec scope=incoming, les demandes PENDING passent en premier.

### 3.3 Exemple : publier puis demander un emprunt

POST /books :

```json
{"title":"Atomic Habits","author":"James Clear","category":"SELF_HELP","description":"Lu une fois, sans annotation.","condition":"GOOD"}
```

POST /borrowings :

```json
{"bookId":"20000000-0000-4000-8000-000000000001"}
```

Réponse 201 :

```json
{
  "id":"30000000-0000-4000-8000-000000000001",
  "bookId":"20000000-0000-4000-8000-000000000001",
  "bookTitle":"Atomic Habits",
  "bookAuthor":"James Clear",
  "bookCoverUrl":null,
  "bookStatus":"AVAILABLE",
  "ownerId":"10000000-0000-4000-8000-000000000002",
  "ownerName":"Youssef Amrani",
  "borrowerId":"10000000-0000-4000-8000-000000000001",
  "borrowerName":"Salma Bennani",
  "status":"PENDING",
  "createdAt":"2026-12-16T10:00:00Z",
  "acceptedAt":null,
  "borrowedAt":null,
  "returnedAt":null,
  "outboundDeliveryId":null,
  "returnDeliveryId":null
}
```

## 4. Delivery Service

### 4.1 Modèles

| DTO | Champs |
|---|---|
| PricingDto | minimumPrice, currency ("MAD"), updatedAt |
| DeliverySummaryDto | id, type, proposedPrice, currency, pickupCityOrArea, destinationCityOrArea, status |
| DeliveryDto | id, borrowingId, type, bookTitle, senderId, senderName, recipientId, recipientName, payerId, driverId?, driverName?, pickupAddress, destinationAddress, minimumPrice, proposedPrice, currency, status, paymentStatus, createdAt, assignedAt?, pickedUpAt?, deliveredAt?, completedAt?, failureReason? |
| CodeDto | operation, code |
| IncidentDto | id, borrowingId, deliveryId?, category, description, status, resolution?, createdAt |
| AdminIncidentDto | IncidentDto + resolvedAt?, reporterId, reporterName?, reporterRole?, bookTitle? |

category : BOOK_DAMAGED, BOOK_LOST, PERSON_ABSENT, DELAY, PAYMENT ou OTHER. resolution est la réponse d'un administrateur. reporterRole vaut OWNER, BORROWER ou DRIVER ; reporterName, reporterRole et bookTitle sont lus dans les missions de l'emprunt, avec les noms qu'elles ont gardés.

DeliverySummaryDto est utilisé avant affectation : aucun code, contact ou adresse précise. Les quartiers sont facultatifs dans le résumé : ils proviennent uniquement d'une zone générale identifiable sans divulguer l'adresse précise ; sinon ils sont null. Le serveur ne renvoie qu'une ville marocaine de sa liste, reconnue à la fin de l'adresse (« Agdal, Rabat » donne « Rabat »). DeliveryDto complet est réservé aux participants autorisés et à l'administration. failureReason est le motif écrit par le livreur après un échec ; les deux membres peuvent le lire. L'administration ne reçoit pas les codes secrets.

### 4.2 Endpoints tarifaires et missions

| Méthode et route | Accès | Entrée | Réponse |
|---|---|---|---|
| GET /pricing | MEMBER ou ADMIN | — | 200 PricingDto |
| PUT /admin/pricing | ADMIN | minimumPrice | 200 PricingDto |
| POST /deliveries | Emprunteur | borrowingId, type, borrowerAddress, proposedPrice ; Idempotency-Key UUID | 201 DeliveryDto |
| GET /deliveries | MEMBER / DRIVER | scope=member/driver?, status? (répétable), page, size | 200 page de DeliverySummaryDto |
| GET /deliveries/available | DRIVER disponible | page, size | 200 page de DeliverySummaryDto |
| GET /deliveries/{id} | Participant, livreur éligible ou ADMIN | — | 200 DeliveryDto ; résumé pour un livreur éligible avant affectation |
| PATCH /deliveries/{id}/accept | DRIVER disponible | — | 200 DeliveryDto |
| POST /deliveries/{id}/refuse | DRIVER disponible | — | 204 ; mission inchangée |
| GET /deliveries/{id}/code | Membre remettant ou recevant | operation=PICKUP ou DELIVERY | 200 CodeDto |
| POST /deliveries/{id}/verify-pickup | Livreur affecté | code | 200 DeliveryDto |
| PATCH /deliveries/{id}/start | Livreur affecté | — | 200 DeliveryDto |
| POST /deliveries/{id}/verify-delivery | Livreur affecté | code | 200 DeliveryDto |
| POST /deliveries/{id}/payment | Livreur affecté | — | 200 DeliveryDto |
| PATCH /deliveries/{id}/cancel | Emprunteur, avant affectation | — | 200 DeliveryDto |
| POST /deliveries/{id}/failure | Livreur affecté | reason | 200 DeliveryDto |
| GET /admin/deliveries | ADMIN | status? (répétable), type?, page, size | 200 page de DeliveryDto, du plus récent au plus ancien, sans aucun code |

Type : OUTBOUND ou RETURN. Pour OUTBOUND, l'adresse propriétaire confirmée par Book Service est l'adresse de collecte ; pour RETURN, elle est l'adresse de destination. borrowerAddress forme l'autre adresse. Les participants et le payeur sont dérivés de l'emprunt par le serveur.

borrowerAddress est obligatoire, 300 caractères maximum. bookTitle et les noms sont ceux du moment de la confirmation ou de l'affectation.

L'Idempotency-Key identifie la demande de création et devient l'id de la mission ; le client réutilise le même UUID si une réponse est perdue, et reçoit alors la même mission. S'il a perdu la clé alors que l'emprunt a déjà un outboundDeliveryId (ou returnDeliveryId) dont la mission donne 404, il reprend cet identifiant comme clé : la mission réservée est alors créée. Si la clé est associée à une demande différente ou à un autre acteur, l'opération est refusée avec 409 DELIVERY_ALREADY_EXISTS.

Le prix proposé doit être >= au minimum actuel lors de la confirmation ; 400 PRICE_BELOW_MINIMUM en cas contraire. Le minimum et le prix proposé sont figés dans la mission. Le livreur ne peut pas modifier le prix. Le refus ne retire pas la mission des offres des autres livreurs.

En cas de synchronisation temporairement indisponible, le client ne doit pas créer une seconde mission. Il réessaie la même demande ou relit l'emprunt et sa mission. Si Book Service ne répond pas avant la création, la réponse est 503 SERVICE_UNAVAILABLE ; s'il ne répond pas après, la mission est créée (201) et le serveur lui envoie l'événement plus tard.

GET /deliveries va du plus récent au plus ancien. scope=member (par défaut) donne les missions que l'utilisateur envoie ou reçoit ; scope=driver donne celles qu'il transporte. GET /deliveries/available commence par la plus ancienne et ne contient pas les missions dont le livreur est l'expéditeur ou le destinataire.

Créer une mission, changer le prix minimum et accepter une mission vérifient l'état du compte auprès de User Service : 403 ACCOUNT_INACTIVE si le compte est suspendu. Accepter, refuser et voir les missions disponibles exigent le rôle DRIVER dans le jeton, puis un profil approuvé (403 DRIVER_NOT_APPROVED) et disponible (409 DRIVER_UNAVAILABLE).

Un participant ne peut pas transporter son propre livre : 403 ACCESS_DENIED, car il pourrait lire l'un des deux codes. Le livreur affecté qui répète son acceptation reçoit la même mission ; un autre livreur reçoit 409 DELIVERY_ALREADY_ASSIGNED. Une mission masquée donne 404.

### 4.3 Exemple : confirmer une livraison

POST /deliveries  
Idempotency-Key: 40000000-0000-4000-8000-000000000001

```json
{
  "borrowingId":"30000000-0000-4000-8000-000000000001",
  "type":"OUTBOUND",
  "borrowerAddress":"El Menzah, Rabat",
  "proposedPrice":"15.00"
}
```

Réponse 201 :

```json
{
  "id":"40000000-0000-4000-8000-000000000001",
  "borrowingId":"30000000-0000-4000-8000-000000000001",
  "type":"OUTBOUND",
  "bookTitle":"Atomic Habits",
  "senderId":"10000000-0000-4000-8000-000000000002",
  "senderName":"Youssef Amrani",
  "recipientId":"10000000-0000-4000-8000-000000000001",
  "recipientName":"Salma Bennani",
  "payerId":"10000000-0000-4000-8000-000000000001",
  "driverId":null,
  "driverName":null,
  "pickupAddress":"Agdal, Rabat",
  "destinationAddress":"El Menzah, Rabat",
  "minimumPrice":"10.00",
  "proposedPrice":"15.00",
  "currency":"MAD",
  "status":"PENDING",
  "paymentStatus":"PENDING"
}
```

### 4.4 Vérification et paiement

Le membre autorisé utilise GET /deliveries/{id}/code pour l'opération concernée uniquement, après affectation. Le livreur n'a pas accès à cet endpoint pour le code attendu.

Le livreur envoie POST /deliveries/{id}/verify-pickup ou verify-delivery :

```json
{"code":"123456"}
```

PICKUP est le code de l'expéditeur et DELIVERY celui du destinataire. L'autre participant reçoit 403 ACCESS_DENIED et toute autre personne 404. Avant l'affectation ou après un échec, la réponse est 409 INVALID_DELIVERY_STATE ; après usage, 409 CODE_ALREADY_USED ; après le blocage du code, 429 CODE_ATTEMPTS_EXCEEDED.

Un code reste valable jusqu'à son usage ou la fin de la mission. Il a six chiffres. Cinq essais sont permis par code ; les codes ne sont jamais inclus dans les journaux.

| Réponse à un code | Cas |
|---|---|
| 400 VALIDATION_ERROR | Le code n'a pas six chiffres ; aucun essai n'est compté |
| 400 INVALID_CODE | Code incorrect ; le message donne le nombre d'essais restants, et le statut ne change pas |
| 429 CODE_ATTEMPTS_EXCEEDED | Cinquième code incorrect, puis tout essai suivant, même avec le bon code |
| 409 CODE_ALREADY_USED | Code déjà utilisé, par exemple si la première réponse a été perdue : relire la mission |
| 409 INVALID_DELIVERY_STATE | La mission n'est pas à cette étape ; aucun essai n'est compté |

Un code bloqué le reste. Le livreur déclare alors un échec.

Transitions autorisées :

| Action | État requis | Nouvel état |
|---|---|---|
| Accepter | PENDING | ASSIGNED |
| Vérifier collecte | ASSIGNED | PICKED_UP |
| Démarrer transport | PICKED_UP | IN_TRANSIT |
| Vérifier remise | IN_TRANSIT | DELIVERED |
| Enregistrer paiement simulé | DELIVERED | COMPLETED |
| Annuler | PENDING | CANCELLED |
| Enregistrer échec | ASSIGNED, PICKED_UP ou IN_TRANSIT | FAILED |

L'emprunteur, et lui seul, annule une mission tant qu'aucun livreur ne l'a acceptée : le propriétaire reçoit 403 ACCESS_DENIED, toute autre personne 404. Après l'acceptation, la réponse est 409 INVALID_DELIVERY_STATE ; une annulation et une acceptation simultanées ne réussissent pas toutes les deux. Annuler de nouveau renvoie la mission annulée. L'annulation vérifie l'état du compte (403 ACCOUNT_INACTIVE) et envoie DELIVERY_CANCELLED à Book Service, qui libère alors le lien de l'emprunt : une autre mission peut être demandée, ou l'emprunt annulé. Sur un retour, le livreur prend le paiement en espèces à la collecte, chez l'emprunteur, et l'enregistre après la remise.

Le paiement ne reçoit pas de montant depuis le client : le serveur enregistre le prix confirmé de la mission. Un appel répété après paiement renvoie l'état existant, sans créer de paiement supplémentaire. De même, répéter start ou failure renvoie la mission inchangée ; le premier motif est conservé.

Le motif d'un échec (reason) est obligatoire, 500 caractères maximum. Après un échec, Book Service ne reçoit aucun événement : le livre reste indisponible et la mission n'est pas remplacée.

Ces cinq routes exigent le rôle DRIVER et sont réservées au livreur affecté : un participant reçoit 403 ACCESS_DENIED, toute autre personne 404. Un livreur devenu indisponible ou suspendu peut terminer la mission qu'il a acceptée, car il peut avoir le livre.

La réception vérifiée déclenche la synchronisation avec Book Service, indépendamment de la clôture du paiement. La remise aller démarre l'emprunt ; la remise retour termine l'emprunt et rend le livre disponible.

### 4.5 Signalements

| Méthode et route | Accès | Entrée | Réponse |
|---|---|---|---|
| POST /incidents | PARTICIPANT | borrowingId, deliveryId?, category, description | 201 IncidentDto |
| GET /incidents | MEMBER | borrowingId?, page, size | 200 page des incidents de l'auteur, du plus récent au plus ancien |
| GET /admin/incidents | ADMIN | status?, page, size | 200 page de AdminIncidentDto ; ouverts d'abord, puis du plus récent au plus ancien |
| PATCH /admin/incidents/{id}/resolve | ADMIN | resolution | 200 AdminIncidentDto |

Un signalement suit l'affectation d'un livreur. Avec deliveryId, les deux membres et le livreur affecté à cette mission peuvent l'envoyer ; sans deliveryId, il concerne l'emprunt et seuls ses deux membres peuvent l'envoyer. Delivery Service le vérifie avec ses propres missions, sans appeler Book Service : une mission d'un autre emprunt, ou un emprunt dont l'utilisateur n'est pas membre, donne 404 ; tant qu'aucun livreur n'a accepté, 409 INVALID_DELIVERY_STATE. description est obligatoire, 1000 caractères maximum. Le même signalement ouvert envoyé de nouveau (réponse perdue) renvoie le premier. Un compte suspendu peut signaler un problème, car il peut avoir le livre.

Chacun lit seulement ses propres signalements ; l'administration les voit tous. resolution est obligatoire, 1000 caractères maximum ; elle est enregistrée une seule fois, avec l'administrateur et la date : une deuxième réponse, même simultanée, donne 409 INVALID_INCIDENT_STATE. L'auteur lit la réponse dans GET /incidents. Ces routes relisent le compte de l'administrateur (403 ACCOUNT_INACTIVE). Un signalement ne change ni la mission ni l'emprunt, et un incident résolu ne valide pas une remise non effectuée.

## 5. API internes

Les appels suivants ont lieu directement entre microservices, via Eureka et un client REST load-balanced. Ils ne sont pas routés publiquement par la Gateway. Les endpoints internes requièrent des identifiants de service dédiés, envoyés en HTTP Basic (INTERNAL_API_USER et INTERNAL_API_PASSWORD) ; le jeton d'un utilisateur n'y donne pas accès. Les noms et champs ci-dessous sont le contrat proposé.

| Destination | Méthode et endpoint interne | Entrée / réponse |
|---|---|---|
| User Service | GET /internal/users/{id} | id, displayName, active, roles ; contact seulement si nécessaire et autorisé |
| User Service | GET /internal/drivers/{id}/eligibility | driverId, userId, approved, available, accountActive |
| User Service | GET /internal/drivers/by-user/{userId}/eligibility | Même réponse ; recherche par compte |
| Book Service | POST /internal/borrowings/{id}/reserve-delivery | deliveryId, type, borrowerId ; borrowingId, status, bookTitle, ownerId, ownerName, ownerAddress, borrowerId, borrowerName |
| Book Service | POST /internal/borrowings/{id}/sync | operationId, deliveryId, type, eventType, occurredAt ; 204 |

Delivery Service n'expose aucune API interne : l'emprunteur annule sa mission lui-même, puis l'emprunt si besoin.

Pour le contrôle d'éligibilité lors de l'acceptation, le service résout le profil livreur du userId authentifié via l'endpoint by-user ; le client ne choisit jamais l'identité du livreur affecté.

Événements de synchronisation : DELIVERY_CREATED, OUTBOUND_RECEIVED, RETURN_RECEIVED, DELIVERY_CANCELLED. Book Service vérifie l'identité de la mission réservée et la transition attendue avant de confirmer l'opération.

Les appels répétés avec la même opération doivent être sans effet supplémentaire. Delivery Service conserve les opérations non synchronisées et procède à des réessais. Un conflit métier définitif est signalé plutôt que réessayé indéfiniment.

reserve-delivery répété avec le même deliveryId donne la même réponse ; un autre deliveryId reçoit 409 DELIVERY_ALREADY_EXISTS. Un emprunt qui n'est pas au bon moment (ACCEPTED pour OUTBOUND, BORROWED pour RETURN) donne 409 INVALID_BORROWING_STATE.

## 6. Codes d'erreur métier principaux

| Code | HTTP | Condition |
|---|---|---|
| VALIDATION_ERROR | 400 | Champs invalides, détaillés dans fieldErrors |
| INVALID_REQUEST | 4xx | Requête illisible ou non prise en charge |
| NOT_FOUND | 404 | Ressource inexistante ou masquée |
| INTERNAL_ERROR | 500 | Erreur interne, retrouvée dans les journaux grâce à traceId |
| EMAIL_ALREADY_EXISTS | 409 | Adresse email déjà utilisée |
| INVALID_CREDENTIALS | 401 | Identifiants incorrects |
| UNAUTHENTICATED | 401 | Jeton manquant, invalide ou expiré, ou compte inexistant |
| ACCESS_DENIED | 403 | Rôle insuffisant pour cette ressource |
| ACCOUNT_INACTIVE | 403 | Compte suspendu |
| DRIVER_APPLICATION_EXISTS | 409 | Candidature déjà en attente ou approuvée |
| INVALID_APPLICATION_STATE | 409 | Candidature qui a déjà reçu une réponse |
| INVALID_ACCOUNT_STATE | 409 | Compte administrateur qui ne peut pas être suspendu |
| DRIVER_NOT_APPROVED | 403 | Candidature non approuvée |
| DRIVER_UNAVAILABLE | 409 | Livreur indisponible |
| BOOK_UNAVAILABLE | 409 | Livre déjà réservé, emprunté ou retiré du catalogue |
| INVALID_COVER | 400 | Photo absente, trop lourde, trop grande ou d'un format refusé |
| OWN_BOOK_BORROWING | 400 | Demande sur son propre livre |
| INVALID_BORROWING_STATE | 409 | Transition de prêt impossible |
| PRICE_BELOW_MINIMUM | 400 | Prix inférieur au minimum |
| DELIVERY_ALREADY_EXISTS | 409 | Mission incompatible déjà présente |
| DELIVERY_ALREADY_ASSIGNED | 409 | Mission déjà affectée |
| INVALID_DELIVERY_STATE | 409 | Transition de livraison impossible |
| INVALID_INCIDENT_STATE | 409 | Signalement déjà traité |
| INVALID_CODE | 400 | Code incorrect ou non valable pour cette opération |
| CODE_ALREADY_USED | 409 | Code déjà utilisé |
| CODE_ATTEMPTS_EXCEEDED | 429 | Tentatives épuisées |
| SERVICE_UNAVAILABLE | 503 | Service distant indisponible |

## 7. Parcours de recette API

1. Créer deux membres et un compte candidat livreur.
2. Approuver le livreur avec un compte ADMIN et le rendre disponible.
3. Publier un livre et déposer une demande d'emprunt.
4. Accepter et réserver le livre ; vérifier que deux acceptations concurrentes ne réussissent pas.
5. Configurer le prix minimum, refuser une proposition inférieure puis confirmer une proposition valide.
6. Affecter la mission, vérifier le refus d'une deuxième acceptation concurrente.
7. Vérifier les codes de collecte et de remise, déclencher le statut BORROWED.
8. Enregistrer le paiement simulé et vérifier l'absence de doublon.
9. Créer puis effectuer la mission RETURN, synchroniser la restitution et vérifier AVAILABLE.
10. Vérifier les autorisations des tiers, les annulations avant affectation et les échecs sans clôture fictive.

## 8. Points à valider

- Règles du mot de passe et du téléphone (section 2.2).

Les routes et DTO constituent le contrat commun de développement. Ils pourront être ajustés lors de l'implémentation, à condition de mettre à jour ce document et la documentation Swagger/OpenAPI.
