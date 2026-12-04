# Vendora Design System — Master

> Source of truth for mobile UI. Page rules in `design-system/vendora/pages/<page>.md` override this file.
> Persisted with ui-ux-pro-max, then edited to match `plans/phase-2.md` (the generator's green/orange palette is NOT used; indigo brand stays).
> Code: `lib/core/theme/vendora_tokens.dart` (`context.tokens`), `app_theme.dart`.
> Direction: "soft modern" UI + coloured category tiles. Reference: `design/phase-2-final.html`. Light and dark have equal weight.

## Colours (light / dark)

| Token | Light | Dark | Use |
|---|---|---|---|
| primary | `#4F46E5` | `#8C87FF` | CTA, links, focus |
| onPrimary | `#FFFFFF` | `#111024` | text on primary |
| bg | `#F7F7FC` | `#111024` | screen background |
| card | `#FFFFFF` | `#1B1A33` | cards, inputs, bars |
| soft | `#EEF0FF` | `#26244A` | chips, selected, image placeholder |
| softFg | `#3730A3` | `#C7C4FF` | text/icons on soft |
| fg | `#1E1B3A` | `#F0EFFF` | primary text |
| muted | `#5F5C7D` | `#A19FC2` | secondary text |
| line | `#EBEAF5` | `#2A2847` | 1px borders, dividers |
| hot | `#C2410C` | `#FB923C` | cart badge, urgency |
| ok | `#15803D` | `#4ADE80` | success |
| error | `#DC2626` | `#F87171` | errors, destructive |

Corporate accent amber `#D97706` (`AppColors.corpAccent`) is reserved for Phase 4.

Category tiles (bg / fg), light then dark:

| # | Light | Dark |
|---|---|---|
| 1 | `#E0E7FF` / `#3730A3` | `#262B5C` / `#C7D2FE` |
| 2 | `#FFEDD5` / `#9A3412` | `#4A2410` / `#FED7AA` |
| 3 | `#DCFCE7` / `#166534` | `#123822` / `#BBF7D0` |
| 4 | `#FCE7F3` / `#9D174D` | `#4A1430` / `#FBCFE8` |
| 5 | `#E0F2FE` / `#075985` | `#0C3048` / `#BAE6FD` |
| 6 | `#FEF9C3` / `#854D0E` | `#3F3510` / `#FEF08A` |

All text/background pairs are tested >= 4.5:1 in both modes (`test/core/theme/vendora_tokens_test.dart`).

## Typography (bundled in `assets/fonts/`, no runtime download)

- Headings / section titles: **Varela Round** (Regular).
- Body, prices, buttons, labels: **Nunito** (variable, 400/600/700/800).
- Scale (sp): 11 meta (store name, tile label, badge; never body) · 12 caption · 13 body-sm · 14 body / price · 16 section title · 18 product title · 20 page title · 22 price-large.

## Spacing, radius, elevation

- Spacing (4-pt): 4, 6, 8, 10, 12, 16, 20, 24, 32. Screen edge padding 16; grid gap 10.
- Radius: chip / qty 12 · card / tile / image 14 · input / search 12 · button 14 · floating nav / buy bar / sheet 20 · pill 999.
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
- Bottom nav: 4 tabs (Explore, Cart, Orders, Account).
