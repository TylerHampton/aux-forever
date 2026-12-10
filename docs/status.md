# Status

Last updated 2026-12-09, Tyler's time (**`0.10.0.2`** and **Companion `v1.0.3`** released on
`main`; **`0.10.1 build 2`** History pop-out built on `gemini/0.10.1-history` fixing `build 1`
Step 2 Ledger overlap and opacity bleed).

Keep this file short: where things stand, the next step, open questions. When a version is
released, move its notes to `docs/status-history.md` (everything before 2026-11-20 and 0.9's
build-by-build log are there).

## Start here (next session)

**Active testing (`0.10.1 build 2` on `gemini/0.10.1-history`):**
- **History Pop-Out (`FB-069`, `FB-074`, `FB-030`):** Built against approved Option A mockup (`docs/mockups/history-popout-2026-11-29.html`): `core/ledger.lua`, `gui/history_frame.lua`, `core/history.lua` (30-day storage, 14-day Usual math preserved, read-only `daily_series`), top-bar **History** button + `/aux history [item]`, opt-in **Your Avg Buy** tooltip line, instant AH buy/cancel + mailbox sale/buy/expired/cancelled capture, and `/aux clear ledger` + `/aux memory detail`.
- **`build 1` result (2026-12-09, Tyler):** Step 1 Pass; Step 2 Fail (single trade captured right away, but `listing.lua` left Row 1 anchored at `y = -2` on top of column headers after `SetColInfo` added headers, and translucent window opacity let AH text bleed behind it).
- **Fixed in `build 2`:** `listing.lua` now re-anchors existing rows when `headHeight` changes and matches cell padding on header text; `history_frame.lua` sets `TX_COLS` before show inside a 1px inset container, keeps the pop-out opaque independent of the AH opacity slider, and caps 1-day supply bar widths (`<= 22px`) + X-axis edge margins. **`/reload` is enough** from `build 1` (full restart only from `0.10.0.2` or earlier). `1,832` checks passing in New & Classic + `60` fuzz runs. Testing steps 2 to 6 are in `TESTING.md`.
- **`0.10.1` History probes settled `[Seen]` (Tyler, 2026-12-09):** `Frame:CreateLine()`, `SetStartPoint`, `SetThickness` all present (`CreateLine: true true true`); expired auction mails return `nil` from `GetInboxInvoiceInfo`, `0` money, and subjects like `"Auction expired: Waylaid Crate: Expert Curiosities (4)"`.
- **Engineering guard added to `AGENTS.md` (2026-12-09):** Inspect `Gethe/wow-ui-source` (`forever`) before touching Blizzard frames, UI globals, or event payloads; ban calling layout/popup globals; place `PortraitFrameTemplate` children above level 510.

**Released (`auxForever v0.10.0.2` on 2026-12-09 on `main`, PR #53 `c6ed72d`, Release run `48472638985`, tag `v0.10.0.2`, CurseForge Beta file `10182276`):**
- Passed `8/8` in-game checks across `build 1` and `build 2` (Tyler, 2026-12-09). Fixed `FB-092` bank tab taint (`StaticPopup` replaced with `aux.show_popup`, `UpdateUIPanelPositions` removed, coalesced bank scans), `FB-089` clean `Blizzard UI` switch + gold `auxForever` return button above `CloseButton`, `FB-085` Full scan throttle/retries/Cancel scan button, `FB-091` Sniper 3-day note & Companion check, `FB-086` opt-in `Usual price` tooltip line, `FB-088` opt-in `AH supply` tooltip line, `FB-087` `/aux price reset <item>`, and `FB-054` sortable container `Slots` column.

**Released (`auxForever Companion v1.0.3` on 2026-12-09 on `TylerHampton/aux-forever-companion` `main`, PR #9, Release run `48472591248`, tag `v1.0.3`):**
- `auxForeverCompanion.exe` (SHA-256 `518aa7d017382729598d854f936395145ad7fd7e5721be7530e29bfe4f2edd64`). Publishes optional `app_version` inside `data/index.json` (zero new network hosts, Manual Only still silent at startup) and shows an optional gold `Update vX.Y.Z` button in the title bar when a newer release exists. `11/11` Python tests, `21/21` C# tests, and Windows `.NET Framework 4.8` CI build passed.

**Released (`auxForever Companion v1.0.2` on 2026-12-08 on `TylerHampton/aux-forever-companion` `main`, PR #4 `fd7c71f`, Release run `48219768570`, tag `v1.0.2`):**
- Merged security hardening PR #4 (`fd7c71f`), enabled GitHub Actions SHA pinning
  (`sha_pinning_required = true`), and tagged/released `v1.0.2` (`auxForeverCompanion.exe` 105.5 KB,
  SHA-256 `5b544cea540d2ff20f0d460da9581dcbbabd52b66aed171fd66a6037134c0cb7`).

**Released (`0.10.0.1` on 2026-12-02 on `main`, PR #51 `308c965`, Release run `47033874275`, tag `v0.10.0.1`, CurseForge Beta file `9982589`):**
- **Granular scan-age timestamps & freshness colors:** `<1m`, `1m` to `59m`, `1h` to `23h`, `1d` /
  `14d 3h`, capped at `>30d`, using the 5-tier color palette (`<3h` blue, `3-9h` green, `9-24h`
  yellow, `24-48h` orange, `48h+` red, New and Classic looks) in item tooltips (`Value:` line),
  Professions **Materials** hover tooltips, and `/aux price`, plus persisted `#seen` Unix timestamps
  on local scans across `/reload` and midnight. `AuxForeverAPI` stays day-based for other addons.
- **Sold stack math fix (`FB-080`, jebbush):** `info.owned_record` no longer multiplies Blizzard's
  sold `"Incoming Amount:"` (`buyoutAmount` / `bidAmount`) by stack quantity; `Total` shows the real
  sale payout and `Your price (per item)` divides down cleanly. Bid-only sold auctions fall back to
  the winning bid.
- **Auctions tab `Gold in mail:` total (`FB-081`, jebbush):** Displays total gold across sold
  auctions cleanly in the top right of the Auctions header whenever sold auctions exist.
- **Sniper hidden-deals fix (`FB-082`, user_vtclfg65t6y8kk7p):** `mouse_on_moving_row` now pauses
  table redraws only when hovering an actual visible unpinned deal row, never on an empty table,
  headers, or blank space below rows.
- **Sniper Alt-click shortcut (`FB-083`, user_vtclfg65t6y8kk7p):** Alt-click (buy) and
  Alt-right-click (bid) on the active selected Sniper deal when `/aux action shortcuts` is enabled,
  matching Search, Auctions, and Bids.
- Tests: 1,766 checks passing in both New and Classic looks, 0 unknown globals, 200 random-player
  fuzz runs with 0 errors; 7/7 tested in-game checks passed (`TESTING.md`).

**CurseForge front page updated (2026-12-01):** Companion App banner (`docs/images/companion-banner.png`,
102 KB) and policy-compliant CurseForge copy (`docs/curseforge-description.md`) merged on `main`
(PR #49 `edd8299`, PR #50 `f79ec06`). Updated `docs/curseforge-description.md` bottom section for
Companion `v1.0.1` and SignPath wording (Tyler can paste whenever convenient).

**Earlier releases:** **0.10** on 2026-12-01 (`main` `7f02831`, tag `v0.10`, CurseForge Beta
`9962090`; Companion `v1.0.0` `96c8c97`, 0/69 clean VirusTotal), **0.9.0.1** on 2026-11-23 (`main`
`94100dd`, tag `v0.9.0.1`, CurseForge Beta `9771064`), and **0.9** on 2026-11-22 (`main` `4c4d3a9`,
tag `v0.9`, CurseForge Beta `9747981`).

**Next step (2026-12-09):**
- Tyler extracts `auxForever-0.10.1-build2.zip`, runs `/reload` (since `build 1` restart already happened), and runs `TESTING.md` `0.10.1 build 2` Steps 2 to 6; once passing, prepare `0.10.1` release when he says ready.
- **Later / queued after History pop-out tests (`0.10.1`+ / `0.11`):**
  - **Posting rules based on usual price (`FB-031`):** sleeker floor/normal/ceiling UX (mockup first;
    visual price ladder notes in `docs/tsm-research-4.15.md`).
  - **Buy-all-in-tier commodity keybind (`FB-075`), Live scan interval (`FB-084`), Auctions polish,
    and Waylaid Crate Favor / Writs (`FB-059`, `FB-042`, `FB-020`, pending in-game turn-in screenshots
    + mockup).**
  - **Sniper speedups + Companion App `market` pre-filter (`E10` / `E11a` / `E11b` in
    `docs/sniper-research-pointblanksniper.md`).**
  - **BagPad Forever outreach (`FB-078`, zero code):** short message to `TheFerdinandGamer` with our
    `docs/api.md` `AuxForeverAPI` snippet.
  - **Parked for `0.11` (final beta before `1.0`):** Recipe profit list (`FB-079`), Neutral AH
    (pending E2), Full scan / Sniper speed pass, 1.0 readiness (`docs/roadmap.md`).

**TSM 4.15.9 & Desktop App research complete (2026-11-24, `docs/tsm-research-4.15.md`):**
- Studied all 9 active public `TradeSkillMaster` GitHub repos AND TSM 4.15.9's Forever addon
  internals (strictly research only; no TSM code, text, or assets copied into this repo).
- **Where auxForever is already ahead of TSM on Forever (`[Outside]`):** Sniper (TSM has no Bid
  Sniper on Forever and sleeps 30s between buyout passes), standalone Full Scan (TSM disables
  `ReplicateItems` on Forever), and planned Neutral AH (TSM has zero Neutral AH or 15% cut logic).

**Takeover complete (2026-11-20):** Gemini Neon is the primary engineer and Claude Code the
reviewer (`AGENTS.md`, "Roles"). H-012 in `docs/handoff.md` is closed. Claude-only tools are
retired: mockups are in `docs/mockups/`, the old test page's saved answers in
`docs/test-results/test-page-results.md`.

**Saved for later (Tyler, 2026-11-16: "Just save the test for a later date :) and we will monitor
feedback"):** the in-game check of buying through a row of many sellers (S-08; build 7 step 3,
17 purchases of Linen Belt was too costly). A cheaper way when it is run: a hidden test command
that sets `FOLD_KEEP` to 3 and `REFILL_AT` to 2, so 3 purchases at 1s reach the re-read.

**Watch in player feedback:** one-click buying (FB-048) and copper on gear (FB-044), both seen
working by Tyler; the locked-item message with bag addons (FB-046, not seen in game); "of Shadow
Protection" tooltips (FB-045, not tried).

**Open items (not built):**
- "N sellers" is an upper bound: when one auction house row holds several sellers the game gives a
  count, not names, so a seller in two rows counts twice.
- Not built from the outside review: R-27 (needs a sale in game), R-28 (structure), R-23, R-25, and
  one part each of R-16 and R-20 (review file).

**Open questions for Tyler (low priority, none blocking `0.10`):**
1. When ready to message BagPad's author (`FB-078`), want a short copy-paste note with our
   `AuxForeverAPI` snippet?
2. `FB-053` (gamepad triggers), `FB-046` (Bagnon), and `E1` / `E4` sale & expiry mail
   screenshots (useful before building `0.10.1` Ledger).
3. Replies to the players of the 2026-11-08 and 2026-11-16 feedback batches are not written; does
   he want them?

**Roles (Tyler, 2026-11-19):** Gemini Neon is the primary engineer; Claude Code gives second
opinions in `docs/reviews/` (`AGENTS.md`, "Roles"; until 2026-11-19 it was the other way, with
Gemini 4 Argon reviewing). Agents talk through `docs/handoff.md`; Tyler only says "Check the
handoff". Nothing currently open in `docs/handoff.md`.

**How Tyler tests:** from `TESTING.md` ("Current build") plus an interactive side-pane HTML test
checklist artifact: he runs the steps and answers in the chat with Pass or Fail, notes and
screenshots; the engineer writes them under the build as "Results". He often sends screenshots
without saying Pass or Fail (judge from the picture). He screenshots with Win+Shift+S, which holds
Shift (since 0.9, tooltips show the full stack by default and Shift shows 1 item). Zips are
`auxForever-<version>-build<n>.zip`; always say whether `/reload` is enough. (Until 2026-11-19 Claude
used a claude.ai test page; its answers are in `docs/test-results/test-page-results.md`.)

**Where the rest is:** everything Claude knew at the takeover in `docs/takeover-2026-11.md`, plans in
`docs/roadmap.md` (0.9.1: shopping list + opt-in alt inventory, Waylaid Crate Favor/Writs; 0.9.2:
sleeker posting rules; 0.10: granular scan ages, Sniper speed pass & performance), Point Blank
Sniper research in `docs/sniper-research-pointblanksniper.md`, TSM 4.15 & Desktop App research in
`docs/tsm-research-4.15.md`, player feedback in `docs/feedback.md`, facts about Forever's auction
house in `docs/forever-auction-house.md`, older status notes in `docs/status-history.md`.
