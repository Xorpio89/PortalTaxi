<p align="center">
  <img src="docs/logo.png" width="180" alt="PortalTaxi Logo">
</p>

# PortalTaxi (WoW Forever 1.60.x)

**Turn *Scroll of Liminal Passage* (`213548`) into an on-demand Uber service for Azeroth.**  
Travelers resting at any remote inn (Everlook, Gadgetzan, Booty Bay, etc.) set a gold bounty for a capital portal — Mages see live bounties on a dark-theme Bounty Board, teleport straight to the customer's inn with 1 click, verify payment in the trade bar, and drop the portal.

![Client](https://img.shields.io/badge/WoW_Forever-1.60.1-7c3aed) ![Version](https://img.shields.io/badge/version-1.0.0--beta-gold) ![License](https://img.shields.io/badge/license-MIT-green)

---

## Features

### For Travelers (Non-Mages & Alts)
- **Automatic Resting Check (`IsResting`):** Warns immediately if you are not resting inside an inn (required by *Scroll of Liminal Passage*).
- **Capital Selection:** Stormwind, Ironforge, Darnassus (and Orgrimmar, Undercity, Thunder Bluff for Horde, plus extra portals if known).
- **Custom Gold Bounty:** Quick presets (`50s` – `5g`) or custom gold/silver input, showing estimated Mage material costs (`Scroll + Rune of Portals`) via **Auctionator** if installed.
- **Forever-Safe Chat Posting:** Opens the formatted bounty draft in `#PortalTaxi` (cross-layer channel) or `/2 Trade` — press `Enter` to send cleanly without triggering Forever's addon chat restrictions.
- **1-Click Trade Fill:** When the Mage opens the trade window, click **`Einlegen`** on the attached trade bar to fill your exact agreed gold bounty.

### For Mages (`Bounty-Board`)
- **Hybrid Listener:** Captures structured `#PortalTaxi` requests **and** normal `/2 Trade` / `/1 General` / `/say` / `/yell` portal requests from players who don't have the addon yet.
- **Live Net Profit:** Shows offered bounty and estimated net profit after Scroll (`213548`) + Rune (`17032`) prices.
- **4-Step Cockpit & 1-Click Actions:**
  1. **Invite & Whisper** (supports WoW Forever `"First Surname"` names with spaces)
  2. **`Rolle nutzen`** (`SecureActionButtonTemplate` — `/targetexact <Customer>` + `/use item:213548`)
  3. **Trade Verification Bar** (highlights green when offered gold matches bounty, red if lower)
  4. **`Portal: <City>`** (1-click portal cast) + automatic trip & gold history tracking.

---

## Installation (Beta)

1. Download the latest **`PortalTaxi-v1.0.0-beta.zip`** from [Releases](../../releases/latest).
2. Extract so the folder path is:
   ```text
   World of Warcraft/_forever_/Interface/AddOns/PortalTaxi/PortalTaxi.toc
   ```
3. **Important:** Completely **restart WoW** (a `/reload` alone will not detect a newly added addon folder) and make sure **PortalTaxi** is enabled in the AddOns list on the Character Select screen.

---

## Slash Commands

- `/pt` or `/portaltaxi` — Toggle the main window
- `/pt demo` — Load 3 sample bounties to preview & test the Mage Bounty Board solo
- `/pt join` — Join the `#PortalTaxi` cross-layer channel
- `/pt clear` — Clear current open bounties
- `/pt minimap` — Show/hide the minimap button

---

## Feedback & Beta Testing

Found a bug on WoW Forever `1.60.1`, have an idea (e.g. English UI toggle, more destinations, auto-pricing), or want to contribute? Open an [Issue](../../issues) or submit a PR!
