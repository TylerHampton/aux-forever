# Status

Last updated 2026-12-29, Tyler's time (Claude Code is the primary engineer; active branch `claude/sharp-carson-esxduv`, which contains `claude/exciting-carson-wuiuaf` and `gemini/0.10.2`; **`0.10.2 build 5`** and **Companion `v1.0.4`** not yet tested in game).

Keep this file short: where things stand, the next step, open questions. When a version is
released, move its notes to `docs/status-history.md` (everything before 2026-11-20 and 0.9's
build-by-build log are there).

## Start here (next session)

**Current build: `0.10.2 build 5` (Claude Code, 2026-12-29), waiting for Tyler's test (30 steps on the test
page, build id `0-10-2-build-5`, same steps in `TESTING.md`; full game restart). He plans to release it
once it passes:**
- **New in build 5** (fresh-eyes review, `docs/reviews/2026-12-29-fresh-eyes-review.md`): the player's own
  auctions are not recorded as prices (F-02), Undercut says how many units are cheaper (F-05), Est. Profit
  counts only the units bought (F-06), the README and CurseForge texts no longer promise too much (F-04), a new
  in-addon README. 1,970 checks in both looks, 0 errors, lint clean; the new checks fail on build 4; 60 long
  random-player sessions clean.
- **To learn from step 4 (E14):** whether Forever names the sellers in a Full scan. If not, own auctions still
  count there and need another way out.
- **Next version, proposed theme "prices you can trust":** F-01 (Post follows one cheap unit; needs a mockup,
  since it changes a default), F-03 and the small-number rule of F-04. Tyler has not decided.
- At the release Tyler pastes the changed CurseForge text ("Prices" section) by hand.
- From build 4: **FB-099** (emresaglam's pull request #57, taken over as a commit of theirs): Post lists every
  item after a Full scan. 1,945 checks in both looks, 0 errors, lint clean; 100 long random-player sessions,
  60 of them with item data dropping in and out.
- Pull request #57 is still open on GitHub; close it with a thank-you when 0.10.2 is released (Tyler's word
  first). Issue #55 (FB-098) can be closed then too.
- **Pull request #56 (FB-100, Stats tab) is not in this build:** a new feature, and it also changes Est. Profit.
  Tyler, 2026-12-29: "Leave Stats out". Whether it joins a later version is open; two of its files are not
  reviewed yet. The pull request stays open.
- CurseForge comments after 2026-12-09 were not read (the site is blocked in the cloud session).

**In build 3 (2026-12-23) and kept since:**
- Everything in builds 1 and 2, which were never tested in game.
- **From the full code review (`docs/reviews/2026-12-22-full-code-review.md`), N-01 to N-06 and N-15 fixed:**
  a selection never moves to something the player did not pick (Search, Bids, Auctions); the Ledger
  matches a mail by units, price and character; the Filter Builder follows the search bar; the recipe
  line and the Shopping List count materials the same way; items sold for tokens have no vendor price.
  N-07 to N-14 and N-16 (small) wait for a later build.
- **Unknown to settle with this build's Mailbox steps:** whether Forever sends one purchase in several
  mails. If it does, the Ledger would count such a purchase twice (review, N-03).
- From build 2: **FB-098** (a mail is one purchase however many stacks it holds), the Rules panel keeps a
  typed price, a clicked FLOOR, NORMAL or CEILING row stays highlighted, the Live countdown ends at "0s".
- 1,938 checks in both looks, 0 errors, lint clean; the new checks fail on build 2. 36 long random-player
  sessions (250 steps, 12 of them in Classic) without a fault in the addon; one test that depended on the
  clock's second (R-08) was made steady.

**Blizzard's updates checked (2026-12-23; `docs/forever-auction-house.md`, section 11):** nothing in the live
builds up to 71619 touches the code aux relies on. To prepare before Blizzard's 1.60.2 goes live (it is on
the test realm now): the TOC's Interface number, a gamepad test (Blizzard's auction window gets its own
gamepad control under aux), and the Self-Found messages.

**New open items since 2026-12-12 (check first):**
- **GitHub Issue #46 (`NuCl34R`, 2026-11-23):** Open proposal for an embedded Post tab price history chart (`0.10.1` already shipped the floating History pop-out; ask Tyler how to reply/close or adopt).
- **Companion Dependabot PRs #5 to #8** on `TylerHampton/aux-forever-companion` (repo enforces `sha_pinning_required = true`). Hourly price publisher (`publish-prices.yml`) is healthy (latest checked: `2026-12-22T00:17:02Z`, `success`).

**Built & awaiting in-game testing (`0.10.2 build 1` on `gemini/0.10.2` `2d843cf`, CI run `48953625213`, `TESTING.md`; full game restart required for `tabs/post/rules.lua`):**
- **Opt-in Posting Rules (`FB-031`, `user_yt0k9lezehn1ukm993387`):** Compact **Rules** button + anchored `DIALOG` popover (`docs/mockups/posting-rules-2026-12-12.html`), **OFF by default** (zero extra table rows or warnings until enabled), `All items` vs `Trade Goods / Gear` split presets, Floor / Normal / Ceiling (% of Usual), `Warn & Skip` keeps **Post** clickable with a 1-click **Skip** banner, vendor break-even safety (`vendor_break_even` with 5% AH cut), inline ladder rows when active, `/aux post rules [on|off|reset]`.
- **Default Post quantity (`FB-095`, `sk0g6`):** `All` / `Stack` / `1` in Settings (`all` default) and `/aux post quantity`.
- **Buy-all-in-tier keybind (`FB-075`, `larilille`, `sk0g6`) & Selected row prefill (`FB-096`, `sk0g6`):** `AUXFOREVER_BUY_TIER` keybind buys cumulative units up through the selected price tier (respecting **Confirm before buying** and balance); `Row` option added to Settings > **Buying > Default quantity** (`/aux buy quantity row`).
- **Default Search sort (`FB-096`, `sk0g6`) & Live interval (`FB-084`, `user_vtclfg65t6y8kk7p`):** New **SEARCH** Settings section (`/aux search sort usual|buyout|name|ilvl|remember`, `/aux live interval 0.5|1|2`), plus column header click memory for `Remember last`.
- **Opt-in Auctionator API compatibility bridge (`FB-078`, `user_jl76jdehc3cd9mqn`, `sarrathsilentstrider`, `sk0g6`):** Off by default (`Settings > General > Auctionator API bridge`, `/aux auctionator bridge`); exposes `Auctionator.API.v1` backed by auxForever prices/vendor/DE/DB-update hooks when real Auctionator is not loaded. Never overwrites real Auctionator.
- **Auctions tab polish:** Flags `>= 20%` and `>= 1s` underpriced own auctions cleanly outside `Cancel undercut`, and requires `aux.show_popup` confirmation (`AUX_CANCEL_BID_CONFIRM`) before cancelling an auction that already has a bidder (`high_bidder`).
- **Docs & Settings layout:** Tightened Settings left column so all controls fit cleanly inside `536px` popup and `-554` Blizzard Options panel even with Theme reload pending; refreshed `docs/curseforge-description.md` & `docs/curseforge.md` for `0.10.1` + `0.10.2`.

**Built & CI-green (`auxForever Companion v1.0.4` on `TylerHampton/aux-forever-companion` `gemini/update-dialog-v1.0.4` `229a863`, CI run `48951054407`):**
- Bumped to `1.0.4`, added `Open GitHub Releases & Quit` accent button and Windows tray file lock explanation in the Update dialog; `11/11` Python tests and `21/21` .NET tests passed.

**Released (`auxForever v0.10.1` on 2026-12-09 on `main`, PR #54 `4aeca7e`, Release run `48482835583`, tag `v0.10.1`, CurseForge Beta file `10183123`):**
- **History Pop-Out (`FB-069`, `FB-074`, `FB-030`):** Built against approved Option A mockup (`docs/mockups/history-popout-2026-11-29.html`): `core/ledger.lua`, `gui/history_frame.lua`, `core/history.lua` (30-day storage, 14-day Usual math preserved, read-only `daily_series`), top-bar **History** button + `/aux history [item]`, opt-in **Your Avg Buy** tooltip line, instant AH buy/cancel + mailbox sale/buy/expired/cancelled capture, `/aux clear ledger` + `/aux memory detail`, `listing.lua` header row re-anchoring and cell padding, and opaque pop-out backdrop.
- **In-game and automated verification (2026-12-09, Tyler):** `6/6` passed in game (`build 1` Step 1 + `build 2` Steps 2 to 6); automated suite `1,832` checks in New & Classic + `60` fuzz runs, `luac` clean, `0` unknown globals. Requires a full game restart when upgrading from `0.10.0.2` or earlier.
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

**Next step (2026-12-21):**
- Tyler tests `0.10.2 build 4`; then release when he asks.
- After that: Companion `v1.0.4` (test and release), GitHub Issue #46 (`NuCl34R`, Post tab chart proposal), Companion Dependabot PRs #5 to #8 (`sha_pinning_required = true`).
- Deferred items remain `FB-093` (Sniper vendor item example awaited), `FB-059`/`FB-042`/`FB-020` (Waylaid Crate Favor/Writs awaiting in-game turn-in screenshots), and Sniper `E10`/`E11a`/`E11b` speedups.
- **Parked for `0.11` (final beta before `1.0`):** Recipe profit list (`FB-079`, `FB-094`), Neutral AH (pending E2), Full scan / Sniper speed pass, 1.0 readiness (`docs/roadmap.md`).

**TSM 4.15.9 & Desktop App research complete (2026-11-24, `docs/tsm-research-4.15.md`):**
- Studied all 9 active public `TradeSkillMaster` GitHub repos AND TSM 4.15.9's Forever addon
  internals (strictly research only; no TSM code, text, or assets copied into this repo).
- **Where auxForever is already ahead of TSM on Forever (`[Outside]`):** Sniper (TSM has no Bid
  Sniper on Forever and sleeps 30s between buyout passes), standalone Full Scan (TSM disables
  `ReplicateItems` on Forever), and planned Neutral AH (TSM has zero Neutral AH or 15% cut logic).

**Takeover history:** `2026-11-19` Claude to Gemini Neon (`docs/takeover-2026-11.md`, `H-012` closed); `2026-12-21` Gemini Neon back to Claude Code Opus 5.6 (`docs/takeover-2026-12.md`, `H-014` closed). Claude's claude.ai test page is in use again since 2026-12-21 (older answers in `docs/test-results/test-page-results.md`).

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

**Open questions for Tyler (low priority):**
1. After `0.10.2` is released: reply on GitHub Issue #55 (`katimi`) and close it?
2. GitHub Issue #46 (`NuCl34R`): close pointing to `0.10.1`'s floating History window, or accept an optional Post tab chart PR?
3. `FB-053` (gamepad triggers), `FB-046` (Bagnon), `E1` (sale delay/5% cut invoice screenshot), and `FB-068`/`FB-097` replies (plus the 2026-11-08 and 2026-11-16 feedback replies if still wanted).

**Roles (Tyler, 2026-12-21):** Claude Code (Opus 5.6) is the primary engineer; Gemini Neon gives second opinions in `docs/reviews/` (`AGENTS.md`, "Roles"). Agents talk through `docs/handoff.md`; Tyler only says "Check the handoff". Nothing is open in `docs/handoff.md`.

**How Tyler tests:** on Claude's test page (https://claude.ai/artifact/LUCZVgJV27irizAyKHTjhJ, back since 2026-12-21; how it works: `CLAUDE.md`), which holds the same steps as `TESTING.md` ("Current build"): he marks Pass or Fail with notes and screenshots there, or answers in the chat; the engineer writes them under the build as "Results". He often sends screenshots without saying Pass or Fail (judge from the picture). He screenshots with Win+Shift+S, which holds Shift (since 0.9, tooltips show the full stack by default and Shift shows 1 item). Zips are `auxForever-<version>-build<n>.zip`; always say whether `/reload` is enough.

**Where the rest is:** 2026-12-21 handover back to Opus 5.6 in `docs/takeover-2026-12.md`, 2026-11-19 handover background in `docs/takeover-2026-11.md`, plans in `docs/roadmap.md`, Point Blank Sniper research in `docs/sniper-research-pointblanksniper.md`, TSM 4.15 & Desktop App research in `docs/tsm-research-4.15.md`, player feedback in `docs/feedback.md`, facts about Forever's auction house in `docs/forever-auction-house.md`, older status notes in `docs/status-history.md`.
