# Colour Guide

The colours Holo Dread uses now, and when to use each one. See them side by
side in the [swatch sheet](docs/colour_swatches.svg).

## The short version

- **Interface: plum, cream and amber.** Plum is the surface, cream is the text,
  amber marks what is selected or important.
- **No teal or green interface backgrounds.** They clash with the theme.
- **Cyan and violet mean "magic":** cards, foil and pickups.
- **Teal and sodium orange belong to the world:** lights, screens and the view
  outside.
- Red means something is wrong or missing.

For menus, panels and buttons, use
[the theme](scenes/holo_desktop_theme.tres) instead of typing colours in.

## Interface

### Surfaces and borders

| Name | Hex | When to use |
| --- | --- | --- |
| Night | `#09040E` | Full-screen menu background |
| Dim | `#040109` | Overlay behind a held item: 60% binder, 70% parcel, 80% card, 90% pack opening |
| Panel | `#160E1C` | Dialogs, menus and workspaces, at 94–97% opacity; text on amber badges |
| Button | `#251529` | Resting buttons; frames at 75% opacity |
| Hover | `#493052` | Hovered and pressed buttons |
| Disabled | `#1D1621` | Buttons that can't be used |
| Border | `#72506E` | Resting borders and dividers |
| Amber | `#D99A45` | Focus, pressed, open tab, dialog outline, count badges, notices |

Shadows are black at 55–65% opacity.

### Text

| Name | Hex | Theme variation | When to use |
| --- | --- | --- | --- |
| Cream | `#F5E6D3` | `Label`, `Button` | All normal text: menus, titles, HUD and print on cards |
| Bright cream | `#FFF5E6` | `Button` hover, pressed | Text on an active button |
| HUD shadow | `#0F0517` | — | Drop shadow behind text over the 3D world |
| Muted mauve | `#BAA3B8` | `Muted` | Captions, hints, secondary details |
| Amber | `#D99A45` | `Notice` | Messages to act on, and the "continue" hint under dialogue |
| Disabled grey | `#8C858A` | `Button` disabled | Unavailable actions |
| Missing red | `#F23833` | — | A card missing from the binder |

### Binder

| Name | Hex | When to use |
| --- | --- | --- |
| Cover | `#2B0F3D` | Binder cover and the open tab |
| Closed tab | `#1C0B29` | Tabs that aren't open |
| Page | `#130D1C` | Binder pages |
| Violet edge | `#9E38D9` | Cover edge at 80%, closed tabs at 50% |
| Sleeve | `#05040A` | Empty card pockets, at 90% opacity |

An open tab or a lit pocket gets an amber (`#D99A45`) border.

## Cards

| Name | Hex | When to use |
| --- | --- | --- |
| Cream | `#F5E6D3` | Text printed on a card |
| Card panel | `#1F1C2B` | Card body |
| Window purple | `#572178` | Picture window |
| Cyan | `#4CDBE6` | Window border, pickup glow, second halo colour |
| Violet | `#9E38D9` | Default halo colour |

### Finishes

The two halo colours and the confetti are set in
[card_style.gd](scripts/cards/card_style.gd). Use a finish's colours only for
that finish, so the player can learn to recognise it.

| Finish | Halo | Confetti |
| --- | --- | --- |
| Standard | `#9E38D9` `#4DDBE6` | Cream, cyan, magenta, pink |
| Foil | `#B8C8E8` `#5A6A90` | Silver blues, white |
| Holo | `#C759D9` `#4DDBE6` | Pastel spectrum |
| Reverse holo | `#7FE0D0` `#A080E0` | Mint, blue, lilac, pink |
| Cosmos | `#5040C0` `#D050B0` | White, blue, violet, pink |
| Cracked ice | `#A0E8FF` `#3870C0` | White, ice blues |
| Rainbow | `#FF5090` `#40D0FF` | Full spectrum |
| Gold | `#FFC840` `#B06A10` | Golds |
| Black and white | `#D8D8D8` `#505050` | Greys |
| Misprint | `#FF30C0` `#20E0FF` | Offset red, green and blue |
| Cursed | `#7A20A8` `#200830` | Near-black to violet |
| Double cursed | `#E01848` `#7020B0` | Blood red, magenta, violet |
| Mascara rain | `#7880A8` `#282840` | Inky blue-greys |
| Black mould | `#6A8040` `#1C2810` | Sickly greens |
| Dot matrix | `#E6E0C8` `#505070` | Old paper, slate |
| Deep black | `#7B2CBF` `#14002A` | Black to lavender |

### Booster packs

| Pack | Main colours |
| --- | --- |
| Standard | Blue `#29428C`, `#8CA1D1`, `#293659` |
| Light | Near white `#CCD6F5`, `#F5F7FF`, `#9EA8CC` |
| Noir | Black and grey `#040404`, `#D1D1D1`, `#171717` |
| Rare gold | Wine `#730F17`, gold `#FFC74C`, `#9E6B1A` |
| Premium holo | Violet `#4C1F99`, `#CCCCFF`, `#333366` |
| Special pastel | Pastels `#DBC2E6`, `#FFEBF5`, `#A88AB8` |

## World

These are lit or shaded in 3D, so they look different on screen from the hex
value. Don't reuse them for interface panels.

### Room lighting

| Name | Hex | When to use |
| --- | --- | --- |
| Violet ambient | `#7340A6` | Overall room fill |
| Deep teal | `#051F26` | Sky and background |
| Teal light | `#30BFCC` | Cool accent light |
| Screen teal | `#39B8C4` | Monitor glow |
| Warm orange | `#FF9E45` | Lamps |
| Coral light | `#FF8761` | Secondary warm light |

### Outdoors

| Name | Hex | When to use |
| --- | --- | --- |
| Sodium orange | `#FF8C29` | Street lamps and their glow |
| Lamp cream | `#FFD185` | Lit lamp heads |
| Window gold | `#CCB261` | Lit shop windows |
| Night blues | `#131B26`, `#182438`, `#212E45` | Road and buildings |
| Pine teals | `#093333`, `#0E3D42`, `#1A4C40` | Trees and shrubs |
| Water | `#2B7D87` | Water |

### Props

| Name | Hex | When to use |
| --- | --- | --- |
| Calendar plum | `#3D1F4C` | Calendar stand and back |
| Paper peach | `#CC9673` | Calendar pages |
| Coral | `#C74557` | Calendar date band |
| Calendar teal | `#38B8C4` | Calendar binding loops |
| Poster maroon | `#40141F` | Lettering on posters |
| Sign cream | `#FFE6AD` | Brand signs |
| Cardboard | `#85542E`, tape `#4C2B17` | Parcels |

The hallway has its own cold, drab set (sage `#99A38F`, dado `#546B61`, tube
white `#E6F7FF`, exit green `#00803D`). Keep it there, so the hallway feels
unlike the bedroom.

## Adding a colour

1. Use one from this guide if it fits.
2. For a repeated interface style, add a variation to the theme.
3. If a new colour is needed, add it here with its purpose.

The developer-only asset lab has a separate grey palette and isn't covered.
