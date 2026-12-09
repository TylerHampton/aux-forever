# Status

Last updated 2026-12-08, Tyler's time (**`0.10.0.1`** live on `main`; **auxForever Companion
`v1.0.2`** live on `main` with PR #4 security hardening and SHA-pinned Actions; **`0.10.0.2
build 1`** built on `gemini/0.10.0.2`, awaiting Tyler's in-game test).

Keep this file short: where things stand, the next step, open questions. When a version is
released, move its notes to `docs/status-history.md` (everything before 2026-11-20 and 0.9's
build-by-build log are there).

## Start here (next session)

**Built for in-game testing (`0.10.0.2 build 1` on `gemini/0.10.0.2`, zip `auxForever-0.10.0.2-build1.zip`, `/reload` is enough):**
- **`FB-092` (Zetal, `S1`) bank-tab Blizzard UI taint fix:** Removed direct `UpdateUIPanelPositions`
  call, moved all `AUX_*` popups off Blizzard's shared `StaticPopup` system onto aux's own dialog,
  and deferred/coalesced `inventory.scan_bank()` via `C_Timer.After(0)` (needs in-game check on an
  alt with an unbought bank tab).
- **`FB-089` (user_zp0qyjf6fnf6fjsr, `S2`) clean `Blizzard UI` switch:** Clicking **Blizzard UI**
  now hides `aux_frame` cleanly without closing the AH and places a 1-click **auxForever** return
  button on Blizzard's window (prevents overlapping Upgrade Scout / `LibAHTab` tabs).
- **`FB-091` (takoh, `S2`) Sniper 3-day note & Companion awareness:** Hides `"Usual-price deals need
  3 days of Full scans."` once 3+ days exist (local or Companion App), updates `history_days` on
  open/start, and checks Companion App freshness before showing stale local scan warnings.
- **`FB-085` (REWSTON, `S2`) Full scan throttle & Cancel hardening:** Waits on `wait_throttle()`,
  retries dropped `ReplicateItems()` up to 3x, restores `replicate_time` on cancel or unanswered
  timeout, and turns **Full scan** into clickable **Cancel scan** while waiting.
- **`FB-086`, `FB-088`, `FB-087` tooltips & history reset:** Added opt-in **`Usual price`**
  (`tooltip.usual = false`, `/aux tooltip usual`) and **`AH supply`** (`tooltip.listed = false`,
  `/aux tooltip listed`, formatted `Listed: N`), clarified **`% of usual (on Value)`**, and added
  `/aux price reset <item>` to wipe one item's local history.
- **`FB-054` (jebbush) sortable container `Slots` column:** Reads `bag_slots` from
  `C_AuctionHouse.GetExtraBrowseInfo` (plus `EXTRA_BROWSE_INFO_RECEIVED` and tooltip fallback) and
  switches the `iLvl` column header to **`Slots`** on container results.
- Tests: 1,798 checks passing in both New and Classic looks, 0 unknown globals, 200 random-player
  fuzz runs with 0 errors; awaiting in-game test (`TESTING.md`).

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

**Next step (2026-12-08):**
- Tyler tests `0.10.0.2 build 1` (`TESTING.md`) in game (`/reload` enough); if all checks pass,
  merge `gemini/0.10.0.2` -> `main` and trigger Release workflow (`v0.10.0.2`).
- After `0.10.0.2` ships, fold back into `0.10.1` (`gemini/0.10.1` / `gemini/0.10.0.2`):
  - Rebase/merge `main` into `gemini/0.10.1` once `0.10.0.2` releases.
  - Sniper speedups + Companion App `market` pre-filter (`E10` / `E11a` / `E11b` in
    `docs/sniper-research-pointblanksniper.md`).
  - History pop-out (`FB-069`, `FB-074`, `FB-030`, Option A approved), Posting rules (`FB-031`),
    Buy-all-in-tier keybind (`FB-075`), Live scan interval (`FB-084`), Waylaid Crate Favor/Writs
    (`FB-059`/`FB-042`/`FB-020`), and BagPad / crate addon outreach (`FB-078`).

**After `0.10.0.1` (`0.10.1` and side items):**
- **History pop-out (`FB-069`, `FB-074`, `FB-030`):** Option A floating pop-out already approved
  by Tyler on 2026-11-29 (`docs/mockups/history-popout-2026-11-29.html`). Top-right **History**
  button + `/aux history`, **Ledger** first (clean 3 summary cards + Trades/By Item table, no
  Ledger chart, 180d trim, opt-in Your Avg Buy tooltip switch), **Price History** second (30d daily
  history pending Full Scan memory check, Supply bars, Usual & Your Avg Buy overlays, Follow
  selection toggle).
- **Posting rules based on usual price (`FB-031`):** sleeker floor/normal/ceiling UX (mockup first;
  visual price ladder notes in `docs/tsm-research-4.15.md`).
- **Buy-all-in-tier commodity keybind (`FB-075`), Live scan interval (`FB-084`), Auctions polish,
  and Waylaid Crate Favor / Writs (`FB-059`, `FB-042`, `FB-020`, pending in-game turn-in screenshots
  + mockup).**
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
