---
name: bookgo-screens
description: Design BookGo mobile screens as local HTML mockups, render them to PNG, check them against docs/DESIGN.md, and hand them to Flutter. Use this whenever the user wants to design, draw, mock up, preview, restyle or compare a BookGo screen, mentions a screen ID (S01-S03, M01-M10, L01-L04), asks "what will it look like", or asks to build a Flutter screen that has no mockup yet. Free and offline; replaces Sleek. Not for the React admin screens (A01-A05) or Penpot work.
---

# Designing BookGo screens

A mockup costs minutes and a Flutter screen costs much more, so settle the look here first. Each screen is one HTML file showing all its states side by side, built from a kit that already carries the project's tokens, font, icons and components.

```
docs/design/screens/
├── _kit/               # bookgo.css (components), tokens.css and icons.css (generated)
├── M01-accueil.html    # one file per screen: the reference example
└── M01-accueil/        # its pictures, one per state
```

## 1. Read what the screen must do

- `docs/DESIGN.md`: the screen's entry in section 8, plus sections 2, 6 and 7 (colors, components, French status labels).
- `docs/SFD.md`: the business rules behind it.
- `docs/API-CONTRACTS.md`: the DTOs it uses. Draw only fields the API returns: a mockup showing a driver's name that no endpoint provides becomes a problem later. If the screen needs a missing field, leave it out and tell the user.
- `_kit/bookgo.css` for the available classes, and `M01-accueil.html` for how they fit together.

## 2. Design the screen

Before writing HTML, answer: what does the person come here to do, and what must they see first? Give that the most space. The rest should be quieter or absent.

Keep in mind:

- One yellow button at most, named after its action ("Envoyer la demande"). Browsing screens may have none.
- Book covers bring the color. The interface stays white and pale gray, with no gradient, decorative illustration or shadow.
- Separate things with space and text hierarchy before adding a card. A screen made only of identical cards has no hierarchy.
- Realistic content: French text, Moroccan names and cities, one long title, one Arabic title (`dir="rtl" lang="ar"`), one missing cover. They expose layout problems that short sample text hides.
- Use a non-breaking space before `?`, `!`, `:` and inside prices (`15,00&nbsp;MAD`).

## 3. Write the file

Save `docs/design/screens/<ID>-<nom>.html`, linking `_kit/bookgo.css`, with one block per state:

```html
<section class="screen" data-state="normal">
  <div class="statusbar"></div>
  <main class="content">…</main>
  <div class="bottom"><button class="btn btn-primary">Envoyer la demande</button></div>
</section>
```

Draw `normal`, then the states that apply: `chargement`, `vide`, `erreur`, `envoi`. When content depends on role or status (M06, M08, L03), add one state for each version, such as `proprietaire-en-attente`. `data-state` becomes the file name, so use lowercase and hyphens.

Tab screens end with `.tabs`; the others start with `.appbar` and a back button. Icons are Flutter's own: class `i-home_rounded` is `Icons.home_rounded`.

Need a component the kit lacks? Add it to `bookgo.css` using the token variables, so other screens can reuse it. Keep one-off `style` attributes for sizes.

## 4. Render, check, look

From the repo root:

```bash
R=.claude/skills/bookgo-screens/scripts/render.mjs
node $R docs/design/screens/M01-accueil.html              # pictures at 360 px + checks
node $R docs/design/screens/M01-accueil.html --width 412 --check
node $R docs/design/screens/M01-accueil.html --text 2     # system text at 200 %
```

The script reports extra yellow buttons, weak contrast, small text or touch areas, overflow and untranslated statuses. Fix each `FIX` line.

Then open the pictures with Read, including the 200 % one. The checks cannot judge hierarchy, balance, awkward line breaks or overlapping blocks, and these are what the user notices first. Fix, render again, and stop when nothing bothers you.

## 5. Show the user

Link the PNGs, and the HTML file to see all states at once in a browser. Say in a line or two what you chose to emphasize and which data is missing from the API. Ask for approval before writing Flutter code, because changes are cheap only until then.

For "show me options", put each direction in its own file (`M02-detail-a.html`, `M02-detail-b.html`). Make them differ in layout or emphasis, not just in small details, and recommend one.

## 6. Hand off to Flutter

Once approved, follow the `flutter-apply-architecture-best-practices` skill, with Riverpod as `CLAUDE.md` specifies. The mockup maps directly:

| Mockup | Flutter |
|---|---|
| Token variables (`--spacing-inset`) | `AppSpacing.inset`, `AppColors`, `AppRadius` in `lib/ui/core/theme/app_tokens.dart` |
| Kit component (`.status`, `.cover`) | A shared widget in `lib/ui/core/`, written once |
| `data-state` blocks | The states exposed by the ViewModel |
| `i-<name>` | `Icons.<name>` |
| `.bottom`, `.tabs` | `Scaffold.bottomNavigationBar`, pinned while content scrolls |

HTML is the picture, not the source: build with Flutter widgets rather than copying the CSS structure. Tab labels cap text growth at 110 % (`MediaQuery.withClampedTextScaling`); everything else follows the system setting.

## Changing the design system

After editing `docs/design/bookgo-tokens.json`, run `python3 .claude/skills/bookgo-screens/scripts/build_tokens.py`, then render the existing screens again. Update `docs/DESIGN.md` and `app_tokens.dart` in the same change.
