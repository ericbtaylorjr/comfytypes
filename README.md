# Comfy Types

A small World of Warcraft: Forever addon that shows:

- the biomes of the area you are in
- the time of day and the season
- your target's name, creature type and creature family

## Commands

| Command | What it does |
| --- | --- |
| `/comfy` | Show or hide the window |
| `/comfy options` | Open the options |
| `/comfy reset` | Reset all settings, after a confirmation |

The window can be dragged, resized from its bottom right corner, and locked. Fonts, colors and which lines
show are set under Options > AddOns > Comfy Types.

## Notes

- **Biomes** come from a table built from the game's `AreaTable` and `AreaGroupMember` data (build
  1.60.1.71542). The biome group names follow [WoWSims](https://github.com/wowsims/forever).
- **Season** is not exposed by the game. "Auto" estimates it from the month of the server's date
  (March to May is Spring, and so on), and it can be set by hand.
- The game can hide a target's details in some situations; the window then shows "Hidden".

## Install

Copy this folder to `World of Warcraft/_forever_/Interface/AddOns/comfytypes`.
