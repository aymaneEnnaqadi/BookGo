# BookGo — Stack technique et versions

**Version du document :** 1.0  
**Date de référence :** 16 décembre 2026  
**Statut :** Versions de référence proposées, à valider lors de l'initialisation.

## 1. Backend

| Technologie | Version de référence | Utilisation |
|---|---|---|
| Java (JDK) | 21 LTS | Langage backend |
| Spring Boot | 4.1.3 | Microservices |
| Spring Cloud | 2025.1.4 | BOM des composants distribués |
| Spring Cloud Netflix Eureka | 5.0.3 | Service Discovery |
| Spring Cloud Config Server | Géré par le BOM Spring Cloud | Configuration centralisée |
| Spring Cloud Gateway | 5.0.4 | Routage des API |
| Spring Cloud LoadBalancer | Géré par le BOM Spring Cloud | Équilibrage des requêtes |
| Maven | 3.10.3 | Build et gestion des dépendances |
| Springdoc OpenAPI | 3.2.1 | Documentation des API |

Spring Boot 4.1.x est compatible avec la famille Spring Cloud 2025.1.x. La résolution effective des dépendances des versions proposées doit être vérifiée avec Maven lors de l'initialisation.

Les versions de Spring Security, Spring Data JPA, Hibernate, Flyway, du pilote PostgreSQL, JUnit et Mockito sont gérées par le BOM Spring Boot. Les versions des composants Spring Cloud sont gérées par le BOM Spring Cloud ; ne pas les redéfinir individuellement.

## 2. Application mobile

| Technologie | Version de référence | Utilisation |
|---|---|---|
| Flutter | 3.47.7 Stable | Application Android / iOS |
| Dart | 3.13.5 (fourni avec Flutter) | Langage |
| flutter_riverpod | 3.5.0 | Gestion des états |
| dio | 5.11.1 | Client HTTP |
| go_router | 18.2.1 | Navigation |
| flutter_secure_storage | 11.2.0 | Stockage sécurisé des jetons |
| image_picker | 1.2.4 | Photo de couverture : appareil photo ou galerie |
| uuid | 4.7.0 | Identifiant d'une demande de livraison, renvoyé si la réponse est perdue |

Les versions des packages Flutter doivent être compatibles avec le SDK retenu et verrouillées dans pubspec.lock.

## 3. Administration web

| Technologie | Version de référence | Utilisation |
|---|---|---|
| React et React DOM | 19.3.1 | Interface web |
| React Router | 8.5.5 | Navigation entre les écrans A01 à A05 et la connexion |
| SWR | 2.5.1 | Lecture des listes, avec cache et rechargement après une action |
| TypeScript | 7.1.2 | Typage, vérifié par `npm run typecheck` |
| Vite | 8.4.4 | Serveur de développement, proxy vers la Gateway, build |
| Vitest | 5.1.2 | Tests |
| Testing Library (React 16.3.3, user-event 14.6.15, jest-dom 8.0.0) et jsdom 31.3.0 | — | Tests des écrans, sans navigateur |
| Node.js | 24 LTS (24.24.0, installé avec nvm) | Environnement de développement |
| npm | 11.21.3 | Gestion des dépendances |

L'administration n'a pas d'autre dépendance : pas de bibliothèque de composants ni de CSS. Les styles reprennent les tokens du design (`docs/design/screens/_kit/tokens.css`, copié et vérifié par un test). La police d'icônes est réduite aux icônes utilisées par `admin/scripts/subset-icons.py` (fontTools).

Les dépendances JavaScript sont verrouillées dans package-lock.json.

## 4. Infrastructure et base de données

| Technologie | Version de référence | Utilisation |
|---|---|---|
| PostgreSQL | 18.7 | Trois bases indépendantes |
| Eclipse Temurin (image Docker) | 21.0.13.1_2, Alpine 3.24 | Construction et exécution des services |
| Docker Engine | 23.0.5 minimum | Conteneurisation |
| Docker Compose | 2.17.3 minimum | Orchestration locale |

Ces versions de Docker sont celles du poste de développement. Les images de conteneurs doivent utiliser des tags explicites et non latest.

## 5. Règles de versionnement

- Utiliser uniquement des versions stables et maintenues.
- Fixer les versions exactes lors de l'initialisation et conserver les fichiers de verrouillage dans Git.
- Utiliser le Maven Wrapper, les BOM Spring et les mêmes versions Java sur les microservices.
- Ne pas forcer les versions des dépendances déjà gérées par un BOM.
- Tester le démarrage des services et la résolution des dépendances avant de valider la stack.
- Documenter toute mise à jour de version affectant la compatibilité.

## 6. Références

- Spring Cloud et compatibilité Spring Boot : https://spring.io/projects/spring-cloud/
- Spring Boot 4.1.3 : https://spring.io/blog/2026/11/20/spring-boot-4-1-3-available-now/
- Spring Cloud 2025.1.4 : https://spring.io/blog/2026/10/23/spring-cloud-2025-1-4-has-been-released/
- Springdoc : https://springdoc.org/index.html
- Flutter : https://docs.flutter.dev/install/archive
- Historique Flutter et Dart : https://flutterreleases.com/links
- React : https://react.dev/versions
- Node.js : https://nodejs.org/en/about/previous-releases
- PostgreSQL : https://www.postgresql.org/support/versioning/
- Maven : https://maven.apache.org/download.cgi
- Docker : https://docs.docker.com/desktop/release-notes/
