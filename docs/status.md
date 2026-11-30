# Status

Last updated 2026-11-29, Tyler's time (`0.9.0.1` hotfix for `FB-067` released on `main`,
2026-11-23; `gemini/0.9.1` active with `0.9.0.1` merged in, Experiment E12 settled as Seen for
`FB-065`, 0.9.2 History pop-out mockup approved, and CurseForge feedback through `FB-079` logged).

Keep this file short: where things stand, the next step, open questions. When a version is
released, move its notes to `docs/status-history.md` (everything before 2026-11-20 and 0.9's
build-by-build log are there).

## Start here (next session)

**Released:** **0.9.0.1** on 2026-11-23 on `main` (PR #45 squash-merged at `94100dd`, Release
workflow run `45156197742`: tag `v0.9.0.1`, GitHub pre-release, CurseForge Beta file `9771064`).
Hotfix for `FB-067` multi-item gear posting on the Post tab; tested in game by Tyler on 2026-11-23
(`TESTING.md`). Release notes: `docs/changelog.md` ("0.9.0.1"). Updating from 0.9 only needs
**`/reload`** (no new files; updating from 0.8.2.2 or earlier needs a full game restart for 0.9's
`Bindings.xml`).

**Earlier release:** **0.9** on 2026-11-22 on `main` (PR #44 squash-merged at `4c4d3a9`, tag
`v0.9`, GitHub pre-release, CurseForge Beta file `9747981`).

**Active branch:** `gemini/0.9.1` (`main` merged in with `0.9.0.1`; `auxForever.toc` at
`forever-0.9.1`).

**Built, awaiting Tyler's in-game test (0.9.1 build 1, 2026-11-22, updated with 0.9.0.1 fix):**
- **Crafting Shopping List + opt-in Alt Inventory (`FB-023`, Kortan):** Approved Option A mockup
  (`docs/mockups/shopping-list-alt-inventory-2026-11-22.html`) built and verified with tests in
  both looks, 0 unknown globals, and 400 fuzz sessions. Requires a **full game restart**
  (`core/inventory.lua`, `tabs/search/shopping.lua` are new files). In-game steps are under
  "Current build: 0.9.1 build 1" in `TESTING.md`.

**Tyler, after the 0.9 release:** paste `docs/curseforge-description.md` into the CurseForge
project page when convenient (updated for 0.9's Options > AddOns panel, Narrower Sniper, keybinds,
and settings).

**Next up (waiting on Tyler's picks for the next dev session):**
1. **Urgent bug (`FB-065`, marcus4555, S1):** Root cause confirmed **`[Seen]`** (2026-11-25,
   Experiment **E12** settled in `docs/forever-auction-house.md`): `GetRealmName()` returns a blank
   string on live Forever, while `GetCurrentRegionName()`, `GetCVar("Portal")`, and
   `C_GameRules.IsGameRuleActive` (`HardcoreRuleset`, `PvPRuleset`, `RPRuleset`) all work cleanly,
   and `select(2, UnitName("player"))` returns Forever character surnames with a whitespace
   `CHARACTERNAME_SURNAME_SEPARATOR`. Ready to build; awaiting Tyler's call on shipping as a
   **0.9.0.2** hotfix vs **0.9.1 build 2**.
2. **Recipe tooltip pricing bug (`FB-076`, reebs071, S2, logged 2026-11-29):** hovering any recipe
   item shows the crafted item's Value/Vendor/Owned instead of the recipe itself because
   `tooltip_link` in `core/tooltip.lua` reads `data.hyperlink` (which Forever populates with the
   nested crafted item `[Outside]`) before `data.guid` and never validates against `data.id`.
   Ready to fix in `0.9.0.2` or `0.9.1 build 2`.
3. **Blizzard UI distortion / 1% scale conflict (`FB-073`, user_dukecs8kvla8mj40 & marstech1, S2,
   logged 2026-11-29):** clicking **Blizzard UI** shows a warped/overlapping window (and breaks UI
   skins like EllesmereUI and TSM's tab) because `set_blizzard_frame_shown` in `aux-addon.lua`
   shrinks `AuctionHouseFrame` to `0.01` scale while hidden. Ready to fix by keeping scale `1` and
   parking off-screen with panel hooks (no per-frame `OnUpdate`). Candidate for `0.9.0.2` or
   `0.9.1 build 2`.
4. **Waylaid Crate tooltip bug (`FB-072`, sarrathsilentstrider, S3, logged 2026-11-25):**
   `Waylaid Crate: Apprentice Curiosities` missing `"Cheapest fill price"` in bag and AH tooltips.
   Two `[Code]` causes found in `tabs/search/crate.lua`: `plain(text)` does not strip named color
   tags (`|cnIQ1:`, seen in Forever item data `[Outside]`), and `bundles_of[item_id]` can lock in
   `false` for the whole session after a bag hover before spell text loads. Ready to fix in
   `0.9.1 build 2` (or `0.9.0.2`).
5. **Small QoL additions awaiting Tyler's call (`0.9.1 build 2` candidates):**
   - **Auctions tab Total column (`FB-077`, ThePurplePhoenixx):** `record.buyout_price` already has
     `qty * unit_price`, and Auctions column widths only sum to `0.91`.
   - **Post tab partial quantity & single-item listing (`FB-071`, user_xfnva6wai40ziruy):** keep
     typed quantity after partial post instead of resetting to Max; optional `1` button.
   - **Buy-all-in-tier commodity keybind (`FB-075`, larilille):** small `Bindings.xml` +
     `gui/buy_bar.lua` addition.
6. **BagPad / Forever ecosystem API compatibility (`FB-078`, user_jl76jdehc3cd9mqn, logged
   2026-11-29):** BagPad Forever (30.5K downloads) reads `Auctionator.API.v1` instead of
   `GameTooltip` (`[Outside]`). Awaiting Tyler's call on `AuxForeverAPI` outreach to BagPad's
   author vs an opt-in `Auctionator.API.v1` compatibility shim when Auctionator isn't loaded.
7. **Recipe profit list window (`FB-079`, user_8x4058mi6z7xu8yp, logged 2026-11-29):** sortable
   list of crafting profits across known recipes (like AuctionMaster's Recipe Overview). Awaiting
   Tyler's scope call (`0.9.2` / `0.10` mockup vs keeping auxForever focused).
8. **Waylaid Crate Merchant's Favor & reward silver (`FB-059`, `FB-042`, `FB-043`) + Craftsman's
   Writs (`FB-020`):** web research (`[Outside]`, Forever guides) completed on 2026-11-22; awaiting
   Tyler's in-game confirmation (especially Artisan crate Favor/silver) before mocking up.

**TSM 4.15.9 & Desktop App research complete (2026-11-24, `docs/tsm-research-4.15.md`):**
- Studied all 9 active public `TradeSkillMaster` GitHub repos AND TSM 4.15.9's Forever addon
  internals (strictly research only; no TSM code, text, or assets copied into this repo).
- **Key Forever catches for the 0.9.1 / 0.9.2 chat:**
  - `FB-065`: TSM ignores `GetRealmName()` on Forever, derives ruleset from `C_GameRules`
    (`Hardcore`, `Roleplay PvP`, `Roleplay`, `PvP`, `Normal`) + `GetCVar("Portal")`, handles
    Forever character surnames via `select(2, UnitName("player"))` +
    `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR`, and had to merge
    RP/RP-PvP duplicates (`[Outside]`). Experiment **E12** confirmed all of these APIs **`[Seen]`**
    on 2026-11-25.
  - **Where auxForever is already ahead of TSM on Forever (`[Outside]`):** Sniper (TSM has no Bid
    Sniper on Forever and sleeps 30s between buyout passes), standalone Full Scan (TSM disables
    `ReplicateItems` on Forever), and planned Neutral AH (TSM has zero Neutral AH or 15% cut logic).
  - **Lite upgrades mapped to roadmap (`docs/roadmap.md`):** `0.9.1` follow-up (add alt AH count in
    `core/inventory.lua`); `0.9.2` (TSM 4.15-style Visual Post Ladder inside Post listings for
    `FB-031`, Lite Accounting Ledger with `SmartAvgBuy` + 33-day sale hints + 180-day auto-trim for
    `FB-069`, Auctions "Underpriced / repost higher" flag + bid guard); `0.10` (`SendSellSearchQuery`
    for gear pending **E9**, supply count in tooltips, threshold Buy confirm); post-1.0 (optional
    `auxForever_AppData` Desktop App via Blizzard Forever Game Data API + `C_EncodingUtil` pending
    **E13**).

**Planned for 0.9.2 (Tyler, 2026-11-23 and 2026-11-29):**
- **Posting rules based on usual price (`FB-031`, user_yt0k9lezehn1ukm993387):** held back from
  0.9.1 so we can design a sleeker UX for floor/normal/ceiling posting rules before building
  (mockup first; TSM 4.15 visual price ladder notes in `docs/tsm-research-4.15.md`).
- **History pop-out window: Ledger + 30-day Price History graphs (`FB-069`, `FB-074`, `FB-030`):**
  Option A floating pop-out approved by Tyler on 2026-11-29
  (`docs/mockups/history-popout-2026-11-29.html`). Top-right **History** button next to Settings
  gear + `/aux history`, always opens to **Ledger** first (clean 3 summary cards + Trades/By Item
  table, no Ledger chart; buys/sales + expired/cancelled counts per item; on by default with 180d
  trim; opt-in Your Avg Buy tooltip switch off by default), **Price History** second (30d daily
  history pending Full Scan memory check, Supply bars, Usual & Your Avg Buy overlays, Follow
  selection toggle).

**Planned for 0.10 (final beta):** granular scan-age timestamps & cleaner tooltip presentation
(Tyler, 2026-11-21), neutral auction house support (Tyler, 2026-11-23, pending E2), Full scan
speed/memory pass, Sniper speed pass (Point Blank Sniper research), and 1.0 readiness
(`docs/roadmap.md`).

**Takeover complete (2026-11-20):** Gemini Neon is the primary engineer and Claude Code the
reviewer (`AGENTS.md`, "Roles"). H-012 in `docs/handoff.md` is closed. Claude-only tools are
retired: mockups are in `docs/mockups/`, the old test page's saved answers in
`docs/test-results/test-page-results.md`.

**Saved for later (Tyler, 2026-11-16: "Just save the test for a later date :) and we will monitor
feedback"):** the in-game check of buying through a row of many sellers (S-08; build 7 step 3,
17 purchases of Linen Belt was too costly). A cheaper way when it is run: a hidden test command
that sets `FOLD_KEEP` to 3 and `REFILL_AT` to 2, so 3 purchases at 1s reach the re-read. If it
fails the worst case is the display (a row gone early, a count off by one until the next search),
not money: each purchase pays the real auction's own price.

**Watch in player feedback:** one-click buying (FB-048) and copper on gear (FB-044), both seen
working by Tyler; the locked-item message with bag addons (FB-046, not seen in game); "of Shadow
Protection" tooltips (FB-045, not tried).

**Open items (not built):**
- "N sellers" is an upper bound: when one auction house row holds several sellers the game gives a
  count, not names, so a seller in two rows counts twice (548 in Full, 438 in Live for the same
  550 Linen Belts in build 7's test). Since 0.8. A fix needs every seller's name, which the game
  may not give (not checked).
- FB-042, FB-043, FB-059: crate cost with Merchant's Favor and reward silver, and a list of every
  crate and writ; 0.9.1 with writs. Crates pay Favor and silver, writs reputation (Outside, guides).
- Not built from the outside review: R-27 (needs a sale in game), R-28 (structure), R-23, R-25, and
  one part each of R-16 and R-20 (review file).

**Open questions for Tyler:**
1. **Bug-fix hotfix vs `0.9.1 build 2`:** ship the four ready bug fixes (`FB-065` SavedVariables
   ruleset/surname key, `FB-076` recipe tooltip crafted-item bug, `FB-073` Blizzard UI 1% scale
   distortion, `FB-072` Waylaid Crate tooltip) as a fast **0.9.0.2** hotfix (`/reload` only) or
   fold them into **0.9.1 build 2**?
2. **2026-11-29 batch 2 (`FB-077`, `FB-078`, `FB-079`):** add the Auctions `Total` column
   (`FB-077`) in `0.9.1 build 2`; how to handle BagPad / third-party price API (`FB-078`: outreach
   for `AuxForeverAPI` vs opt-in `Auctionator.API.v1` bridge); and whether a sortable Recipe Profit
   list (`FB-079`) belongs in `0.9.2`/`0.10` or outside auxForever.
3. **`FB-071` & `FB-075`:** whether to keep typed partial quantity on the Post tab (and add a `1`
   button) for `FB-071`, and whether to build the `FB-075` "buy all in tier" keybind in `0.9.1
   build 2` or `0.9.2`.
4. **`FB-070` (CurseForge batch 2026-11-23):** credit `deep_structure` alongside `Kortan` on the
   Alt Inventory changelog line for `0.9.1`?
5. FB-054 (jebbush, "cannot sort by bag slots"): does he know which screen they meant? Likely the
   Post tab's bag list, sorted by name. FB-053: whether Forever's gamepad mode lets an addon use
   the triggers (an experiment before building). FB-052: a reply for joker2206 is in its entry.
6. FB-046: does he use Bagnon? FB-042 / FB-059: a screenshot of a Waylaid Crate's turn-in reward and
   a Craftsman's Writ tooltip.
7. R-27: one sale and a screenshot of its "Auction successful" mail (experiment E1) settles the 5%
   cut aux shows as fact; one auction left to expire (E4) settles "kept if the auction expires".
8. Replies to the players of the 2026-11-08 and 2026-11-16 feedback batches are not written; does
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
