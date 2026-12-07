<p align="center">
  <img src="docs/logo.png" width="180" alt="PortalTaxi Logo">
</p>

# PortalTaxi (WoW Forever 1.60.x)

**Turn *Scroll of Liminal Passage* (`213548`) into an on-demand Uber service for Azeroth.**  
Travelers resting at any remote inn (Everlook, Gadgetzan, Booty Bay, etc.) set a gold bounty for a capital portal — Mages see live bounties on a dark-theme Bounty Board, teleport straight to the customer's inn with 1 click, verify payment in the trade bar, and drop the portal.

![Client](https://img.shields.io/badge/WoW_Forever-1.60.1-7c3aed) ![Version](https://img.shields.io/badge/version-1.2.0-gold) ![CurseForge](https://img.shields.io/badge/CurseForge-Approved-f16436) ![Languages](https://img.shields.io/badge/Languages-7_(EN%2FDE%2FES%2FPT%2FFR%2FIT%2FRU)-blue) ![License](https://img.shields.io/badge/license-MIT-green)

**CurseForge:** [PortalTaxi (WoW Forever)](https://www.curseforge.com/wow/addons/portaltaxi-forever)

---

## Features

### Multilingual UI & Chat Scanner (7 Languages)
- **Full Localization:** Auto-detects WoW client locale (`enUS/enGB`, `deDE`, `esES/esMX`, `ptBR`, `frFR`, `itIT`, `ruRU`) with an instant **in-window `Lang` switcher** (`Auto -> EN -> DE -> ES -> PT -> FR -> IT -> RU`) — no `/reload` required.
- **Cross-Language Chat Parsing:** Understands portal requests & capital names across all 7 languages simultaneously (e.g., *Stormwind / Sturmwind / Ventormenta / Ventobravo / Hurlevent / Roccavento / Штормград*) via UTF-8-safe matching.

### For Travelers (Non-Mages & Alts)
- **Live On-Duty Mage Roster (`Magier im Dienst`):** See active Mages currently on duty (from `#PortalTaxi` addon beacons or `/2` Trade ads) with their current zone, minimum fee, and reagent status (`Rolle ✓`), and whisper them directly with **1 click (`Anfragen`)**.
- **Live Driver Feedback:** When a PortalTaxi Mage accepts your invite or casts *Scroll of Liminal Passage*, your order box updates automatically (`hat uebernommen` -> `portet jetzt zu dir` -> `Portal gestellt`).
- **Automatic Resting Check (`IsResting`):** Warns immediately if you are not resting inside an inn (required by *Scroll of Liminal Passage*).
- **Capital Selection:** Stormwind, Ironforge, Darnassus (and Orgrimmar, Undercity, Thunder Bluff for Horde, plus extra portals if known).
- **Custom Gold Bounty:** Quick presets (`50s` – `5g`) or custom gold/silver input, showing estimated Mage material costs (`Scroll + Rune of Portals`) via **Auctionator** if installed.
- **Forever-Safe Chat Posting:** Opens the formatted bounty draft in `#PortalTaxi` (cross-layer channel) or `/2 Trade` — press `Enter` to send cleanly without triggering Forever's addon chat restrictions.
- **1-Click Trade Fill:** When the Mage opens the trade window, click **`Einlegen`** on the attached trade bar to fill your exact agreed gold bounty.

### For Mages (`Bounty-Board`)
- **`Im Dienst` (On-Duty) Mode:** Toggle `/pt duty` or **`Im Dienst: AN/AUS`** in the cockpit to broadcast your availability, zone, reagent counts, and minimum fee live to travelers.
- **Hybrid Listener & Inn Badges:** Captures structured `#PortalTaxi` requests **and** normal `/2 Trade` / `/1 General` / `/say` / `/yell` portal requests from players without the addon, showing clear `[Inn ✓]` / `[Inn?]` / `[Kein Inn!]` indicators.
- **Sorting, Sound & Quick Dismiss:** Sort bounties by **Neueste**, **Gold**, or **Gasthaus**, toggle sound alerts (`Ton: AN/AUS`) and optional **`Auto-Whisper nach Invite`**, or **Right-Click** any bounty row to dismiss it.
- **Live Net Profit:** Shows offered bounty and estimated net profit after Scroll (`213548`) + Rune (`17032`) prices.
- **4-Step Cockpit & 1-Click Actions:**
  1. **Invite & Whisper** (supports WoW Forever `"First Surname"` names with spaces + automatic live status ping)
  2. **`Rolle nutzen`** (`SecureActionButtonTemplate` — `/targetexact <Customer>` + `/use item:213548`)
  3. **Trade Verification Bar** (highlights green when offered gold matches bounty, red if lower)
  4. **`Portal: <City>`** (1-click portal cast) + automatic trip & gold history tracking.

---

## Installation

1. Install via **[CurseForge](https://www.curseforge.com/wow/addons/portaltaxi-forever)** or download the latest **`PortalTaxi-v1.2.0.zip`** from [Releases](../../releases/latest).
2. Extract so the folder path is:
   ```text
   World of Warcraft/_forever_/Interface/AddOns/PortalTaxi/PortalTaxi.toc
   ```
3. **Important:** Completely **restart WoW** (a `/reload` alone will not detect a newly added addon folder) and make sure **PortalTaxi** is enabled in the AddOns list on the Character Select screen.

---

## Slash Commands

- `/pt` or `/portaltaxi` — Toggle the main window
- `/pt duty` — Toggle Mage **Im Dienst (On Duty)** availability status
- `/pt demo` — Load sample bounties & on-duty mages to test both tabs solo
- `/pt join` — Join the `#PortalTaxi` cross-layer channel
- `/pt clear` — Clear current open bounties and mage roster
- `/pt minimap` — Show/hide the minimap button
- `/pt lang` — Cycle UI & chat language (`Auto / EN / DE / ES / PT / FR / IT / RU`)
- `/pt help` — Print available slash commands

---

## Feedback & Beta Testing

Found a bug on WoW Forever `1.60.1`, have an idea (e.g. English UI toggle, more destinations, auto-pricing), or want to contribute? Open an [Issue](../../issues) or submit a PR!
