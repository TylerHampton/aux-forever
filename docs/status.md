# Status

Last updated 2026-12-01, Tyler's time (`0.9.0.1` hotfix for `FB-067` released on `main`,
2026-11-23; `gemini/0.10` active with **`0.10 build 3`** hardened and 400-seed fuzz clean;
companion app hardened on `TylerHampton/aux-forever-companion` branch `gemini/companion-v1.1`).

Keep this file short: where things stand, the next step, open questions. When a version is
released, move its notes to `docs/status-history.md` (everything before 2026-11-20 and 0.9's
build-by-build log are there).

## Start here (next session)

**Released:** **0.9.0.1** on 2026-11-23 on `main` (PR #45 squash-merged at `94100dd`, Release
workflow run `45156197742`: tag `v0.9.0.1`, GitHub pre-release, CurseForge Beta file `9771064`).
Hotfix for `FB-067` multi-item gear posting on the Post tab; tested in game by Tyler on 2026-11-23
(`TESTING.md`). Release notes: `docs/changelog.md` ("0.9.0.1").

**Earlier release:** **0.9** on 2026-11-22 on `main` (PR #44 squash-merged at `4c4d3a9`, tag
`v0.9`, GitHub pre-release, CurseForge Beta file `9747981`).

**Active branch:** `gemini/0.10` (promoted from `gemini/0.9.1` on 2026-11-30 per Tyler to mark the
Companion App milestone; `auxForever.toc` at `forever-0.10`).

**Companion App repo live & hardened (`TylerHampton/aux-forever-companion`, 2026-12-01):**
- Live publisher verified across all 36 active markets (US 12, EU 12, KR 6, TW 6) on the orphan
  `data` branch. Tyler configured an hourly external trigger (`cron-job.org` at `:17` past each
  hour calling `publish-prices.yml` `workflow_dispatch` with a least-privilege Fine-grained PAT);
  verified live with `204 No Content` and run `46808622506` succeeding in 2m 01s.
- Branch `gemini/companion-v1.1` hardened through `360c980` (Windows CI run `46809944684` green:
  0 warnings, 92.5 KB `auxForeverCompanion.exe`, SHA-256 `d12a7cfb...`, 7/7 Python + 12/12 C#
  tests; awaiting Tyler's quick check & merge to `main`):
  - Default run mode is **System Tray (Hourly)** (installs nothing in Windows, spawns zero
    `schtasks.exe` child processes on startup/toggle, adds **Quit App** button).
  - **Windows Task** moved to a 3rd opt-in card behind an explicit confirmation dialog explaining
    `auxForeverCompanion_Hourly` and 3 removal methods (1-click **Remove Windows Task** button,
    switching modes, Windows Task Scheduler, or `schtasks /Delete /F /TN auxForeverCompanion_Hourly`).
  - Hardening pass (`360c980`): single-instance GUI mutex + wake-up event (double-clicking while
    minimized in tray brings existing window to front), ETag market-switch tracking
    (`last_markets_key`), Win32 `HICON` `DestroyIcon` cleanup, atomic `File.Replace` `IOException`
    retry + `.tmp` cleanup, commodities fetch failure protection + `If-Modified-Since` probe in
    `fetch_prices.py`, and `-MaximumRedirection 0` + atomic write in `scripts/update-prices.ps1`.

**Built, pre-release hardened (`0.10 build 3`, 2026-12-01):**
`/reload` is enough if already on `0.10 build 1` or `build 2`; full game restart required only if
updating from `0.9` / `0.9.0.1` or installing `auxForever_AppData` for the first time.
- **Build 3 hardening pass (2026-12-01):**
  - Made `resolve_companion()` strictly O(1) zero-allocation on the hot path (1,000 lookups in
    Sniper/tooltips call `GetCurrentRegionName()` once instead of per item) and replaced regex
    parsing in `companion_entry()` with `strsub` + `tonumber`.
  - Guarded `day_of_time()`, `resolve_companion()` timestamps, and all `row[1..5]` companion fields
    against corrupt/out-of-range values so malformed data can never throw Lua errors.
  - Surfaced a clear wrong-market notice on login, in **Settings > General**, and in
    `/aux companion` when `auxForever_AppData` is installed for a different region or auction house.
  - Audited every `%d` format specifier across `auxForever/` and passed 400 random-player fuzz
    sessions (`400 runs, 1,991 purchases, 917 posts, 449 cancels, 499 Sniper deals, 0 errors`).
- **Build 2 fix (`aux-addon.lua` migration 32-bit overflow, seen by Tyler in build 1):** replaced
  `%d` with `%.0f` in `merge_history_line` so saved auction prices above 214,748g (32-bit `INT_MAX`,
  for example 9,999,999g = `99999992200` copper) no longer crash `ADDON_LOADED` on Windows WoW, and
  added a 32-bit `%d` overflow guard to `tests/load_test.lua`.
- **Companion App integration (optional, 2026-11-30):** auto-detects `auxForever_AppData\prices.lua`
  (`AUX_COMPANION_DATA`) matched to `Region-Ruleset` + Faction; blends hourly market and 14-day
  usual prices for plain items (`id:0`) while keeping random-suffix gear and newer in-game scans
  prioritized; replaces the login Full Scan tip and skips Auto Full scan when fresh (< 3 hours);
  keeps Full Scan available as a fallback; adds **Settings > General > Companion App prices** and
  `/aux companion [on|off]`.
- **Crafting Shopping List + opt-in Alt Inventory (`FB-023`, `FB-070`):** 4th Search sub-tab with
  Craft count stepper, Vendor vs. AH check, 1-click buy loop with auto-advance; opt-in per-character
  tracking (off by default) recording `bags, bank, AH, mail` (`OWNED_AUCTIONS_UPDATED`).
- **Parent realm / ruleset SavedVariables & Forever surnames fix (`FB-065`, marcus4555, S1):**
  Keys saved data by `Region-Ruleset` (`US-Normal`, `US-PvP`, `US-RP`, `US-RPPvP`, `US-Hardcore`)
  using `GetCurrentRegionName()` / `C_CVar.GetCVar("Portal")` + `C_GameRules.IsGameRuleActive`
  (E12 `[Seen]` 2026-11-25), supports Forever character surnames (`CHARACTERNAME_SURNAME_SEPARATOR`),
  and runs a safe one-time migration merging prior subrealm + blank-realm history days without
  touching other rulesets.
- **Recipe item tooltip fix (`FB-076`, reebs071, S2):** `tooltip_link` in `core/tooltip.lua`
  prefers `data.guid` before `data.hyperlink` and validates resolved links against `data.id` so
  recipe tooltips price the recipe item itself instead of the crafted item.
- **Blizzard UI full-scale off-screen parking (`FB-073`, user_dukecs8kvla8mj40 & marstech1, S2):**
  leaves `AuctionHouseFrame` at full scale and parks it off-screen (`x = -20000`) via
  `UpdateUIPanelPositions` and `SetPoint` hooks (zero per-frame `OnUpdate` cost), fixing warped
  tabs, UI skins (EllesmereUI), and TSM's AH tab.
- **Waylaid Crate tooltip fix (`FB-072`, sarrathsilentstrider, S3):** strips Forever named color
  tags (`|cnIQ1:`), stops early bag hovers from locking a Waylaid Crate to non-crate for the
  session, and falls back to rendered tooltip lines when `data.lines` omits the Use block.
- **Auctions tab `Total` column (`FB-077`, ThePurplePhoenixx):** sortable `Total` column
  (`qty x price per item`) right next to `Your price (per item)`.
- **Post tab partial quantity persistence (`FB-071`, user_xfnva6wai40ziruy):** keeps the player's
  typed partial quantity (clamped to remaining stock) after posting instead of resetting to Max.

**Next step (2026-12-01):**
- **All 15/15 `0.10` checks + hardened Companion App checks passed with 0 failures** (`TESTING.md`).
- Awaiting Tyler's final go-ahead to:
  1. Optionally add free GitHub Build Provenance Attestation (`actions/attest-build-provenance@v2`)
     to `aux-forever-companion/.github/workflows/release.yml`, merge `gemini/companion-v1.1` ->
     `main`, and run `v1.0.0` GitHub Release.
  2. Merge `gemini/0.10` -> `main` and run the `Release` workflow on `TylerHampton/aux-forever`
     (GitHub Release + CurseForge Beta upload).
  3. After release: run VirusTotal on the published `v1.0.0` `.exe`, apply to SignPath Foundation
     for free open-source Windows code signing, and create the front-page Companion App banner
     mockup for Tyler's approval.

**After `0.10` ships (`0.10.1` and side items):**
- **History pop-out (`FB-069`, `FB-074`, `FB-030`):** Option A floating pop-out already approved
  by Tyler on 2026-11-29 (`docs/mockups/history-popout-2026-11-29.html`). Top-right **History**
  button + `/aux history`, **Ledger** first (clean 3 summary cards + Trades/By Item table, no
  Ledger chart, 180d trim, opt-in Your Avg Buy tooltip switch), **Price History** second (30d daily
  history pending Full Scan memory check, Supply bars, Usual & Your Avg Buy overlays, Follow
  selection toggle).
- **Posting rules based on usual price (`FB-031`):** sleeker floor/normal/ceiling UX (mockup first;
  visual price ladder notes in `docs/tsm-research-4.15.md`).
- **Buy-all-in-tier commodity keybind (`FB-075`), Auctions polish, and Waylaid Crate Favor / Writs
  (`FB-059`, `FB-042`, `FB-020`, pending in-game turn-in screenshots + mockup).**
- **BagPad Forever outreach (`FB-078`, zero code):** short message to `TheFerdinandGamer` with our
  `docs/api.md` `AuxForeverAPI` snippet.
- **Parked for `0.11` (final beta before `1.0`):** Recipe profit list (`FB-079`), granular scan-age
  timestamps & cleaner tooltips, Neutral AH (pending E2), Full scan / Sniper speed pass, 1.0
  readiness (`docs/roadmap.md`).

**Tyler, when convenient:** paste `docs/curseforge-description.md` into the CurseForge project page
(or update it together with the `0.10` release).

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
2. `FB-054` (jebbush, "cannot sort by bag slots"), `FB-053` (gamepad triggers), `FB-046` (Bagnon),
   and `E1` / `E4` sale & expiry mail screenshots (useful before building `0.10.1` Ledger).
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
