# Changelog

## v1.2.0 (2026-12-07)

### Added
- **7-Language UI & Chat Support (`EN / DE / ES / PT / FR / IT / RU`):**
  - Added [Locales.lua](PortalTaxi/Locales.lua) with complete translations for **English (`enUS`/`enGB`)**, **German (`deDE`)**, **Spanish (`esES`/`esMX`)**, **Portuguese (`ptBR`)**, **French (`frFR`)**, **Italian (`itIT`)**, and **Russian (`ruRU`)**.
  - Automatic client locale detection via `GetLocale()`, plus a live **`Lang:`** switcher button in the header (and `/pt lang` slash command) that updates all tabs, buttons, destination names, status bars, and trade bar text instantly without `/reload`.
- **UTF-8 Multilingual Chat & City Parser:**
  - Added `L.LowerUTF8` in `Logic.lua` and UTF-8-safe alias matching so Mages catch portal requests in English, German, Spanish, Portuguese, French, Italian, and Russian simultaneously (including localized city names like *Ventormenta, Ventobravo, Hurlevent, Roccavento, Штормград*, localized currency tokens `g/г/oro/ouro`, and localized inn tags).

## v1.1.0 (2026-12-07)

### Added
- **On-Duty Mage Roster (`Magier im Dienst`):**
  - Mages can toggle **`Im Dienst: AN/AUS`** in the Cockpit or via `/pt duty` to broadcast availability, zone, reagent stock (`Rollen` / `Runen`), and minimum fee over the `PTAXI` addon prefix (`#PortalTaxi` channel + Guild heartbeat every 55s).
  - Also parses standard Mage portal ads in `#PortalTaxi` and `/2` Trade chat (`WTS Portal`, `Biete Port`, `[PortalTaxi] Magier im Dienst`) into the live roster.
  - Travelers see all active same-faction Mages in the Customer tab with 1-click **`Anfragen`** (pre-fills a formatted whisper directly to that Mage).
- **Live Driver Feedback (`PTAXI` Job Pings):**
  - Accepting/inviting a customer sends a silent `JOB^ACCEPTED` addon ping; casting *Scroll of Liminal Passage* sends `JOB^PORTING`; finishing the portal sends `JOB^DONE`, updating the customer's order box live.
  - Optional **`Auto-Whisper nach Invite`** toggle in the Mage Cockpit to open a prefilled `"Bin unterwegs!"` chat whisper on invite.
- **Inn-Ready Clarity, Sorting & Quick Dismiss:**
  - Bounty rows now display explicit `[Inn ✓]` / `[Inn?]` / `[Kein Inn!]` indicators for *Scroll of Liminal Passage* readiness.
  - Added **`Sort: Neueste / Gold / Gasthaus`** toggle and **`Ton: AN/AUS`** alert toggle in the Mage Bounty-Board.
  - **Right-click** any bounty row to dismiss/hide it individually.
- **Commands & Tooltip:** Added `/pt duty` and `/pt help`, plus live `Magier im Dienst` status inside the Minimap button tooltip.

### Fixed
- Custom location override (`custLocCustom`) in the Customer tab is now used when posting the order to chat (previously only displayed in preview).
- Filtered Mage ads out of `L.ParseChatBounty` so Mage taxi advertisements never appear as false customer bounties.
- Unified addon version string (`PT.VERSION = "1.1.0"`) with `PortalTaxi.toc`.
- Preserved custom toggle button colors cleanly across mouse-leave hover states in `UI.lua`.

## v1.0.2-beta
- Fixed `#PortalTaxi` channel join ordering using `JoinTemporaryChannel` after `/1` connects so `PortalTaxi` never occupies channel slot `/1`.
- Added custom PortalTaxi emblem logo (`Media/logo.tga`).

## v1.0.0-beta
- Initial beta release: Customer order builder, Hybrid Mage Bounty Board, Auctionator reagent cost math, Secure 1-click Scroll & Portal buttons, and Trade verification bar.
