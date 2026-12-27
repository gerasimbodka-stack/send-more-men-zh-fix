# 简体中文翻译修复 (Simplified Chinese Localization Fix)

Temporary community localization hotfix for **SEND MORE MEN** (`appid: 5571410`, tested on **`v1.12.11`**).

- **Non-intrusive:** Does not modify gameplay, physics, AI, or multiplayer sync.
- **Update-safe (`v1.3.1`):** Uses an `old`-value guard inside a `try/catch` wrapper. New units and text added in future updates are untouched, and any key fixed officially in a future patch is automatically skipped.
- **Localized VS intro banner:** Optionally patches the 2-army battle intro (`n.short VS a.short` → `H(n) VS H(a)`) and menu `WATCH` label using variable-agnostic matching so future game updates never crash.
- **Non-native author notice:** 作者并非中文母语者，如发现误译或更合适的军史译名，欢迎反馈指正。

![Preview](./assets/preview.jpg)

---

## In-Game Screenshots

![Battle VS Intro](./assets/battle_vs_zh.jpg)

![Before and After](./assets/before_after.jpg)

![Zoomed Cards](./assets/zoomed_cards.jpg)

---

## Summary of Fixes (50 Entries)

| Category | Examples |
|---|---|
| Faction naming & consistency | `REBELS` → `南军`, `UNION` → `北军（北方联邦）`, `THE BRITISH` → `英军（红衫军）`, `TERCIO` / `THE TERCIO` & battle-end strings → `西班牙大方阵`, `REDS` / `BLUES` → `红帮` / `蓝帮` |
| Missing vanilla entries (11) | `NORTH`, `THE NORTHERN ARMY`, `SOUTH`, `THE SOUTHERN LEGION`, `SUNFALL`, `SUNFALL GUARD`, `HIVE`, `MOONFANG`, `WEREWOLVES`, `MY ARMY`, `PAINTED` |
| Unit terms & transliterations | `VOLTIGEUR` → `精锐轻步兵`, `JANISSARY` → `奥斯曼新军`, `MINUTEMAN` → `一分钟民兵`, `HUSSAR` → `骠骑兵`, `LANDWEHR` → `国土后备军` |
| Duplicate parentheses | `BOMBACI`, `DRABANT`, `EQUITES`, `FAHNRICH`, `MENAVLATOS`, `TOXOTES`, `HALBERDIER`, `PRAETORIAN`, `KIBA-MUSHA` |

Files:
- [`zh_CN_patch_flat.json`](./zh_CN_patch_flat.json) — flat `key → value` JSON (50 entries).
- [`fixes_zh_CN.json`](./fixes_zh_CN.json) — detailed list with `key`, `old`, `new`, `category`, and `reason`.

---

## Installation (Windows — 1-Click, No Zip Needed)

1. Close **SEND MORE MEN**.
2. Download and double-click **`SMM-ZH-Fix-AutoInstall.bat`** from [Releases v1.3.1](https://github.com/gerasimbodka-stack/send-more-men-zh-fix/releases/tag/v1.3.1) (automatically fetches the latest `fixes_zh_CN.json` and patcher — pure PowerShell, no Node.js or Python required).
3. Launch the game and select **简体中文**.

To remove only this fix without affecting other mods, download and run **`uninstall_zh_fix.bat`**.
