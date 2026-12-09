# Vendora Design System — Master

> Source of truth for mobile UI. Page rules in `design-system/vendora/pages/<page>.md` override this file.
> Persisted with ui-ux-pro-max, then edited to match `plans/phase-2.md`; restyled to teal in the v2 pass (`design/phase-2-v2.html`). Phase 3 additions: `design/phase-3-screens.html`.
> Code: `lib/core/theme/vendora_tokens.dart` (`context.tokens`), `app_theme.dart`.
> Direction: "soft modern" UI, rounder v2 shapes, coloured category tiles. Light and dark have equal weight. `vendora_tokens.dart` wins if this file disagrees.

## Colours (light / dark) — v2 teal (2026-12-05) + Phase 3 tokens

| Token | Light | Dark | Use |
|---|---|---|---|
| primary | `#0F766E` | `#2DD4BF` | CTA, links, focus |
| onPrimary | `#FFFFFF` | `#16181D` | text on primary |
| bg | `#F6F7F9` | `#16181D` | screen background |
| card | `#FFFFFF` | `#1F2229` | cards, inputs, bars |
| soft | `#E3F4F1` | `#0F2E2B` | chips, selected, image placeholder |
| softFg | `#115E59` | `#99F6E4` | text/icons on soft |
| fg | `#14161B` | `#F3F4F6` | primary text |
| muted | `#5D6270` | `#A3A8B4` | secondary text, empty stars |
| line | `#ECEEF2` | `#2E323B` | 1px borders, dividers |
| hot | `#C2410C` | `#FB923C` | cart badge, urgency |
| ok | `#15803D` | `#4ADE80` | success |
| error | `#DC2626` | `#F87171` | errors, destructive |
| rating | `#FBBF24` | `#FBBF24` | filled rating star (decorative; the number carries the value) |
| favorite | `#E11D48` | `#FB7185` | active favourite heart |

Category tiles (bg / fg), light then dark:

| # | Light | Dark |
|---|---|---|
| 1 | `#E0E7FF` / `#3730A3` | `#262B5C` / `#C7D2FE` |
| 2 | `#FFEDD5` / `#9A3412` | `#4A2410` / `#FED7AA` |
| 3 | `#DCFCE7` / `#166534` | `#123822` / `#BBF7D0` |
| 4 | `#FCE7F3` / `#9D174D` | `#4A1430` / `#FBCFE8` |
| 5 | `#E0F2FE` / `#075985` | `#0C3048` / `#BAE6FD` |
| 6 | `#FEF9C3` / `#854D0E` | `#3F3510` / `#FEF08A` |

Dark elevation steps (soft charcoal, subtle cool tint): bg `#16181D` < card / sheets / nav `#1F2229` < line `#2E323B`. Each step is lighter than the one below, so surfaces read as raised without pure-black harshness.

All text/background pairs are tested >= 4.5:1 in both modes (`test/core/theme/vendora_tokens_test.dart`).

## Typography (bundled in `assets/fonts/`, no runtime download)

- Headings / section titles: **Varela Round** (Regular).
- Body, prices, buttons, labels: **Nunito** (variable, 400/600/700/800).
- Scale (sp): 11 meta (store name, tile label, badge; never body) · 12 caption · 13 body-sm · 14 body / price · 16 section title · 18 product title · 20 page title · 22 price-large.

## Spacing, radius, elevation

- Spacing (4-pt): 4, 6, 8, 10, 12, 16, 20, 24, 32. Screen edge padding 16; grid gap 10.
- Radius (v2): card 22 · image inset 17 · gallery 30 · input 16 · sheet 24 · chip / qty / button / floating bar / pill / category tile = stadium (999).
- Elevation: cards = 1px `line` border, no shadow. Floating nav and buy bar = one soft shadow (`floatingShadow`).

## Component sizes (dp)

| Element | Size |
|---|---|
| Search bar | 40 high |
| Category tile | 48 square + 11sp label, horizontal scroll |
| Promo band | 88 high |
| Rail card | 112 x 112 image |
| Grid | 2 columns, square image |
| Cart thumbnail | 64 (row ~80) |
| Detail gallery | 300 |
| Floating nav / buy bar | 60 |
| Touch target | >= 48 (small icons get invisible padding) |

## Rules

- No inline `Color(...)`, `Colors.*`, `fontSize:` or `BorderRadius.circular(` in `lib/features`; use `context.tokens` / `Theme.of(context)`.
- Contrast >= 4.5:1 light and dark; targets >= 48dp; `tooltip`/`Semantics` on icon-only buttons.
- Skeletons instead of spinners for lists and images.
- Pressed feedback 80-150 ms, no layout shift; transitions 150-250 ms; respect reduced motion.
- No emoji icons. Respect safe areas (floating bars sit above the system nav).
- Prices through one `PriceText` widget (`intl` NumberFormat.currency, symbol `₺`).
- Bottom nav: 5 tabs (Explore, Cart, Favorites, Orders, Account) — Phase 3 user ruling.
- Ratings: `StarRating` (display: full/half/empty, or `.compact` = one star + number) and `StarRatingInput` (tap the n-th star → stars 1…n fill; each star >= 48dp).
- Favourite heart: top-left of every product card image, outline → filled `favorite` red on tap (optimistic); top-right on product detail (back button is top-left).
