# BookGo — Spécifications Techniques

**Version :** 1.3  
**Projet :** Projet de fin d'année (PFA)  
**Références :** PRD v1.2, SFD v1.0, SCREEN-INVENTORY v1.0

## 1. Stack technique

| Composant | Technologie |
|---|---|
| Application mobile | Flutter / Dart |
| Administration web | React |
| Backend | Java 21 / Spring Boot |
| Architecture globale | Microservices |
| Architecture applicative | Layered Architecture |
| Microservices Framework | Spring Cloud |
| Service Discovery | Netflix Eureka |
| Configuration centralisée | Spring Cloud Config Server |
| API Gateway | Spring Cloud Gateway |
| Load Balancing | Spring Cloud LoadBalancer |
| Base de données | PostgreSQL |
| ORM | Spring Data JPA / Hibernate |
| Accès aux données | JDBC |
| Migration de données | Flyway |
| Authentification | Spring Security / JWT |
| Communication | REST / JSON |
| Gestion des dépendances Java | Maven |
| Documentation API | Swagger / OpenAPI |
| Tests backend | JUnit / Mockito |
| Conteneurisation | Docker / Docker Compose |
| Versionnement | Git |

Les versions exactes et maintenues de Spring Boot et Spring Cloud seront sélectionnées selon leur compatibilité lors de l'initialisation du projet.

Les dépendances Spring Cloud sont gérées avec le BOM officiel.

## 2. Architecture globale

BookGo repose sur une architecture microservices composée de trois services métier et de trois services d'infrastructure.

### 2.1 Discovery Server

**Nom :** discovery-server  
**Technologie :** Netflix Eureka

Responsabilités :

- Enregistrement des microservices.
- Découverte dynamique des instances disponibles.
- Gestion du registre des services.

### 2.2 API Gateway

**Nom :** api-gateway  
**Technologie :** Spring Cloud Gateway

Responsabilités :

- Point d'entrée des applications clientes.
- Routage des requêtes vers les microservices.
- Vérification des jetons JWT.
- Configuration CORS.
- Découverte des services via Eureka.

Les routes publiques sont définies explicitement afin de ne pas exposer les endpoints internes.

### 2.3 User Service

**Nom :** user-service  
**Base de données :** users_db

Responsabilités :

- Inscription et authentification.
- Génération des jetons JWT.
- Gestion des utilisateurs.
- Gestion des profils et des rôles.
- Gestion des candidatures des livreurs.
- Approbation des livreurs.
- Gestion de leur disponibilité.

### 2.4 Book Service

**Nom :** book-service  
**Base de données :** books_db

Responsabilités :

- Publication et gestion des livres.
- Catalogue et recherche.
- Gestion des demandes d'emprunt.
- Réservation des livres.
- Gestion de la disponibilité des livres.
- Cycle de vie des emprunts.
- Gestion des images de couverture.

### 2.5 Delivery Service

**Nom :** delivery-service  
**Base de données :** deliveries_db

Responsabilités :

- Création des missions de livraison aller et retour.
- Configuration du prix minimum.
- Gestion des prix proposés par les emprunteurs.
- Affectation des livreurs.
- Vérification des collectes et des remises.
- Suivi des livraisons.
- Paiements simulés.
- Gestion des signalements liés aux emprunts et livraisons.

### 2.6 Config Server

**Nom :** config-server  
**Technologie :** Spring Cloud Config Server

Responsabilités :

- Centralisation de la configuration des autres services.
- Lecture des fichiers du dossier backend/config-repo/ (profil native).
- Distribution à chaque service de la configuration commune et de sa configuration propre.

Les règles de configuration sont décrites dans la section 15.

## 3. Architecture interne des microservices

Chaque microservice métier utilise une architecture en couches (Layered Architecture).

### 3.1 Couche présentation — Controller

- Utilisation de @RestController.
- Exposition des endpoints REST.
- Réception des requêtes HTTP.
- Validation des données reçues.
- Appel des interfaces des services métier.
- Retour des réponses HTTP sous forme de DTO.

### 3.2 Couche métier — Service

- Définition des interfaces métier.
- Implémentation des interfaces avec @Service.
- Exécution des règles métier.
- Contrôle des autorisations.
- Gestion des transactions avec @Transactional.
- Appel des repositories.

Exemple :

- IBookService.java
- BookServiceImpl.java

### 3.3 Couche modèle — Entity

- Représentation des entités persistantes.
- Utilisation de @Entity.
- Définition des attributs et des relations.
- Mapping objet-relationnel avec JPA.

### 3.4 Couche accès aux données — Repository / DAO

- Utilisation de Spring Data JPA.
- Interfaces héritant de JpaRepository.
- Opérations CRUD.
- Exécution des requêtes vers PostgreSQL.
- Utilisation de Hibernate et JDBC.

### 3.5 DTO et Mapper

Les DTO permettent de séparer les entités persistantes des données échangées par les API.

Les mappers assurent la conversion entre les entités et les DTO.

Les informations sensibles ne doivent pas être exposées dans les réponses API.

## 4. Design patterns et principes

| Pattern / principe | Utilisation |
|---|---|
| Layered Architecture | Séparation des couches applicatives. |
| Repository / DAO Pattern | Abstraction de l'accès aux données. |
| DTO Pattern | Transfert des données entre composants. |
| Dependency Injection | Injection des dépendances par constructeur. |
| API Gateway Pattern | Centralisation des accès aux microservices. |
| Service Registry Pattern | Enregistrement des services via Eureka. |
| Service Discovery Pattern | Découverte dynamique des services. |
| Externalized Configuration Pattern | Configuration centralisée dans Config Server. |
| Database per Service | Isolation des données des microservices. |
| SOLID | Maintenabilité et séparation des responsabilités. |
| DRY | Réduction de la duplication du code. |
| KISS | Simplicité de l'implémentation. |

Les technologies et architectures suivantes sont exclues du MVP :

- Kafka.
- Kubernetes.
- Redis.
- Elasticsearch.
- CQRS.
- Event Sourcing.
- Transactions distribuées.

## 5. Structure interne des microservices

Chaque microservice métier respecte la structure suivante :

- src/main/java/com/bookgo/
  - controller/
  - service/
    - interfaces des services
    - impl/
  - entity/
  - repository/
  - dto/
  - mapper/
  - config/
  - security/
  - exception/
  - client/

### Exemple : Book Service

- controller/BookController.java
- service/IBookService.java
- service/impl/BookServiceImpl.java
- entity/Book.java
- repository/BookRepository.java
- dto/BookDTO.java
- mapper/BookMapper.java

Le fichier src/main/resources/application.yml contient uniquement le nom du service et l'adresse du Config Server. Le reste de la configuration est placé dans backend/config-repo/.

Les migrations Flyway sont placées dans src/main/resources/db/migration.

Les tests sont placés dans src/test/java.

## 6. Architecture Flutter

L'application mobile utilise une architecture en couches (UI, Domain, Data) avec le pattern MVVM. L'interface est regroupée par fonctionnalité ; les couches Data et Domain sont regroupées par type.

### 6.1 Structure

- lib/
  - data/
    - models/ : modèles de l'API (DTO)
    - repositories/
    - services/ : client HTTP, stockage sécurisé
  - domain/
    - models/ : modèles métier immuables
    - use_cases/ : optionnel
  - ui/
    - core/ : thème, composants partagés
    - features/
      - auth/
      - books/
      - borrowings/
      - deliveries/
      - driver/
      - profile/
  - main.dart

Chaque dossier de ui/features/ contient view_models/ et views/.

### 6.2 Responsabilités des couches

- View : affichage et logique propre à l'interface uniquement.
- ViewModel : état immuable de l'écran et actions de l'utilisateur, implémenté avec un Notifier ou AsyncNotifier Riverpod.
- Use case : uniquement pour une logique complexe ou partagée entre plusieurs ViewModels.
- Repository : source unique des données côté mobile ; transforme les modèles de l'API en modèles métier.
- Service : classe sans état qui encapsule les appels HTTP ou le stockage local.

Les dépendances suivent le sens View → ViewModel → (Use case) → Repository → Service. Elles sont injectées par les providers Riverpod. Une View n'appelle jamais directement un Repository ou un Service.

### 6.3 Librairies

| Librairie | Utilisation |
|---|---|
| flutter_riverpod | Gestion des états (ViewModels) et injection des dépendances |
| dio | Requêtes HTTP |
| go_router | Navigation |
| flutter_secure_storage | Stockage sécurisé des jetons |

L'application Flutter communique uniquement avec les API publiques exposées par l'API Gateway.

## 7. Architecture administration web

L'interface d'administration est développée avec React.

### Structure

- src/
  - components/
  - pages/
  - features/
    - auth/
    - users/
    - drivers/
    - supervision/
    - pricing/
    - incidents/
  - services/
  - routes/

### Responsabilités

- Authentification de l'administrateur.
- Gestion des utilisateurs.
- Validation des livreurs.
- Supervision des emprunts et des livraisons.
- Configuration du prix minimum.
- Traitement des signalements.

L'application communique avec le backend via l'API Gateway.

## 8. Architecture des données

Un conteneur PostgreSQL héberge trois bases de données indépendantes.

### 8.1 users_db

| Table | Description |
|---|---|
| users | Comptes et profils |
| user_roles | Rôles associés aux utilisateurs |
| drivers | Candidatures, validation et disponibilité |

### 8.2 books_db

| Table | Description |
|---|---|
| books | Livres, propriétaires et disponibilité |
| borrowings | Demandes d'emprunt et cycle de vie des emprunts |

### 8.3 deliveries_db

| Table | Description |
|---|---|
| deliveries | Missions, participants, adresses, prix et statuts |
| verification_codes | Codes de collecte et de remise |
| payments | Paiements simulés |
| pricing_config | Configuration du prix minimum |
| incidents | Signalements |
| pending_sync | Opérations de synchronisation en attente |

### 8.4 Règles de modélisation

- Chaque microservice possède exclusivement ses données.
- Chaque microservice utilise des identifiants de connexion limités à sa base.
- Aucun microservice ne peut accéder directement à la base d'un autre service.
- Les identifiants des entités utilisent UUID.
- Les relations internes utilisent des clés étrangères.
- Les références entre microservices utilisent des UUID sans clés étrangères interbases.
- Les montants utilisent BigDecimal en Java et NUMERIC dans PostgreSQL.
- Les dates de création et de modification sont enregistrées.
- Flyway assure le versionnement des schémas.
- Les contraintes d'unicité et les transactions protègent les opérations concurrentes.

L'API Gateway, le Discovery Server et le Config Server ne nécessitent pas de base de données métier.

Les attributs détaillés, cardinalités et contraintes seront précisés dans les modèles ERD avant l'implémentation.

## 9. Stockage des images

Les images de couverture des livres sont stockées dans un volume Docker persistant géré par Book Service.

La base PostgreSQL conserve uniquement la référence de l'image.

Le système vérifie le format et la taille des fichiers avant leur stockage.

Les noms de fichiers sont générés par le serveur.

Aucune solution cloud de stockage externe n'est nécessaire pour le MVP.

## 10. Communication entre microservices

Les microservices communiquent de manière synchrone via REST.

### 10.1 Service Discovery

- Les microservices et l'API Gateway s'enregistrent auprès d'Eureka.
- L'API Gateway utilise les noms des services pour router les requêtes.
- Les appels internes utilisent Eureka et Spring Cloud LoadBalancer.
- Les endpoints internes ne sont pas exposés aux applications clientes.

### 10.2 Exemple : acceptation d'une mission

1. Le livreur envoie une demande d'acceptation.
2. Delivery Service vérifie son approbation et sa disponibilité auprès de User Service.
3. Delivery Service vérifie que la mission est disponible.
4. L'affectation est enregistrée dans une transaction locale.
5. Une seule acceptation concurrente peut réussir.

### 10.3 Exemple : livraison d'un emprunt

1. Delivery Service vérifie le code de réception.
2. La réception du livre est enregistrée.
3. Une opération de synchronisation est enregistrée avec la réception.
4. Delivery Service informe Book Service.
5. Book Service met à jour le statut de l'emprunt.
6. L'opération de synchronisation est marquée comme traitée après confirmation.

### 10.4 Cohérence des données

Book Service constitue la source de vérité pour les livres et les emprunts.

Delivery Service constitue la source de vérité pour les missions, les vérifications et les paiements simulés.

En cas d'échec de communication, les opérations de synchronisation restent en attente. Une tâche planifiée permet de réessayer les opérations échouées.

Les opérations répétées doivent être idempotentes et ne pas créer de doublons.

Les transactions Spring concernent uniquement les opérations locales du microservice.

## 11. API REST

Les routes publiques sont préfixées par /api/v1.

### 11.1 User Service

| Méthode | Endpoint | Fonction |
|---|---|---|
| POST | /auth/register | Inscription |
| POST | /auth/login | Connexion |
| GET | /users/me | Consultation du profil |
| PUT | /users/me | Modification du profil |
| POST | /drivers/apply | Candidature livreur |
| GET | /drivers/me | Statut du livreur |
| PATCH | /drivers/availability | Disponibilité |
| GET | /admin/users | Liste des utilisateurs |
| PATCH | /admin/users/{id}/status | Gestion d'un compte |
| GET | /admin/drivers | Liste des candidatures |
| PATCH | /admin/drivers/{id}/status | Approbation ou refus |

### 11.2 Book Service

| Méthode | Endpoint | Fonction |
|---|---|---|
| GET | /books | Catalogue et recherche |
| GET | /books/{id} | Détail du livre |
| POST | /books | Publication |
| PUT | /books/{id} | Modification |
| DELETE | /books/{id} | Retrait du catalogue |
| PUT | /books/{id}/cover | Ajout ou modification de la couverture |
| GET | /books/{id}/cover | Consultation de la couverture |
| POST | /borrowings | Demande d'emprunt |
| GET | /borrowings | Liste des emprunts autorisés |
| GET | /borrowings/{id} | Détail d'un emprunt |
| PATCH | /borrowings/{id}/accept | Acceptation |
| PATCH | /borrowings/{id}/reject | Refus |
| PATCH | /borrowings/{id}/cancel | Annulation |
| GET | /admin/borrowings | Supervision des emprunts |

### 11.3 Delivery Service

| Méthode | Endpoint | Fonction |
|---|---|---|
| POST | /deliveries | Création d'une mission aller ou retour |
| GET | /deliveries | Liste des missions autorisées |
| GET | /deliveries/available | Missions disponibles |
| GET | /deliveries/{id} | Détail d'une mission |
| PATCH | /deliveries/{id}/accept | Acceptation |
| POST | /deliveries/{id}/refuse | Refus |
| GET | /deliveries/{id}/code | Consultation du code autorisé |
| POST | /deliveries/{id}/verify-pickup | Vérification de la collecte |
| PATCH | /deliveries/{id}/start | Départ du transport |
| POST | /deliveries/{id}/verify-delivery | Vérification de la remise |
| POST | /deliveries/{id}/payment | Paiement simulé |
| PATCH | /deliveries/{id}/cancel | Annulation |
| POST | /deliveries/{id}/failure | Enregistrement d'un échec |
| GET | /pricing | Consultation du prix minimum |
| PUT | /admin/pricing | Configuration du prix minimum |
| POST | /incidents | Création d'un signalement |
| GET | /admin/incidents | Consultation des signalements |
| PATCH | /admin/incidents/{id}/resolve | Traitement |
| GET | /admin/deliveries | Supervision des livraisons |

La création d'une mission nécessite un emprunt valide et l'absence d'une autre mission incompatible.

Swagger / OpenAPI documente les endpoints, les paramètres, les données reçues et les réponses.

Les contrats détaillés des API seront précisés avant leur implémentation.

## 12. Sécurité

### 12.1 Authentification

- Utilisation de Spring Security.
- Génération des jetons JWT signés par User Service.
- Hachage des mots de passe avec BCrypt.
- Vérification de la signature et de l'expiration des jetons.
- Stockage sécurisé des jetons dans Flutter.

### 12.2 Autorisation

Le système utilise Role-Based Access Control (RBAC).

| Rôle | Autorisations |
|---|---|
| MEMBER | Gestion des livres personnels, emprunts et livraisons associées. |
| DRIVER | Consultation et réalisation des missions autorisées. |
| ADMIN | Gestion et supervision de la plateforme. |

Un membre peut obtenir le rôle DRIVER après approbation de sa candidature, sans perdre son rôle MEMBER.

Les autorisations sont contrôlées au niveau de l'API Gateway et des microservices.

Chaque service vérifie également les droits d'accès à la ressource demandée.

### 12.3 Protection des communications et des données

- Authentification dédiée pour les endpoints internes.
- Accès limité aux adresses et aux coordonnées des participants.
- Accès aux codes réservé aux membres concernés.
- Codes de vérification protégés et à usage unique.
- Limitation des tentatives de vérification.
- Configuration CORS restrictive.
- Utilisation de HTTPS lors d'un déploiement accessible publiquement.
- Aucun mot de passe ou secret publié dans Git.

## 13. Validation et gestion des erreurs

Les données reçues sont validées avec Jakarta Bean Validation.

La gestion globale des exceptions utilise @RestControllerAdvice.

### Codes HTTP

| Code | Description |
|---|---|
| 200 | Opération réussie |
| 201 | Ressource créée |
| 400 | Données invalides |
| 401 | Authentification requise |
| 403 | Accès interdit |
| 404 | Ressource introuvable |
| 409 | Conflit métier |
| 500 | Erreur interne |
| 503 | Service temporairement indisponible |

### Cas particuliers

- Livre indisponible.
- Réservation concurrente d'un livre.
- Mission déjà affectée.
- Livreur non approuvé ou indisponible.
- Prix inférieur au minimum autorisé.
- Code de vérification incorrect.
- Transition de statut non autorisée.
- Microservice temporairement indisponible.

### Prévention des doublons et incohérences

- Un livre ne peut avoir qu'un seul emprunt accepté ou actif.
- Une mission ne peut avoir qu'un seul livreur affecté.
- Un emprunt ne peut avoir qu'une seule mission aller active et une seule mission retour active.
- Une remise vérifiée ne peut pas être enregistrée plusieurs fois.
- Un paiement simulé ne peut pas être enregistré plusieurs fois.
- Un livre collecté reste indisponible tant que sa situation physique n'est pas régularisée.
- L'annulation d'un emprunt libère sa réservation uniquement lorsque la mission associée est également annulée et qu'aucune collecte n'a été effectuée.

Les opérations concurrentes sont protégées par des transactions, des contraintes d'unicité et des verrous lorsque nécessaire.

## 14. Stratégie de tests

### 14.1 Tests backend

- Tests unitaires avec JUnit et Mockito.
- Tests de la logique métier.
- Tests d'intégration des repositories et des API.
- Tests des autorisations.
- Tests de concurrence.
- Tests de communication entre microservices.
- Tests de reprise après échec de synchronisation.

### 14.2 Tests frontend

- Tests des modèles, repositories et ViewModels Flutter.
- Tests des formulaires et composants.
- Tests de navigation.
- Tests des principaux parcours.
- Tests de gestion des erreurs.

### 14.3 Tests fonctionnels

- Inscription et authentification.
- Publication et recherche d'un livre.
- Demande et acceptation d'un emprunt.
- Configuration du prix minimum.
- Proposition d'un prix de livraison.
- Approbation d'un livreur.
- Affectation exclusive d'une mission.
- Vérification de la collecte et de la remise.
- Enregistrement du paiement simulé.
- Retour du livre.
- Remise en disponibilité du livre.
- Gestion des signalements.

## 15. Déploiement

Docker Compose permet d'exécuter les composants backend :

- Config Server.
- Discovery Server.
- API Gateway.
- User Service.
- Book Service.
- Delivery Service.
- PostgreSQL.

### Ports proposés pour le développement

| Service | Port interne |
|---|---:|
| Config Server | 8888 |
| Discovery Server | 8761 |
| API Gateway | 8080 |
| User Service | 8081 |
| Book Service | 8082 |
| Delivery Service | 8083 |
| PostgreSQL | 5432 |

### Configuration

Les microservices communiquent via un réseau Docker interne.

Seuls les ports nécessaires au développement sont exposés à la machine hôte.

L'API Gateway constitue le point d'accès au backend.

Les bases PostgreSQL, Eureka et le Config Server ne sont pas exposés publiquement.

### Configuration centralisée

| Fichier de backend/config-repo/ | Contenu |
|---|---|
| application.yml | Configuration commune : Eureka, journaux, Actuator |
| discovery-server.yml | Configuration du registre |
| api-gateway.yml | Routes publiques et CORS |
| user-service.yml | Port, base users_db, durée du jeton |
| book-service.yml | Port, base books_db, limites des couvertures |
| delivery-service.yml | Port, base deliveries_db, règles des codes, reprise des synchronisations |

- Le Config Server démarre en premier, puis le Discovery Server, puis les autres services. Docker Compose respecte cet ordre avec des healthchecks.
- Chaque service contacte le Config Server à une adresse fixe, sans passer par Eureka. Il réessaie si le serveur n'est pas prêt et s'arrête avec une erreur claire s'il reste injoignable.
- backend/config-repo/ est un dossier du monorepo, versionné avec le code et monté en lecture seule dans le conteneur.
- Aucun secret n'est écrit dans backend/config-repo/. Les fichiers utilisent des références comme ${USERS_DB_PASSWORD}, dont la valeur est fournie à chaque service par les variables d'environnement.
- Après une modification, les services concernés sont redémarrés. Le rechargement à chaud n'est pas prévu dans le MVP.
- Le prix minimum reste une donnée métier dans deliveries_db ; il n'est pas placé dans le Config Server.
- Les tests automatisés s'exécutent sans Config Server démarré.

### Persistance

Les données PostgreSQL et les images des livres sont conservées dans des volumes Docker persistants.

### Variables d'environnement

Les variables d'environnement permettent de configurer :

- Identifiants des bases de données.
- Secrets et clés JWT.
- Identifiants des communications internes.
- Adresse du Config Server.
- Adresses des services.
- Profils Spring.

Un fichier .env.example documente les variables nécessaires.

Le fichier .env contenant les valeurs sensibles est exclu de Git.

### Applications clientes

Flutter s'exécute sur un émulateur, un simulateur ou un appareil physique.

L'administration React s'exécute indépendamment du backend pendant le développement.

## 16. Structure globale du projet

- BookGo/
  - docs/
    - PRD.md
    - SFD.md
    - SCREEN-INVENTORY.md
    - TECHNICAL-SPEC.md
  - mobile/
  - admin/
  - backend/
    - config-server/
    - config-repo/
    - discovery-server/
    - api-gateway/
    - user-service/
    - book-service/
    - delivery-service/
  - docker-compose.yml
  - .env.example
  - .gitignore
  - README.md

Le projet utilise un monorepo Git regroupant les applications, les microservices et la documentation.

## 17. Principes de développement

- Développement progressif par fonctionnalité.
- Respect des exigences du PRD et du SFD.
- Respect de l'architecture définie dans ce document.
- Utilisation des composants et services réutilisables.
- Validation des fonctionnalités avant de passer aux suivantes.
- Mise à jour de la documentation en cas de modification technique.
- Aucune introduction de technologie supplémentaire sans justification.