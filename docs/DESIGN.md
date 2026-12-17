# BookGo — Guide de design des écrans

**Version :** 1.0  
**Références :** PRD v1.2, SFD v1.0, SCREEN-INVENTORY v1.0, API-CONTRACTS v1.0  
**Périmètre :** application mobile Flutter (écrans S, M et L), en mode clair uniquement. L'administration web (écrans A) suit les mêmes règles, avec la mise en page de la section 12.

Ce guide explique comment dessiner chaque écran. Les valeurs exactes viennent de `design/bookgo-tokens.json` : en cas d'écart, ce fichier fait foi.

## 1. Direction visuelle

BookGo doit paraître **chaleureux, simple et fiable**. Trois idées guident tous les écrans :

1. **La couverture du livre est l'image principale.** L'interface reste blanche et calme ; ce sont les couvertures qui apportent la couleur, comme les pochettes dans une application de musique.
2. **Le jaune signale l'action à faire.** Un écran contient un seul bouton jaune. Si tout est jaune, plus rien ne ressort.
3. **L'utilisateur sait toujours où en est son livre.** Le statut et la prochaine étape apparaissent avant les détails.

### Texte à fournir à un outil de design

À coller avec la palette (section 2) et la description de l'écran (section 8) :

> Application mobile de prêt de livres entre particuliers au Maroc, interface en français, mode clair. Ambiance chaleureuse, simple et fiable. Fond blanc, blocs gris très clair sans bordure ni ombre. Un jaune pastel est réservé au bouton principal et un jaune plus pâle à l'élément sélectionné ; les textes et les icônes sont bleu nuit, jamais jaunes. Police Figtree, titres semi-gras alignés à gauche, textes courts. Les couvertures de livres, au format 2:3 avec des coins à peine arrondis, sont les seules images. Boutons en forme de pilule, cartes aux coins arrondis de 12 px, barre de navigation basse avec icônes et libellés. Chaque statut est affiché par une pastille de couleur suivie d'un texte. Pas de dégradé, pas d'illustration décorative, pas de carte géographique.

### Logo

Le logo est un livre ouvert traversé par une route. Les sources sont dans `design/logo/`.

| Version | Fichier | Utilisation |
|---|---|---|
| Logo complet (symbole et nom) | `bookgo-logo.svg` | Connexion (S01), sur fond blanc |
| Symbole seul | `bookgo-symbole.svg` | Icône de l'application et écran de démarrage, sur fond `#FFE58F` |

Le logo est toujours en `#252A34`, jamais en jaune. Avec les couvertures, c'est la seule image de l'application. L'icône et l'écran de démarrage sont les seuls fonds jaunes qui ne signalent pas une action.

## 2. Couleurs

| Rôle | Valeur | Token | Utilisation |
|---|---|---|---|
| Primary | `#FFE58F` | `color.action.primary.bg` | Fond du bouton principal |
| On primary | `#252A34` | `color.action.primary.fg` | Texte et icône sur le jaune |
| Primary container | `#FFF4CC` | `color.bg.selected` | Onglet, filtre ou choix sélectionné ; couverture manquante |
| Background | `#FFFFFF` | `color.bg.app` | Fond des écrans |
| Surface | `#F7F8FA` | `color.bg.surface` | Cartes et blocs |
| Primary text | `#252A34` | `color.text.primary` | Titres, textes, icônes |
| Secondary text | `#626671` | `color.text.secondary` | Informations secondaires, bordure des champs |
| Pending | `#B45309` | `color.status.pending` | En attente d'une décision ou d'une personne |
| In progress | `#2563EB` | `color.status.progress` | En cours |
| Success | `#16A34A` | `color.status.success` | Disponible, terminé |
| Error | `#DC2626` | `color.status.error` | Refus, échec, erreur de saisie |

### Règles de contraste

Le contraste minimal visé est de 4,5:1 pour un texte et de 3:1 pour une icône ou une pastille.

| Combinaison | Contraste | Règle |
|---|---:|---|
| Texte principal sur jaune `#FFE58F` | 11,6:1 | Autorisé |
| Texte secondaire sur blanc | 5,7:1 | Autorisé |
| Rouge sur blanc | 4,8:1 | Autorisé pour les messages d'erreur |
| Vert sur blanc | 3,3:1 | Pastille ou icône seulement, **jamais un texte** |
| Jaune sur blanc | 1,25:1 | **Jamais** pour un texte, une icône ou une bordure |
| Blanc sur jaune | 1,25:1 | **Interdit** |

- Les couleurs de statut se posent sur blanc ou sur `Surface`, pas sur les fonds jaunes.
- Une couleur ne porte jamais l'information seule : elle accompagne toujours un texte.

## 3. Typographie

La police est **Figtree**. Spotify utilise sa propre police, Spotify Mix, qui n'est pas libre de droits. Figtree a le même caractère géométrique, rond et lisible, et sa licence (SIL Open Font License) permet de l'intégrer à l'application.

| Style | Taille / interligne | Graisse | Utilisation |
|---|---|---|---|
| `headline` | 28 / 36 | 600 | Titre d'un écran principal, code de vérification, prix total |
| `title` | 20 / 28 | 600 | Titre d'un livre en détail, titre de section |
| `body` | 16 / 24 | 400 | Texte courant, saisie, titre dans une liste |
| `supporting` | 14 / 20 | 400 | Auteur, date, aide, message d'erreur |
| `label` | 14 / 20 | 500 | Boutons, filtres, navigation, statuts |

- Utiliser uniquement ces cinq styles. Aucun texte ne descend sous 14 px.
- Aligner les textes à gauche, avec une majuscule au premier mot seulement : « Mes emprunts », pas « Mes Emprunts » ni « MES EMPRUNTS ».
- Dans une liste, limiter un titre de livre à deux lignes et un auteur à une ligne, puis couper avec « … ». Le détail affiche le titre complet.
- Figtree ne contient pas l'alphabet arabe. Un titre en arabe s'affiche avec la police du système, de droite à gauche ; prévoir cet exemple dans les maquettes.

## 4. Mise en page

Dessiner d'abord pour une largeur de **360 px**, puis vérifier à 412 px.

| Espace | Valeur | Token |
|---|---:|---|
| Entre un titre et son sous-titre | 4 | `spacing.tight` |
| Entre une icône et son texte | 8 | `spacing.icon` |
| Entre deux éléments d'une liste | 12 | `spacing.list` |
| Marges de l'écran et intérieur des cartes | 16 | `spacing.inset` |
| Entre deux sections | 24 | `spacing.section` |
| Entre deux grands groupes | 32 | `spacing.group` |

| Élément | Arrondi |
|---|---:|
| Couverture de livre | 4 |
| Champ de saisie | 8 |
| Carte | 12 |
| Fenêtre de confirmation | 16 |
| Panneau bas (coins supérieurs) | 24 |

- Une zone tactile mesure au moins 48 × 48 px.
- Les cartes n'ont ni ombre ni bordure : le fond `Surface` suffit. Seuls les menus et les fenêtres ont une élévation.
- Sur un écran de détail ou un formulaire, le bouton principal reste fixé en bas, au-dessus de la zone système.
- Séparer les éléments par l'espace plutôt que par des lignes.

## 5. Navigation

| Espace | Onglets |
|---|---|
| Membre | Accueil (M01), Bibliothèque (M03), Activité (M05), Profil (S03) |
| Livreur | Missions (L01), Historique (L04), Profil (S03) |

- Chaque onglet a une icône et un libellé. L'onglet actif a une icône pleine sur un fond `Primary container`.
- Les autres écrans s'ouvrent par-dessus, avec une flèche de retour et sans barre d'onglets.
- Un livreur approuvé reste membre. Le profil propose la ligne « Passer à l'espace livreur » ou « Passer à l'espace membre ».

## 6. Composants

| Composant | Description |
|---|---|
| Bouton principal | Pilule jaune, texte bleu nuit, hauteur 48. Un seul par écran. Le libellé nomme l'action : « Envoyer la demande », pas « OK ». |
| Bouton secondaire | Même forme, fond blanc, bordure `Secondary text` de 1 px. |
| Action destructive | Texte rouge sans fond, suivi d'une fenêtre de confirmation. |
| Champ de saisie | Libellé visible au-dessus, bordure `Secondary text` de 1 px, bleu nuit de 2 px quand il est actif. L'erreur s'affiche sous le champ, en rouge avec une icône. |
| Filtre de catégorie | Pilule `Surface` ; sélectionnée, elle passe en `Primary container` avec une coche. |
| Carte de livre | Couverture 2:3, titre, auteur, statut. Pas de bouton : toute la carte est cliquable. |
| Couverture manquante | Rectangle 2:3 en `Primary container` avec le titre du livre. Ne pas utiliser d'image générique. |
| Carte de mission | Prix à gauche en `title`, type (« Livraison » ou « Retour »), zones si elles sont connues. |
| Badge de statut | Pastille de 8 px dans la couleur du statut, puis texte bleu nuit en `label`. |
| Progression de livraison | Liste verticale d'étapes : faite (coche et heure), actuelle (pastille bleue, texte semi-gras), à venir (texte secondaire). |
| Saisie de code | Un seul champ numérique large, en `headline`, qui accepte le collage. |
| Sélecteur de prix | Boutons − et + autour du supplément ; le total se met à jour juste en dessous. |

Utiliser les icônes Material arrondies fournies avec Flutter. Une icône sans libellé visible possède une description pour les lecteurs d'écran.

## 7. Statuts et textes

L'interface n'affiche jamais la valeur technique d'un statut.

| Objet | Valeur | Texte affiché | Couleur |
|---|---|---|---|
| Livre | AVAILABLE | Disponible | Success |
| | RESERVED | Réservé | Pending |
| | BORROWED | Emprunté | In progress |
| | UNAVAILABLE | Retiré du catalogue | Secondary text |
| Emprunt | PENDING | En attente de réponse | Pending |
| | ACCEPTED | Demande acceptée | In progress |
| | REJECTED | Demande refusée | Error |
| | BORROWED | Livre emprunté | In progress |
| | RETURNING | Retour en cours | In progress |
| | COMPLETED | Livre restitué | Success |
| | CANCELLED | Emprunt annulé | Secondary text |
| Livraison | PENDING | En attente d'un livreur | Pending |
| | ASSIGNED | Livreur affecté | In progress |
| | PICKED_UP | Livre collecté | In progress |
| | IN_TRANSIT | Transport en cours | In progress |
| | DELIVERED | Livre livré | In progress |
| | COMPLETED | Mission terminée | Success |
| | CANCELLED | Mission annulée | Secondary text |
| | FAILED | Échec de livraison | Error |
| Candidature | PENDING | En attente de validation | Pending |
| | APPROVED | Livreur approuvé | Success |
| | REJECTED | Candidature refusée | Error |
| Signalement | OPEN | Signalement ouvert | Pending |
| | RESOLVED | Signalement traité | Success |

Les catégories et les états d'un livre ont aussi leurs textes :

| Catégorie | Texte affiché |
|---|---|
| NOVEL | Roman |
| POETRY_THEATRE | Poésie et théâtre |
| YOUTH | Jeunesse |
| COMICS | Bande dessinée |
| HISTORY | Histoire |
| RELIGION | Religion et spiritualité |
| SELF_HELP | Développement personnel |
| SCIENCE | Sciences et techniques |
| EDUCATION | Scolaire et universitaire |
| OTHER | Autre |

| État du livre | Texte affiché |
|---|---|
| NEW | Neuf |
| GOOD | Bon état |
| USED | Usagé |
| WORN | Abîmé |

- **Ton :** vouvoiement, phrases courtes, verbes d'action.
- **Prix :** « 15,00 MAD ». Préciser « Emprunt gratuit » près de la demande d'emprunt, car seul le transport est payant.
- **Erreurs :** dire ce qui s'est passé, puis quoi faire. Exemple : « Cette mission est déjà attribuée. Choisissez-en une autre. »

### États à dessiner pour chaque écran

| État | Présentation |
|---|---|
| Chargement | Blocs gris `Surface` à la place du contenu, dans la même disposition |
| Vide | Une phrase et une action. Exemple : « Vous n'avez pas encore ajouté de livre. » avec « Ajouter un livre » |
| Erreur ou hors connexion | Message et bouton « Réessayer », en gardant les données déjà saisies |
| Envoi en cours | Bouton désactivé avec un indicateur, pour éviter un double envoi |

## 8. Écrans

Pour chaque écran, « action » désigne l'unique bouton jaune.

### 8.1 Écrans communs

**S01 — Connexion.** Logo BookGo (40 px de haut, il suit la taille du texte), une phrase de présentation, email, mot de passe avec option d'affichage.
- Action : « Se connecter ». Lien secondaire : « Créer un compte ».
- Identifiants incorrects : un seul message au-dessus du bouton, sans préciser quel champ est faux. Compte suspendu : message distinct.

**S02 — Inscription.** Nom complet, email, téléphone, mot de passe, sur une seule page.
- Action : « Créer mon compte ».
- Email déjà utilisé : erreur sous le champ email, avec un lien vers la connexion.

**S03 — Profil.** Nom, email et téléphone, puis une liste : modifier le profil, devenir livreur (M09) ou changer d'espace, se déconnecter.
- Pas de bouton jaune en consultation. En modification : « Enregistrer ».

### 8.2 Espace membre

**M01 — Accueil.** Recherche par titre ou auteur en haut, filtres de catégorie sur une ligne défilante, puis grille de couvertures sur deux colonnes.
- Pas de bouton jaune : la couverture est l'action.
- Aucun résultat : rappeler la recherche et proposer « Effacer les filtres ».

**M02 — Détail du livre.** Grande couverture, titre, auteur, statut, puis propriétaire, état du livre, catégorie et description.
- Action : « Demander l'emprunt », avec la mention « Emprunt gratuit, transport payant ».
- Livre non disponible : remplacer le bouton par une phrase qui explique pourquoi. Son propre livre : « Modifier » à la place.
- Livre déjà demandé : dire où en est la demande et proposer « Voir ma demande » en secondaire.

**M03 — Ma bibliothèque.** Liste des livres du membre avec leur statut.
- Action : « Ajouter un livre ».
- Un livre réservé ou emprunté ne propose pas le retrait.

**M04 — Ajouter ou modifier un livre.** Couverture en premier, puis titre, auteur, catégorie, état et description.
- Action : « Publier le livre » ou « Enregistrer ».
- Le livre est créé avant l'envoi de la photo. Si la photo échoue, dire que le livre est publié et proposer de renvoyer seulement la photo.

**M05 — Mes emprunts.** Trois vues : « Envoyées », « Reçues », « Historique ». Chaque ligne montre la couverture, le titre et le statut.
- Placer en tête les éléments qui attendent une décision du membre.

**M06 — Détail de l'emprunt.** Livre, statut, puis une phrase sur la prochaine étape. Le contenu dépend du rôle et du statut :

| Statut | Propriétaire | Emprunteur |
|---|---|---|
| PENDING | Action « Accepter », puis saisie de l'adresse de collecte dans un panneau ; « Refuser » en secondaire | Attente ; « Annuler la demande » |
| ACCEPTED | Attente de la livraison ; « Annuler l'emprunt » tant qu'elle n'existe pas, puis « Suivre la livraison » pour lire le code de collecte | Action « Organiser la livraison », ou « Suivre la livraison » si elle existe ; « Annuler l'emprunt » tant qu'elle n'existe pas |
| BORROWED | Livre chez l'emprunteur | Action « Organiser le retour » ; « Voir la livraison » en secondaire |
| RETURNING | Action « Suivre le retour » | Action « Suivre le retour » |
| COMPLETED | Dates de l'emprunt ; « Voir le retour » en secondaire | Dates de l'emprunt ; « Voir le retour » en secondaire |

- De BORROWED à COMPLETED, une ligne « Signaler un problème » (icône drapeau) ouvre M10 pour l'emprunt.

- PENDING alors que le livre est réservé ou emprunté : le propriétaire ne peut pas accepter. Expliquer pourquoi et garder « Refuser ».
- Dans le panneau d'acceptation, dire qui verra l'adresse : le livreur affecté et l'emprunteur, une fois la livraison organisée.

**M07 — Demande de livraison.** Un seul écran pour l'aller et le retour. Trajet, adresse de l'emprunteur à saisir, puis prix : minimum, supplément, total en `headline`.
- Action : « Confirmer pour 15,00 MAD », avec le montant réel dans le bouton.
- L'adresse du propriétaire n'est pas modifiable : elle a été confirmée à l'acceptation. L'API ne la donne qu'après la confirmation : le dire à sa place.
- Prix minimum relevé entre-temps : garder le total s'il suffit encore, sinon le remplacer par le nouveau minimum, et demander une nouvelle confirmation.
- Les boutons − et + changent le supplément de 1 MAD. Il ne descend pas sous zéro. Rappeler que le prix ne changera plus après confirmation et que le paiement se fait en espèces au livreur (simulé).
- Réponse perdue : « Réessayer » renvoie la même demande et ne crée pas de seconde mission.
- Retour (« Organiser le retour ») : l'adresse saisie est celle de la collecte, en premier sur le trajet, et le texte dit que l'emprunteur paie le livreur quand il prend le livre.

**M08 — Suivi de livraison.** Statut, code si disponible, progression avec les heures, adresses et prix.
- Le code est l'élément le plus visible : `headline`, chiffres groupés par trois, bloc `Surface`. La personne qui remet le livre voit le code de collecte ; celle qui le reçoit voit le code de livraison. Aucune ne voit l'autre code.
- Sous le code : « Donnez ce code au livreur uniquement au moment de la remise du livre. »
- Échec : afficher le motif du livreur à la place du code. Code bloqué après cinq essais : l'expliquer à la place du code.
- Demande coupée avant la création de la mission : « Livraison à confirmer », avec « Organiser la livraison » pour l'emprunteur.
- Avant l'affectation : pas de code ; l'emprunteur peut annuler la mission avec « Annuler la livraison » ou « Annuler le retour » (bouton texte rouge), après confirmation. Un livreur qui a accepté entre-temps est affiché avec le refus du serveur.
- Dès l'affectation, et jusqu'à la fin ou l'échec : « Signaler un problème » en bouton secondaire, qui ouvre M10 pour la mission.
- Retour : l'emprunteur voit son code de collecte et une carte « Préparez 15,00 MAD », car il paie à la collecte. Le propriétaire lit à la fin « Votre livre est de retour ».

**M09 — Candidature livreur.** Type de véhicule et rappel des informations du profil.
- Action : « Envoyer ma candidature ».
- Ensuite, l'écran montre le statut. En cas de refus, afficher le motif. Après approbation, demander de se reconnecter pour activer l'espace livreur.

**M10 — Signalement.** Emprunt ou mission déjà renseigné sous le titre, motif choisi dans un panneau (livre abîmé, livre perdu, personne absente, retard, problème de paiement, autre), description de 1 000 caractères au plus.
- Action : « Envoyer le signalement ». Ensuite, la carte « Signalement envoyé » et un formulaire vide.
- Dire que seule l'équipe BookGo lit le message.
- En dessous, « Vos signalements pour cet emprunt » : statut, motif, date, description et réponse de BookGo, du plus récent au plus ancien.

### 8.3 Espace livreur

Ces écrans sont utilisés debout, parfois en plein soleil et d'une seule main. Une étape à la fois, peu de texte, action en bas.

**L01 — Accueil livreur.** Interrupteur « Disponible » en haut, mission en cours s'il y en a une, puis missions proposées.
- Indisponible : remplacer la liste par « Passez disponible pour voir les missions ».

**L02 — Détail de la mission.** Prix en `headline`, type de trajet et zones si elles sont connues. Les adresses précises apparaissent seulement après l'acceptation : le dire clairement.
- Action : « Accepter la mission ». Secondaire : « Refuser ». Aucun champ de prix.
- Mission déjà prise : message, puis retour à la liste actualisée.
- « Refuser » masque la mission pour ce livreur jusqu'au prochain démarrage de l'application. Les autres livreurs la voient toujours.

**L03 — Mission en cours.** L'écran montre seulement l'étape actuelle et l'adresse utile :

| Statut | Contenu | Action |
|---|---|---|
| ASSIGNED | Adresse de collecte, saisie du code de collecte ; pour un retour, rappel de prendre aussi le prix en espèces | « Valider la collecte » |
| PICKED_UP | Adresse de destination | « Démarrer le transport » |
| IN_TRANSIT | Adresse de destination, saisie du code de livraison | « Valider la remise » |
| DELIVERED | Montant à encaisser, non modifiable ; pour un retour, montant déjà reçu à la collecte | « Enregistrer le paiement » |
| COMPLETED, FAILED | Récapitulatif, avec le motif après un échec | « Voir les missions » |

- Code incorrect : garder la saisie, afficher l'erreur sous le champ et ne pas changer d'étape. L'API donne le nombre d'essais restants dans son message. Tentatives épuisées : remplacer la saisie par l'explication et proposer « Déclarer un échec », car un code bloqué le reste.
- Ne jamais afficher le code attendu au livreur.
- Une ligne « Signaler un problème » (drapeau) ouvre M10 pour la mission, à chaque étape et dans le récapitulatif. « Déclarer un échec » demande un motif et une confirmation, de ASSIGNED à IN_TRANSIT. Dire que les deux membres liront ce motif.

**L04 — Historique.** Missions terminées ou échouées : villes si elles sont connues, type, prix, statut. Toucher une mission ouvre son récapitulatif (L03). Pas de total des gains.

## 9. À ne pas dessiner

Ces éléments sont hors du MVP : carte ou GPS, messagerie, notes et avis, notifications push, favoris et recommandations, paiement par carte, contre-offre du livreur, date limite de retour, mode sombre.

## 10. Méthode de travail

1. Lire la fiche de l'écran dans la section 8 et ses règles dans `SFD.md`.
2. Vérifier les champs disponibles dans `API-CONTRACTS.md`. Ne pas dessiner une donnée que l'API ne fournit pas.
3. Dessiner l'état normal à 360 px avec des données réalistes : titre long, titre en arabe, couverture manquante.
4. Dessiner les états de chargement, vide et erreur.
5. Contrôler l'écran avec la liste ci-dessous.

Ordre conseillé, qui suit le parcours principal : S01, M01, M02, M05, M06, M07, M08, puis L01, L02, L03, et enfin les autres écrans.

### Contrôle avant validation

- [ ] Un seul bouton jaune au maximum, avec un libellé précis.
- [ ] Aucun texte ni icône jaune, aucun texte vert.
- [ ] Chaque statut a une pastille et un texte français.
- [ ] Uniquement les cinq styles de texte et les espacements des tokens.
- [ ] Zones tactiles d'au moins 48 px.
- [ ] L'écran reste lisible avec un texte système agrandi à 200 %.
- [ ] Les états de chargement, vide et erreur existent.
- [ ] Aucun code ni adresse n'est visible par la mauvaise personne.

## 11. Points à valider

Le nom du livreur (M08) et le titre du livre (L03) sont dans DeliveryDto depuis le jalon 6.

Le pas du supplément est de 1 MAD (M07). Il ne reste rien à décider.

## 12. Administration web

L'administration est une application React utilisée sur un ordinateur, à partir de 1 280 px de large. Elle reprend les couleurs, les tokens, la police Figtree et les textes de statut de ce guide. Maquettes : `design/admin/A01-A05.html` et ses images dans `design/admin/A01-A05/`.

### Mise en page

- Menu à gauche, 248 px, fond `Surface` : logo, les cinq écrans avec icône et libellé, puis le compte et « Se déconnecter » en bas. L'écran actif a un fond `Primary container`. « Signalements » affiche le nombre de signalements ouverts.
- Page à droite : titre en `headline`, une phrase en `supporting` (nombre d'éléments ou rôle de l'écran), puis les filtres en pilules, comme sur mobile.
- Les listes sont des tableaux : en-tête sur fond `Surface` aux coins arrondis, lignes séparées par un filet bleu nuit à 8 % d'opacité, pagination en bas à droite (« 1–20 sur 57 »).
- Un écran de liste n'a pas de bouton jaune. Les actions d'une ligne sont des boutons secondaires (« Approuver », « Réactiver ») ou des textes rouges (« Suspendre », « Refuser ») de même largeur, alignés à droite, suivis d'une fenêtre de confirmation centrée de 480 px.
- Connexion : le formulaire seul, centré sur fond `Surface`.

### Écrans

**A01 — Utilisateurs.** Nom et email, téléphone, rôles (« Membre, livreur »), statut, action. Filtres Tous, Actifs, Suspendus. Le compte administrateur affiche « Non modifiable ». La fenêtre de suspension dit ce que le compte ne pourra plus faire, et qu'il peut terminer une mission en cours.

**A02 — Livreurs.** Candidat, téléphone, véhicule, statut ; les candidatures en attente d'abord. « Refuser » ouvre une fenêtre avec un motif facultatif, que le candidat lit dans M09.

**A03 — Supervision.** Deux vues, « Emprunts » et « Livraisons », en lecture seule, avec un filtre de statut ; les livraisons ont aussi un filtre de type. Une livraison montre le livre, le type (« Livraison » ou « Retour »), le trajet, le livreur, le prix et le paiement (« Payé » ou « À payer »). Aucun code n'est jamais affiché.

**A04 — Tarification.** Le prix actuel en `headline` et sa date, le champ du nouveau prix avec « MAD », le rappel que les missions confirmées gardent leur prix, puis « Enregistrer le prix ».

**A05 — Signalements.** Liste à gauche (ouverts d'abord), détail du signalement choisi à droite : motif en titre, statut, auteur et son rôle, livre, mission ou emprunt concerné, description. Un signalement ouvert a le champ « Réponse à l'auteur » et le bouton « Marquer comme traité » ; un signalement traité montre la réponse et sa date.

| Valeur | Texte affiché | Couleur |
|---|---|---|
| Compte ACTIVE | Actif | Success |
| Compte SUSPENDED | Suspendu | Error |
| Rôle MEMBER, DRIVER, ADMIN | Membre, livreur, administrateur | — |
| Véhicule MOTORCYCLE, CAR | Moto, voiture | — |
| Livraison OUTBOUND, RETURN | Livraison, retour | — |
| Paiement PENDING, PAID | À payer, payé | — |
| Auteur OWNER, BORROWER, DRIVER | Propriétaire, emprunteur, livreur | — |

Les états de chargement, vide et erreur sont ceux de la section 7, dans le tableau : lignes grises pendant le chargement, une phrase quand la liste est vide, un message rouge et « Réessayer » en cas d'erreur.

