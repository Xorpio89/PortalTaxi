SUMMARY (CurseForge Short Summary — Copy & Paste):
Turn Scroll of Liminal Passage into an on-demand inn-to-capital portal taxi & bounty board for WoW Forever.

================================================================================
DESCRIPTION (CurseForge Main Page Markdown — Copy & Paste below this line):
================================================================================

# PortalTaxi (WoW Forever)

**Turn *Scroll of Liminal Passage* into an on-demand Uber service across Azeroth!**

Stuck at a remote inn like **Everlook**, **Gadgetzan**, or **Booty Bay** with your Hearthstone on cooldown? **PortalTaxi** lets travelers post a gold bounty for a capital portal — and lets **Mages** browse live bounties, teleport straight to the customer's inn with 1 click, verify payment in the trade window, and open the portal home.

---

## How It Works

### Multilingual (7 Languages Built-In)
- Automatically adapts UI, city names, whispers, and ads to **English, German, Spanish, Portuguese, French, Italian, or Russian** (`GetLocale()`), or switch anytime via the header **`Lang:`** button / `/pt lang`.
- The hybrid Trade/General chat scanner parses portal requests across all 7 languages simultaneously.

### For Travelers (Any Class & Alts)
1. **Live On-Duty Mage Roster:** Browse **Magier im Dienst** right inside `/pt` (populated by PortalTaxi addon beacons + Trade chat mage ads) and click **`Anfragen`** for a 1-click pre-filled whisper request!
2. Step inside any inn / resting area — **PortalTaxi** checks `IsResting()` automatically and warns you if *Scroll of Liminal Passage* wouldn't work yet.
3. Open `/pt` (or click the minimap button) and select your destination (**Stormwind**, **Ironforge**, **Darnassus** — plus Horde capitals **Orgrimmar**, **Undercity**, **Thunder Bluff**, and extra portals if known).
4. Pick a **gold bounty** preset (`50s` – `5g`) or enter a custom amount. Estimated Mage reagent cost (*Scroll + Rune of Portals*) is calculated live if **Auctionator** is installed.
5. Click to pre-fill your formatted request in `#PortalTaxi` or `/2 Trade`, then press `Enter` *(100% compliant with WoW Forever's chat restrictions)*. Watch live status updates as your Mage accepts and ports to you!
6. When the Mage invites you and opens Trade, click **`Einlegen`** on the attached trade bar to auto-fill the exact agreed gold bounty.

### For Mages (`Bounty-Board`)
- **`Im Dienst` (On-Duty) Roster Broadcast:** Toggle **Im Dienst: AN/AUS** (or `/pt duty`) to advertise your location, reagent stock (`Rollen`), and minimum fee live to travelers.
- **Live Hybrid Listener & Inn Badges:** Captures structured `#PortalTaxi` bounties across layers **and** scans `/2 Trade`, `/1 General`, `/say`, `/yell`, and whispers for players asking for portals without the addon, with `[Inn ✓]` / `[Inn?]` / `[Kein Inn!]` indicators.
- **Smart Sorting & Controls:** Sort by **Neueste**, **Gold**, or **Gasthaus**, toggle sound alerts (`Ton: AN/AUS`) and **Auto-Whisper nach Invite**, or **Right-Click** any bounty row to dismiss it.
- **Net Profit Preview:** Displays offered gold and estimated net profit after *Scroll of Liminal Passage* (`213548`) + *Rune of Portals* (`17032`) costs.
- **4-Step Cockpit & 1-Click Actions:**
  1. **Invite & Whisper** *(full support for WoW Forever `"First Surname"` names with spaces + live addon status ping)*
  2. **`Rolle nutzen`** — 1-click macro button (`/targetexact` + `/use item:213548`) to teleport right to your customer's inn
  3. **Trade Verification Bar** — docks onto the Trade window and highlights green when the offered gold matches the bounty (or red if lower)
  4. **`Portal: <City>`** — 1-click portal cast button + automatic trip & gold revenue history

---

## Slash Commands

- `/pt` or `/portaltaxi` — Open / close the main window
- `/pt duty` — Toggle Mage On-Duty availability (`Im Dienst`)
- `/pt demo` — Load sample bounties & on-duty mages to test solo
- `/pt join` — Manually join the `#PortalTaxi` cross-layer channel
- `/pt clear` — Clear current bounties and mage roster
- `/pt minimap` — Toggle the minimap button
- `/pt lang` — Switch UI language (`Auto / EN / DE / ES / PT / FR / IT / RU`)
- `/pt help` — Show slash commands

---

## Notes for WoW Forever (`1.60.x`)

- Built specifically for **WoW Forever (`1.60.1`)** mechanics (*Scroll of Liminal Passage*, cross-layer custom channels, Forever character surnames, and safe hardware-confirmed chat posting).
- **Important after first install:** Completely restart the WoW client (a `/reload` alone will not detect a newly added addon folder) and make sure **PortalTaxi** is enabled in your AddOns list.

---

## Source & Beta Feedback

Source code, releases, and bug reports: [GitHub — Xorpio89/PortalTaxi](https://github.com/Xorpio89/PortalTaxi)
