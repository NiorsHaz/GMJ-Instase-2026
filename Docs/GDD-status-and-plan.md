# Spit : Spell-It-Out - GDD status and plan

Checked against the Google Doc "Spit : Spell-It-Out" (version 0.1, theme "Une fois de plus").
Branch: `Phase2`. This file is the text to paste into the doc.

Note: the Google Doc opens read-only for me, so this file holds the comments.

---

## 1. What is implemented now

| GDD section | Status | What exists in the project |
| --- | --- | --- |
| 1.1 High concept | Done | Turn-based deckbuilder where words are the weapons. |
| 1.2 Genre | Done | Roguelike, 2D, deckbuilder, turn-based. |
| 1.3 Platform | Done | PC, Godot 4.7, compatibility renderer. |
| 2 Story and setting | Not started | No dialogue, no cutscenes, no Concise fight dialogue. |
| 3.1 Core loop | Done (first version) | Fight -> gold and a new word -> next fight or a shop level -> boss. `Scene/level_run.tscn` runs 7 levels (5 fights and 2 shops as their own levels), then the boss. |
| 3.3 Core mechanics | Partial | Move on a 6 cell line, select cards into a queue, range and facing decide hits, cooldowns, enemy stun field (not used by any card yet). The hand holds 4 cards. Every other owned word waits in the draw pile, and used cards go to the cooldown pile, then back to the draw pile. |
| 3.4 Controls | Done | Arrows move, Enter turns the Librarian, E or right click runs the turn, left click selects or removes a card, R restarts after the end. |
| 3.5 Win / loss | Done | All enemies plus the boss down = victory. 0 PV = game over. |
| 3.6 Balancing | First pass | Player 10 PV. Enemy 10 PV, 1 damage. Boss 20 PV, 2 damage. Gold 10 per kill, 15 per cleared fight. |
| 4.1 Progression | Partial | Only the book grows: one free word per cleared fight, plus bought words. Every owned word is in the deck, and the hand holds 4 of them. No level or skill tree. |
| 4.2 Economy | Done (first version) | Gold from kills and from cleared fights. Spent in the shop on words from 20 to 120 gold. |
| 4.3 Inventory | Partial | One book, `max_word = 10`, and the deck holds all of it. No items, no rarity. |
| 4.4 Skills | Not started | Replaced for now by the words themselves. |
| 4.5 Enemy AI | Partial | One archetype: turn, move, shoot at 1 cell and only in front. |
| 5.1 World | Partial | One straight line of 6 cells, the player always goes right. |
| 5.2 Levels | Done (first version) | Tutorial of 5 steps (`Scene/level_tutorial.tscn`), then the run level with 3 places and the boss. |
| 6.1 Visual style | Partial | Green sketch art for the Librarian and the boss, sepia library background, code VFX (rings, sparks, numbers). |
| 6.2 UI/UX | Partial | Main menu, tutorial banner, battle HUD (cards, queue, hearts, gold), shop, end overlay. |
| 7.3 Save system | Session only | State lives in memory for the session: the tutorial flag, the gold, the owned words, the health and the fight number. Nothing is written to disk, so closing the game resets to a fresh start. The menu goes straight to the run when the tutorial is done. A run that ends starts again from fight 1. |

### Where the new code is

- `Scene/level_run.tscn` + `Scripts/level_run.gd`: the complete level. 7 levels (5 fights and 2 shops as their own levels), then the boss.
- `Scripts/UI/shop_overlay.gd`: the shop. Offers 3 words the player does not own, for gold. A bought word goes into the run and into the book at once.
- `Scripts/Autoloads/GameManager.gd`: the run state (gold, owned words) shared between scenes.
- `Resources/Books/WordCatalog.tres`: 10 words with stats and prices.
- `Resources/Books/StarterBook.tres`: the 4 words the player starts with (Verse, Sonnet, Rose, Ode).
- `Scripts/Battle/battle_director.gd`: new `encounter_cleared` and `enemy_defeated` signals, and `auto_boss` so a level can own its own flow.

---

## 2. Where the game is not yet true to the doc

1. The free word per fight is now fixed per place (Melancholy, Serenade, Ballad). The doc ties each word to a place and a monster; the monster link is still missing.
2. One enemy type only. The doc wants the monster paper, the Idk and the Np as different behaviours.
3. No story layer: no dialogue boxes, no portraits, no lexicon, no pages, no death and intro scenes.
4. Nothing persists between runs. Pages, unlocked words and the filled shelves are the heart of the doc.
5. No audio at all, and no title options.
6. `Scenes/ShopUI.tscn` is an old mock with its own test resources. The game now uses the new shop overlay, so the mock can be removed or rebuilt with the final art.

---

## 3. Plan

### Milestone A - close the vertical slice (about 2 weeks)

1. **Word reward per fight - done.** Each cleared fight gives a fixed word for its place, and 30 gold instead when the book is full.
2. **Three enemy types.** Add one `.tres` per type and one behaviour each: the monster paper shoots, the Idk backs away, the Np waits and hits hard. Data in `Resource/Data/Enemy/`.
3. **Boss dialogue that shortens - done (first version).** The boss's line goes from "Words are heavy." down to "W." as it loses health, shown in the battle banner. The boss also attacks less often, on a fixed pattern.
4. **Show the word in the HUD.** The catalog already knows each word's damage, range and cooldown. Add the type and the description to the card face.
5. **Balance pass.** Raise enemy HP and damage per place, and check that the player can reach the boss with 3 to 6 words.

### Milestone B - the run layer (about 3 weeks)

1. **Save the run - session only.** State lives in memory for the session; nothing is written to disk. The menu continues the run with no "Continue" button yet. Next step: separate Start and Continue buttons, and (later) a real save file per profile.
2. **Lexicon and pages.** A menu that lists owned words, with locked words shown as abbreviations.
3. **Shelf progression.** The library shelves fill with books for each unlocked word, and the background gets warmer. This is the doc's main visual promise.
4. **Death screen.** The door closes and opens again, with one line that changes each run.

### Milestone C - the story (about 3 weeks)

1. **Dialogue system.** Text box, speaker name, static portrait, no choices. Data in a simple script file per fight.
2. **Two cutscenes.** Intro and ending, still images with pans and fades, under 30 seconds, skippable.
3. **The Concise fight.** Its lines shorten with each lost heart, and the last line is the full sentence.
4. **Main menu final.** Start, Continue, Lexicon, Options, Quit, with the final art.

### Milestone D - polish (about 4 weeks)

1. Audio: gramophone music and the typewriter sound, then the rest.
2. Final art for the shop, the portraits and the card faces.
3. Accessibility: text scale, control remap, readable color contrast.
4. Balance, playtests, and a build for itch.io.

### Decisions still open (keep them TBD in the doc)

- Is gold the only currency, or do words cost their own resource?
- Does a bought word join the book at once, or only after the fight?
- Do cooldowns reset between fights (they do now)?
- Is the shop a place in the library, or a screen between fights (it is a screen now)?
