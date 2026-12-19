<img src="assets/logo.png" alt="The Comfy Wizard logo" width="160">

# Comfy Types

A small, lightweight addon for **World of Warcraft: Forever** that shows the biomes where you are and the
creature type and family of your target, for gear bonuses that only work in certain places or against
certain creatures.

Created by **The Comfy Wizard**, WoW Forever Rogue Theorycrafter.

![The Comfy Types window](assets/screenshots/window.png)

## Features

- A compact window with your biomes, the time of day, the season and your target's details
- Drag it anywhere, resize it from the bottom right corner, or lock it in place
- Separate font, size and color settings for labels and values
- Position, size, lock state and settings are remembered between sessions
- Available in English, German, French, Spanish (Spain and Latin America), Italian, Brazilian Portuguese,
  Russian, Korean, and Simplified and Traditional Chinese

## Commands

| Command | What it does |
| --- | --- |
| `/comfy` | Show or hide the window |
| `/comfy options` | Open the options (not available during combat) |
| `/comfy reset` | Reset all settings, after a confirmation |

## Window buttons

Stacked in the top right corner, from top to bottom:

| Button | What it does |
| --- | --- |
| X | Hide the window (`/comfy` brings it back) |
| Cog | Open the options |
| Lock | Lock or unlock dragging and resizing |

## Where each field comes from

| Field | Source | Possible values |
| --- | --- | --- |
| **Biome** | Your sub-zone or zone, looked up in a table built from the game's `AreaTable` and `AreaGroupMember` data. A sub-zone also has the biomes of the zones around it. | Forest / Grassland, Mountainous, Snowy, Desert, Swamp, Wasteland, Haunted, Cavernous, Volcanic, Stronghold / City (one or more), `None`, or `Unknown area` |
| **Time** | The game's `C_DateAndTime.IsDayTime()` | `Day` or `Night` |
| **Season** | An **estimate**: the game does not report a season. "Auto" uses the month of the server's date, or you can choose one. | Spring (March to May), Summer (June to August), Autumn (September to November), Winter (December to February) |
| **Target** | `UnitName("target")` | The name, or `No target` |
| **Type** | `UnitCreatureType("target")` | Beast, Humanoid, Undead and so on, or `None` |
| **Family** | `UnitCreatureFamily("target")` | Wolf, Spider and so on, or `None` for creatures without a family |

The game can hide a target's details in some situations. The fields then show `Hidden`.

The biome table was built from game build 1.60.1.71542, so a patch that changes zones needs a new one. The
biome group names follow [WoWSims](https://github.com/wowsims/forever).

## Options

Found under **Options > AddOns > Comfy Types**, or with `/comfy options`.

| Option | Default |
| --- | --- |
| Label font, size (8 to 24) and color | Game default, 13, gold |
| Value font, size (8 to 24) and color | Game default, 13, white |
| Background color | Near black |
| Background opacity | 85% |
| Border color | Black |
| Show heading | On |
| Show time of day | On |
| Show season | On |
| Season | Auto (by server date) |
| Reset to defaults | Also restores the window's size and position, and unlocks it |

Fonts shared by other addons through LibSharedMedia appear in the font lists. The button icons follow the
border color, and turn gray when that color would not show against the background.

<img src="assets/screenshots/options.png" alt="The Comfy Types options page" width="640">

## Install

Copy this folder to `World of Warcraft/_forever_/Interface/AddOns/comfytypes`, then restart the game.

## License

[MIT](LICENSE)
