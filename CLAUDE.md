# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

BookGo is a book-lending app for Morocco (a PFA, final-year student project): members lend physical books for free, and drivers deliver and return them for a fee proposed by the borrower.

**The repo contains specifications, the accounts, books, borrowings, driver application, delivery request and assignment, handover, payment, return, cancellation and problem report features (mobile and backend), and the web administration.** `mobile/` has login, registration and the profile (S01 to S03), the member and driver tab bars, the books (M01 to M04), the borrowings (M05, M06), the delivery request and its tracking (M07, M08), the driver application (M09), the driver's missions from the list to the payment (L01 to L04), the return (M06 to M08, L03), the cancellation of a delivery without driver (M08) and the problem report (M10, from M06, M08 and L03). In `backend/`, the config server, the discovery server and the gateway work, and the gateway and the three services check the JWT. `user-service` has registration, login, the profile, the first ADMIN, the driver applications (apply, decision of an ADMIN, availability), the admin lists, the suspension of an account and its internal endpoints. `book-service` has the `/books` routes, the covers, the `/borrowings` routes and their admin list. `delivery-service` has its three migrations, the price, the creation of a mission, the available missions, the acceptance, the codes, the transport steps, the payment, the failure, the cancellation, the incidents (create and list their own) and the sending of `pending_sync`; the admin lists of deliveries and incidents and the answer to an incident; it has no internal endpoint, because no service needs one. `admin/` is the React web administration: login for ADMIN only and the screens A01 to A05. `README.md` is empty. When you scaffold a component, replace the matching line under "Commands" with what actually works.

The docs are in French. User-facing text and API error `message` values are French; identifiers, enum values and JSON fields are English.

## Delivery plan

`docs/CHECKLIST.md` is the plan and the record of progress, in milestones (« jalons ») 0 to 10. For any implementation work:

1. Read it first. Work on the first unfinished milestone unless the user asks for something else.
2. For every Flutter task, invoke the `flutter-apply-architecture-best-practices` skill before writing code. For a screen without an approved mockup, use `bookgo-screens` first.
3. An item is done only when its tests pass **and**, for a screen, you have looked at pictures of the real Flutter rendering and they match the mockup. The full definitions are in the checklist.
4. Check the item (`[x]`) in the same change as the code. Check the milestone under « Avancement » only when all its items are checked.
5. If something could not be verified, leave it unchecked, write why next to it, and tell the user.

## Where to look

| Question | Source |
|---|---|
| What to build next, what is done | `docs/CHECKLIST.md` |
| Scope, what is excluded from the MVP | `docs/PRD.md` |
| Business rules, statuses, validation scenarios TEST-01 to TEST-12 | `docs/SFD.md` |
| Architecture, layers, folder structure, ports | `docs/TECHNICAL-SPEC.md` |
| Routes, DTOs, access rules, error codes, internal APIs | `docs/API-CONTRACTS.md` |
| Tables, constraints, indexes, migration file names | `docs/DATABASE.md` |
| Versions | `docs/TECH-STACK.md` |
| Screen IDs (S/M/L/A) and navigation | `docs/SCREEN-INVENTORY.md` |
| How to design each screen, status labels, contrast rules | `docs/DESIGN.md` |
| Screen mockups (made with the `bookgo-screens` skill) | `docs/design/screens/` |
| Design tokens (light mode only) | `docs/design/bookgo-tokens.json` |

`API-CONTRACTS.md` and `DATABASE.md` are more detailed than `TECHNICAL-SPEC.md` on endpoints and schema. If an implementation changes a route or DTO, update `API-CONTRACTS.md` and the OpenAPI docs with it.

Both end with a "Points à valider" section: what it lists is not decided. Decided: an initial minimum price of 10.00 MAD, and six-digit codes with five attempts.

## Commands

These commands work today:

- Backend service (Maven Wrapper, from the service's directory). The build refuses any Java other than 21; on macOS run `export JAVA_HOME=$(/usr/libexec/java_home -v 21)` first: `./mvnw spring-boot:run`, `./mvnw verify`; single test: `./mvnw test -Dtest=ClassName#methodName`
- Mobile, from `mobile/`: `flutter run` (in a browser: `flutter run -d chrome --web-port 5050`, the only web address the gateway allows by default), `flutter analyze`, `flutter test`; single test: `flutter test path/to/file_test.dart --plain-name "test name"`. After a wanted visual change, redraw the pictures of the real screens with `flutter test --update-goldens test/ui/goldens`, then look at them (they run on macOS only). The API defaults to port 8080 on the host machine; for a physical device add `--dart-define=API_BASE_URL=http://<computer-ip>:8080/api/v1` to `flutter run`
- Full backend stack, from the repo root: copy `.env.example` to `.env` and fill it in, then `docker compose up --build`. All services share `backend/Dockerfile`, which skips the tests because they need Docker. Stop the same services in the IDE first, since they use the same ports
- Backend from an IDE: `docker compose up -d postgres`, then start config-server, discovery-server and the services you need. The gateway and the business services need `JWT_SECRET`; a business service also needs its own `<NAME>_DB_USER` and `<NAME>_DB_PASSWORD`, `INTERNAL_API_USER` and `INTERNAL_API_PASSWORD`, and `delivery-service` also needs `CODES_ENCRYPTION_KEY`. Use the values of `.env`
- The service tests start a real PostgreSQL with Testcontainers, so Docker must be running

- Admin web app, from `admin/` (Node 24: `nvm use 24` first; the backend must run): `npm install`, `npm run dev` (http://localhost:5173, `/api` goes to the gateway on 8080 through the Vite proxy), `npm test`, `npm run typecheck`, `npm run build`; single test: `npx vitest run src/pages/UsersPage.test.tsx -t "test name"`. After adding an icon, run `python3 admin/scripts/subset-icons.py` from the repo root

## Architecture

Flutter (members and drivers) and React (admins) call only the API Gateway, at `/api/v1`. The gateway routes to three Spring Boot services through Eureka. Public routes are declared one by one in `backend/config-repo/api-gateway.yml`, so `/internal/**` endpoints are never reachable through it. Never use `**` in a route: `/api/v1/books/../../internal/...` would match it. The gateway tests read `docs/API-CONTRACTS.md` and fail if a public route is missing. Services receive the full path, with `/api/v1`.

| Component | Port | Database | Source of truth for |
|---|---|---|---|
| config-server | 8888 | none | configuration of the other services, read from `backend/config-repo/` |
| discovery-server | 8761 | none | service registry |
| api-gateway | 8080 | none | JWT check, CORS, routing |
| user-service | 8081 | `users_db` | accounts, roles, driver applications and availability; issues JWTs (valid for 3 hours, no refresh) |
| book-service | 8082 | `books_db` | books, borrowings, cover images (Docker volume) |
| delivery-service | 8083 | `deliveries_db` | missions, codes, pricing, simulated payments, incidents |

Configuration is centralized. Each service's own `application.yml` holds only its name and the config server address; everything else goes in `backend/config-repo/` (`application.yml` for shared settings, `<service>.yml` for each service). Never write a secret there: use `${VARIABLE}` references filled from the environment. Startup order is config-server, discovery-server, then the rest. Tests must run without a config server: each service has a `src/test/resources/application.yml` that replaces the main one and imports the real `config-repo` files.

One PostgreSQL container hosts the three databases, each with its own restricted user. References between services are plain UUIDs with no foreign key, validated by calling the owning service.

Tokens are signed with HS256 and the shared `JWT_SECRET`; the claims are `sub` (the user id) and `roles`. The gateway refuses a missing or invalid token before routing, so even an unknown path answers 401 without one. Suspension is not in the token: an operation that must refuse a suspended account reads its state. `/internal/**` accepts only the HTTP Basic service credentials (`INTERNAL_API_*`), through a separate filter chain; `delivery-service` denies it entirely until its first internal endpoint. Security errors go through `SecurityErrorHandler` to `GlobalExceptionHandler`.

Business services are layered: `controller` → `service` interface (`IBookService`) → `service/impl` (`BookServiceImpl`) → `repository`, with DTOs and mappers at the boundary. Flyway owns the schema; Hibernate only validates it. Flutter is layered MVVM: `lib/data/{models,repositories,services}`, `lib/domain/{models,use_cases}` (use cases optional) and `lib/ui/{core,features/<feature>/{view_models,views}}`, with Riverpod, dio and go_router. It follows `.agents/skills/flutter-apply-architecture-best-practices/SKILL.md`, except that ViewModels are Riverpod `Notifier`/`AsyncNotifier` classes, not `ChangeNotifier`, and providers do the dependency injection.

In Flutter, `SessionRepository` is the only source of the login state: the router redirects when it changes, and `AuthInterceptor` ends the session when the server answers 401. A form extends `FormViewModel` and uses `FormPage`, `AppTextField` and `PrimaryButton` from `lib/ui/core/`. Tests start the app with `pumpApp` and the fakes of `test/support/`; `golden` of the same folder draws a screen in its three formats.

A screen that shows books listens to `bookChangesProvider`, which changes after each successful publication, edit or withdrawal, and when a borrowing changes the status of its book. A screen that shows borrowings also listens to `borrowingChangesProvider`; a refusal that means « the screen is out of date » (`BOOK_UNAVAILABLE`, `INVALID_BORROWING_STATE`, `NOT_FOUND`) changes both. A list loaded page by page extends `PagedListViewModel` and uses `PagedListPage` from `lib/ui/core/lists/`; `reloadsOnReturn` loads it again when the user comes back to its tab; `reloadingOnReturn` does the same for another ViewModel (M06). An action that changes what the screen behind shows uses `thenReload` of `FormViewModel`, so that its button stays disabled until the new status is there. Covers need the token, so `BookCover` loads them through dio, never with `Image.network`. `Session.userId` and `Session.roles` come from the token and only decide what a screen shows; the server checks the rights.

`DeliveryRepository` announces `deliveryChangesProvider`, and `borrowingChangesProvider` after any attempt to organize a delivery, because it can exist without its answer. M07 keeps one `Idempotency-Key` for all its tries, and takes `Borrowing.outboundDeliveryId` when an earlier request was cut; M08 then shows « Livraison à confirmer ». `MissionDetailView` shows L02 for a summary and L03 (`MissionProgress`) for a `Delivery`, also from L04. The steps of L03 extend `_MissionStepViewModel`: when a refusal says that the step is already done, it loads the mission again and shows the new step, because the previous answer was probably lost. A refused mission is hidden only in the memory of the application, until it restarts or the session changes. `GET /deliveries/{id}` gives a `Mission`: a `Delivery` for a participant or the assigned driver, a `MissionSummary` for the others. Amounts are `Money`, in centimes, never `double`. M07 serves both ways: its providers take a `DeliveryRequestKey` (borrowing and `DeliveryType`), and `Borrowing.deliveryIdOf(type)` gives the reserved id to reuse. M10 opens at `AppRoutes.report(page)`, under M06, M08 or L03; its screen listens to `incidentChangesProvider`.

The member space and the driver space are two `StatefulShellRoute`s, with the same `ProfileView`. Every driver page is under `/driver/`, which the router opens only when the token has `DRIVER`: after an approval the user logs in again (`AccountRepository.reconnect` keeps the email).

The admin (`admin/`) is Vite, TypeScript, React Router and SWR, with no component library. Each SWR key is the API path with its query (`keys` in `src/api/admin.ts`), and an action reloads the lists of its resource with `useReload`, never with SWR's global `mutate`, so the tests' own cache is reached too. Filters and the page live in the address (`useListParams`). The session (token, 3 hours) is in `sessionStorage`; a 401 ends it. The login refuses an account without `ADMIN` and keeps no token. The Vite proxy removes the `Origin` header, so the gateway's CORS list does not change. `app.css` takes every color from `tokens.css`, a copy of the mockup kit's, and `design.test.ts` fails if they differ. Tests start the whole app with `renderApp` and a fake gateway (`fakeApi`) from `src/test/support.tsx`.

In `book-service`, `UserClient` reads the account in User Service before any change of a book, and `books.owner_name` is a copy refreshed at each publish or edit. `CoverStorageImpl` redraws every photo, which removes its hidden data (GPS): never store the received file.

In `delivery-service`, the `Idempotency-Key` is the id of the mission. `DeliveryServiceImpl` calls the other services first, then opens a short transaction (`TransactionOperations`). `ISyncService.record` writes the event inside that transaction, and `sendNow` sends it after; `FAILED` in `pending_sync` means that Book Service refused it for good. A participant cannot accept their own mission, because they could read a code. `TransportServiceImpl` has the steps after the acceptance: each one locks the mission (`findForUpdate`), and the refusal of a wrong code is thrown only after the transaction, so that the attempt is kept. A code blocked after five attempts stays blocked; the driver declares a failure. A summary shows only a city that `CityFinder` knows, never a part of the address. Only the payer (the borrower) cancels, and only while `PENDING`; cancel and accept lock the same row, so one of them wins. `IncidentServiceImpl` checks the reporter against its own `deliveries` table, without calling Book Service, and gives back an identical open report instead of a duplicate.

On a return, the borrower gives the cash to the driver at the pickup; the server steps do not change, only the texts of M07, M08 and L03.

Kafka, Redis, Kubernetes, Elasticsearch, CQRS, event sourcing and distributed transactions are explicitly excluded. Do not add technology without a justification.

### The cross-service delivery flow

This is the hardest part of the system and is spread across four docs.

1. The owner accepts a borrowing. Book Service locks the book and updates book and borrowing in one transaction. A partial unique index on `book_id` (ACCEPTED, BORROWED, RETURNING) guarantees a single active borrowing.
2. The borrower creates a mission with an `Idempotency-Key`. Delivery Service first reserves the mission UUID with Book Service (`reserve-delivery`), then creates the mission under that same UUID.
3. A driver accepts through a conditional `PENDING → ASSIGNED` update, so only one concurrent acceptance succeeds. Two codes (pickup and delivery) are then generated and stored encrypted.
4. The driver enters the codes shown by the sender and the recipient: `ASSIGNED → PICKED_UP → IN_TRANSIT → DELIVERED`. Recording the simulated payment moves the mission to `COMPLETED`.
5. Changes that Book Service must know about are written to `pending_sync` in the same local transaction as the change itself, then sent to `/internal/borrowings/{id}/sync`. A scheduled task retries them. Handlers must be idempotent; permanent business conflicts are reported, not retried.

| Sync event | Effect in Book Service |
|---|---|
| `DELIVERY_CREATED` for a RETURN | borrowing `RETURNING`, book stays `BORROWED` |
| `OUTBOUND_RECEIVED` | borrowing and book `BORROWED` |
| `RETURN_RECEIVED` | borrowing `COMPLETED`, book `AVAILABLE` |
| `DELIVERY_CANCELLED` | releases the reservation or the return link |

### Rules that are easy to get wrong

- The borrowing status follows the verified handover, not the payment. A borrowing can be `BORROWED` while its mission is still `DELIVERED` and unpaid.
- `deliveries.driver_id` references `drivers.id`, not `users.id`. Resolve it from the authenticated user through the `by-user` eligibility endpoint.
- Derive actors, payer and payment amount on the server; never accept them from the client. The borrower always pays, for both outbound and return.
- The minimum and proposed prices are frozen in the mission at confirmation. Later admin changes do not affect it, and drivers cannot change the price.
- A driver refusing a mission changes nothing: it stays available to the others.
- A `FAILED` mission is not replaced automatically, and the book stays unavailable. Only `CANCELLED` missions are excluded from the unique `(borrowing_id, type)` index.
- Drivers never see the expected code, admins never receive codes, and codes are never logged. Before assignment, drivers get only `DeliverySummaryDto`, without precise addresses.
- Approving a driver adds `DRIVER` and keeps `MEMBER`. Public registration always creates `MEMBER`.
- Money is `BigDecimal` / `NUMERIC(10,2)` and travels in JSON as a string (`"15.00"`).

## Versions

Let the Spring Boot and Spring Cloud BOMs manage the versions they cover; do not override them individually. Use explicit Docker image tags, never `latest`, and commit lockfiles (`pubspec.lock`, `package-lock.json`).

## Design

Penpot work follows `AGENTS.md`. Use the semantic tokens in `docs/design/bookgo-tokens.json` rather than raw values. `taste/bookgo/` holds a vendored design-canvas runtime (`canvas.js`, `annotate.js`) that should not be edited; its content belongs in an `index.html` that does not exist yet.
