# SEND MORE MEN — Simplified Chinese Localization Fix (简体中文翻译修复)

A lightweight, **non-intrusive community hotfix mod** for **SEND MORE MEN** (`appid: 5571410`, tested on **`v1.12.11`**) that fixes mistranslations, phonetic transliterations, missing faction keys, redundant parentheses, and inconsistent naming in the Simplified Chinese (`zh-CN`) localization table (`u.zh`).

> **Note / 提示:** This is a **temporary community stopgap** until the developer (Loktar) ships the official localization update. **The author is not a native Chinese speaker** — feedback and corrections from native speakers are very welcome!
>
> **Smart & Future-Proof (`v1.1.0`):** Each fix uses an `old`-value guard inside a `try/catch` wrapper. New units/characters/text added in future game updates are completely untouched, and if the developer officially fixes a string, this patch **automatically steps aside** for that key instead of overwriting it.

---

## What It Fixes (37 Audited Entries)

| Key (EN) | Vanilla (`zh-CN`) | Fixed (`zh-CN`) | Reason |
|---|---|---|---|
| `VOLTIGEUR` | 伏尔提若 | 精锐轻步兵 | Replaces obscure phonetic transliteration |
| `REBELS` | 叛军 | 南军 | Removes ambiguity; aligns with `南方邦联军` |
| `UNION` / `THE UNION ARMY` | 北方联邦 / 北方联邦军 | 北军（北方联邦） / 北方联邦军（北军） | Clear pairing with `南军` |
| `THE CONFEDERATE ARMY` | 南方邦联军 | 南方邦联军（南军） | Clear pairing with `北军` |
| `THE BRITISH` | 英国人 | 英军（红衫军） | Consistent with `REDCOATS` (`红衫军`) |
| `TERCIO` / `THE TERCIO` | 特尔西奥 / 特尔西奥方阵 | 西班牙大方阵 | Matches battle-end strings (`西班牙方阵...`) |
| `NORTH` / `THE NORTHERN ARMY` | *(missing)* | 北方军 / 北方陆军 | Missing keys in vanilla `u.zh` |
| `SOUTH` / `THE SOUTHERN LEGION` | *(missing)* | 南方军 / 南方军团 | Missing keys in vanilla `u.zh` |
| `REDS` / `BLUES` | 红军 / 蓝军 | 红帮 / 蓝帮 | Street gangs (`东区红帮` / `港口蓝帮`) |
| `LA GRANDE ARMEE` | 大军团 | 拿破仑大军团 | Adds historical context |
| `LEGION` | 军团 | 罗马军团 | Removes ambiguity |
| `BOMBACI (GRENADIER)` | 掷弹兵（掷弹兵） | 奥斯曼掷弹兵 | Removes duplicate parentheses |
| `DRABANT (GUARD MUSKETEER)` | 近卫火枪手（近卫火枪手） | 皇家近卫火枪手 | Removes duplicate parentheses |
| `JANISSARY` | 耶尼切里 | 奥斯曼新军 | Standard Chinese historical term |
| `MINUTEMAN` | 一分钟人 | 一分钟民兵 | Clarifies historical militia role |
| `HUSSAR` | 轻骑兵 | 骠骑兵 | Standard historical Chinese term |
| `LANDWEHR` | 后备军 | 国土后备军 | Standard historical term |
| `THE CUBICLE FARM` | 格子间农场 | 格子间社畜 | Natural idiom localization |

Full audited list with reasons: [`fixes_zh_CN.json`](./fixes_zh_CN.json).

---

## Installation (Windows)

1. Close **SEND MORE MEN**.
2. Run **`SMM-ZH-Fix-AutoInstall.bat`** (no Node.js or Python needed — pure PowerShell).
3. Launch the game from Steam and select **简体中文**.

To remove only this fix (preserving any other mods): run **`uninstall_zh_fix.bat`**.

---

## For the Developer (Loktar)

You are welcome to copy/merge [`fixes_zh_CN.json`](./fixes_zh_CN.json) directly into the vanilla `Object.assign(u.zh, {...})` table in `app/index.html`! Every entry contains:
- `key`: exact English source key in `u.zh`
- `old`: current vanilla `zh-CN` value (or `null` if missing)
- `new`: recommended `zh-CN` fix
- `category`: `faction` / `unit`
- `reason`: brief explanation of why the change improves clarity/consistency
