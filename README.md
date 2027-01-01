# Demon Nicknames

Give each demon in your party a nickname of your own in *Shin Megami Tensei V: Vengeance*. The game then shows it in place of the demon's name.

This is a fan-made mod and has nothing to do with the makers of the game.

## Features

- Name every demon in your party, the ones in your stock too
- You type the name on a screen that looks and works like the game's own name entry. Japanese, Korean and Chinese input methods work
- The nickname belongs to that one demon. Enemies of the same kind and the Compendium keep the original name
- Only what you see on the screen changes, never the demon itself. Turn the mod off and the original names are back

## Requirements

- Shin Megami Tensei V: Vengeance (Steam, version 1.0.3a)
- [Infinifusion](https://github.com/mugenrei/infinifusion/releases) (tested with 2026.0453)
- [Yayoi MCM](https://github.com/makiyayoi/yayoi-mcm/releases) 1.1.0 or newer, the settings menu (folder name `yayoi-mcm`)
- A keyboard to type with

## Installation

1. Install [Infinifusion](https://github.com/mugenrei/infinifusion/releases) (see its own instructions)
2. Put the `demon-nicknames` folder into `Project\Content\Paks\~mods\Infinifusion` in the game folder
3. Do the same with the `yayoi-mcm` folder from Yayoi MCM, if you don't have it yet or yours is older than 1.1.0
4. Restart the game

If the menu shows `Needs Yayoi MCM 1.1.0` instead of the settings, your Yayoi MCM is too old. Update it as in step 3.

## Giving a nickname

1. On the field (Da'at), press F8 or hold D-pad Right to open Yayoi MCM and select **Demon Nicknames**
2. Choose a demon. The ones you fight with are under **Active**, the others under **Stock**
3. Type the name, press Enter and choose **Yes**

A nickname can have up to 16 characters, or 8 in Japanese, Korean or Chinese. Leave it empty to go back to the original name. Esc cancels. The letter `<` cannot be used.

With a gamepad you can choose the demon and confirm, but the name itself needs a keyboard, as in the game on PC.

| Setting | What it does |
|---|---|
| Enabled | Shows the nicknames. On at first |
| Active / Stock | Your demons. Choose one to name it |
| Clear All Nicknames | Takes every nickname away. Only there when you have given one |

## Where you see it

- The party on the field, in battle and in the menus, also when you choose demons for a fusion, and the status screen
- The name at the target in battle, and the battle texts
- The result screen and the texts for a level-up
- Above what the demon says after a battle and in the Demon Haunt
- The notice that a demon wants to talk in the Demon Haunt, and the texts for gifts there
- The question when you part with a demon

The original name stays wherever the game means the kind of demon and not yours: the Compendium, the demon a fusion makes, the Essences, Analyze, enemies, negotiations and the story. It also stays inside what demons say. In battle, the status screen shows the original name while an enemy of the same kind is there.

## When a nickname is gone

- When you part with the demon or use it in a fusion, its nickname is gone with it
- A demon you summon from the Compendium is a new one, so it starts without a nickname, even if you registered it while it had one

## Updating

Close the game, delete the old `demon-nicknames` folder and put the new one there. Your nicknames are in your save data, so you won't lose them.

## Uninstalling

Close the game and delete the `demon-nicknames` folder from `Project\Content\Paks\~mods\Infinifusion`. All demons have their original names again.

## Good to know

- Guests can't be given a nickname. They are in the list, but you can't choose them
- Each save has its own nicknames. I haven't tested whether they carry over into a new cycle
- If the game's font doesn't have a letter, the mod tells you and you can type another one. In Korean and Chinese it can't check this, so a rare letter may not show everywhere

## For mod authors

Your mod can ask for the nickname of a demon and show it too. See [docs/API.md](docs/API.md).

## License

[GPL-3.0-only](LICENSE). Copyright (c) 2026 makiyayoi

The game and everything in it belong to their owners.
