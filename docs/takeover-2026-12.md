# Takeover brief: Gemini Neon to Claude Code (Opus 5.6) (2026-12-21)

On 2026-12-21, Tyler handed primary engineering back from Gemini Neon to Claude Code (Opus 5.6)
and moved Gemini Neon to the reviewer role (`AGENTS.md`, "Roles"). The previous 2026-11-19 handover
from Claude to Gemini Neon stays in `docs/takeover-2026-11.md` for background.

Read this brief in full, then `AGENTS.md`, `docs/status.md`, and `docs/handoff.md` (`H-014`).

## 1. Your first session, in order

1. Pull `gemini/0.10.2` on `TylerHampton/aux-forever` (holds `0.10.2 build 1` at `2d843cf` plus
   this handover commit; `main` holds released `0.10.1` at `4aeca7e`). Also note the second repo,
   `TylerHampton/aux-forever-companion`: branch `gemini/update-dialog-v1.0.4` (`229a863`) holds
   unreleased `v1.0.4`, while `main` holds released `v1.0.3` (`0adf2cb`).
2. Run the verification checks (`AGENTS.md`, "Tests"):
   - From `auxForever/`: `lua5.1 ../tests/load_test.lua` and `lua5.1 ../tests/load_test.lua classic`
     (expected: `checks: 1888`, `done, errors: 0` in both looks).
   - From repo root: `for f in $(find auxForever tests -name '*.lua'); do luac5.1 -p "$f"; done`
     (expected: exit 0, silent) and `lua5.1 tests/lint_globals.lua`
     (expected: `lint: 0 unknown names`).
3. Read, in this order: `AGENTS.md`, `docs/status.md` ("Start here"), this file, `TESTING.md`
   ("Current build: 0.10.2 build 1"), `docs/changelog.md` ("0.10.2"), `docs/feedback.md`
   (`FB-093` to `FB-098`), and `docs/forever-auction-house.md`.
4. Immediate priorities to discuss with Tyler:
   1. **Fix GitHub Issue #55 (`FB-098`, S1, reported 2026-12-15 by `katimi`):** Ledger records a
      multi-stack AH purchase mail once per stack removed, each time at the full purchase price.
      Exact root-cause pointer in `auxForever/core/ledger.lua`:
      - `snapshot_mail()` (lines 731-765) sums remaining attached slots into `attached_qty` and
        includes `qty` inside `fp = 'B|' .. tostring(subject or '') .. '|' .. tostring(total) .. '|' .. tostring(qty) .. '|' .. days_key` (line 757).
      - When one AH mail holds 3 stacks (60 -> 40 -> 20 as each attachment is looted via
        `TakeInboxItem` or `AutoLootMailItem`), `attached_qty` drops on each take while
        `GetInboxInvoiceInfo`'s `bid`/`buyout` (`total`) stays at the full 60s. That changes `fp`
        every time, bypassing `session_recorded[snap.fp]` (lines 813, 837) and missing
        `consume_pending_buy` qty matching on partial remainders, so the ledger records 60, 40, and
        20 each at 60s.
      - Also check line 800 (`E`/`C` expired/cancelled fingerprint includes `itemCount`), which
        likely shares the same multi-attachment hazard on multi-stack expired or cancelled mails.
      - Ask Tyler whether to ship the fix in `0.10.2 build 2` before releasing `0.10.2`, or cut a
        `0.10.1.1` hotfix first.
   2. **In-game testing and release of `0.10.2 build 1` (or `build 2` with #55 fixed) + Companion `v1.0.4`:**
      Both were built and pushed on 2026-12-12 with green CI (`aux-forever` run `48953625213`,
      `aux-forever-companion` run `48951054407`), and neither has been tested in game by Tyler yet.
      `TESTING.md` has the 5 steps for `0.10.2 build 1`. **Full game restart required** when
      updating to `0.10.2` because `auxForever/tabs/post/rules.lua` is a new file in the TOC.
   3. **Open GitHub Issue #46 (`NuCl34R`, 2026-11-23):** Proposal for an embedded Post tab price
      history chart with a mockup. Since `0.10.1` already shipped the floating History pop-out
      window (`gui/history_frame.lua`), ask Tyler whether to close Issue #46 pointing to `0.10.1`
      or accept a PR for an optional Post tab chart.
   4. **4 open Dependabot PRs (#5 to #8) on `aux-forever-companion`:** `checkout-7.0.1`,
      `setup-dotnet-6.1.0`, `upload-artifact-7.0.2`, and `attest-build-provenance-4.2.2`. Note
      `sha_pinning_required = true` is enabled on that repository, so any action bump must stay
      pinned to full commit SHAs.
   5. **Answer note `H-014`** in `docs/handoff.md` and end your reply to Tyler with the handoff
      line (`AGENTS.md`, "Workflow").

## 2. Everything built since the 2026-11-19 takeover (`0.8.2.2` to `0.10.2 build 1`)

| Version | Date | Repo / PR / Commit | CurseForge / CI | Highlights |
| --- | --- | --- | --- | --- |
| `0.8.2.2` | 2026-11-20 | `aux-forever` PR #43 | CF Beta `9718999` | Buying start-at-1 (`FB-050`), 0.25s post-buy rest (`FB-051`), optional Confirm before buying (`FB-049`), `/aux post bid on` (`FB-052`), faster Sniper/Live (`FB-055`), gamepad item compare (PR #41), Full scan polish (PR #37). |
| `0.9` | 2026-11-22 | `aux-forever` PR #44 | CF Beta `9747981` | Narrower Sniper Watch bar (`FB-055`), Options > AddOns settings + `/aux settings` (`FB-057`), `Bindings.xml` buy keybinds (`FB-063`), Auto Full scan (`FB-032`), full-stack tooltips default (`FB-058`), Professions cost toggle (`FB-061`), right-click bag to sell (`FB-062`), default buy qty 1/Stack (`FB-066`), green suffix tooltip search fix (`FB-064`), dungeon hardening (`FB-056`). |
| `0.9.0.1` | 2026-11-23 | `aux-forever` PR #45 | CF Beta `9771064` | Multi-item gear posting off-by-1 fix, 5s timeout, and bag sync (`FB-067`). |
| `0.10` | 2026-12-01 | `aux-forever` PR #48 (`7f02831`) | CF Beta `9962090` | Companion App hourly price integration (`AUX_COMPANION_DATA`), Crafting Shopping List sub-tab, opt-in Alt Inventory (`FB-023`, `FB-070`), `Region-Ruleset` SavedVariables & Forever surnames migration + 32-bit `%d` overflow guard (`FB-065`), recipe tooltip fix (`FB-076`), Blizzard UI 1% scale fix (`FB-073`), Apprentice Curiosities crate fix (`FB-072`), Auctions `Total` column (`FB-077`), keep partial Post qty (`FB-071`). |
| CF page | 2026-12-01 | `aux-forever` PR #49, #50 | n/a | Companion banner (`docs/images/companion-banner.png`) and policy-compliant CurseForge copy. |
| Companion `v1.0.0` | 2026-12-01 | `aux-forever-companion` PR #2 (`96c8c97`) | GitHub Release `v1.0.0` | System Tray (Hourly) default, opt-in Windows Task, PowerShell script, Sigstore attestation, `0/69` VirusTotal. |
| `0.10.0.1` | 2026-12-02 | `aux-forever` PR #51 (`308c965`) | CF Beta `9982589` | Granular scan-age timestamps (`<1m` to `>30d`) with 5-tier colors and persisted `#seen`, sold stack math fix (`FB-080`), `Gold in mail:` total (`FB-081`), Sniper empty-table hover fix (`FB-082`), Sniper Alt-click shortcut (`FB-083`). |
| Companion `v1.0.1` | 2026-12-02 | `aux-forever-companion` PR #3 (`3457ed9`) | GitHub Release `v1.0.1` | Opt-in Start minimized in tray with Windows (`HKCU\...\Run`, transparent prompt). |
| Companion `v1.0.2` | 2026-12-08 | `aux-forever-companion` PR #4 (`fd7c71f`) | GitHub Release `v1.0.2` | Security hardening for Windows app, publisher, and CI; `sha_pinning_required = true`. |
| `0.10.0.2` | 2026-12-09 | `aux-forever` PR #53 (`c6ed72d`) | CF Beta `10182276` | Bank tab taint fix (`FB-092`), clean `Blizzard UI` switch + gold `auxForever` return button (`FB-089`), Full scan throttle/retries/Cancel (`FB-085`), Sniper 3-day note (`FB-091`), opt-in `Usual price` (`FB-086`) and `AH supply` (`FB-088`) tooltip lines, `/aux price reset <item>` (`FB-087`), sortable container `Slots` column (`FB-054`). |
| Companion `v1.0.3` | 2026-12-09 | `aux-forever-companion` PR #9 (`0adf2cb`) | GitHub Release `v1.0.3` | Optional update badge via `app_version` in `data/index.json` (zero new network hosts). |
| `0.10.1` | 2026-12-09 | `aux-forever` PR #54 (`4aeca7e`) | CF Beta `10183123` | History pop-out window (`core/ledger.lua`, `gui/history_frame.lua`): Accounting Ledger (`FB-069`), 30-day Price History charts (`FB-074`, `FB-030`; 14-day Usual math preserved), opt-in `Your Avg Buy` tooltip, `/aux history [item]`, `/aux clear ledger`. |
| `0.10.2 build 1` | 2026-12-12 | `aux-forever` `gemini/0.10.2` (`2d843cf`) | CI run `48953625213` (unreleased) | Opt-in Posting Rules (`FB-031`, off by default, `tabs/post/rules.lua`), Default Post quantity (`FB-095`), `AUXFOREVER_BUY_TIER` keybind (`FB-075`) & Row buy prefill (`FB-096`), Default Search sort (`FB-096`), Live interval `0.5s`/`1s`/`2s` (`FB-084`), opt-in `Auctionator.API.v1` bridge (`FB-078`), Auctions `Underpriced` indicator + `AUX_CANCEL_BID_CONFIRM` popup. |
| Companion `v1.0.4` | 2026-12-12 | `aux-forever-companion` `gemini/update-dialog-v1.0.4` (`229a863`) | CI run `48951054407` (unreleased) | Update dialog adds **Open GitHub Releases & Quit** accent button and explains Windows tray file lock. |

### New addon and doc files added since 2026-11-19

- Addon files in `auxForever/`:
  - `Bindings.xml` (buying keybinds including `AUXFOREVER_BUY_TIER`)
  - `core/inventory.lua` (opt-in cross-character inventory tracking, off by default)
  - `core/ledger.lua` (Accounting Ledger capture and Smart Avg Buy; **Issue #55 / `FB-098` lives here**)
  - `gui/history_frame.lua` (floating **auxHistory** pop-out with Ledger + 30-day Price History chart)
  - `tabs/search/shopping.lua` (Crafting Shopping List 4th Search sub-tab)
  - `tabs/post/rules.lua` (opt-in Posting Rules, off by default)
- Research and mockup files in `docs/`:
  - `docs/sniper-research-pointblanksniper.md` (batch browse / early-stop ideas tied to `E10`/`E11a`/`E11b`)
  - `docs/tsm-research-4.15.md` (study of public TSM repos and TSM 4.15.9 Forever internals; research only)
  - `docs/mockups/history-popout-2026-11-29.html` (approved Option A History pop-out)
  - `docs/mockups/posting-rules-2026-12-12.html` (approved Option A Posting Rules popover)
  - `docs/images/companion-banner.png` (CurseForge front-page banner)

## 3. Second repository: `TylerHampton/aux-forever-companion`

- **Purpose:** Optional, free, MIT-licensed Windows `.NET Framework 4.8` (~102 KB) desktop utility + plain-text `scripts/update-prices.ps1` that downloads hourly numeric price JSON from the orphan `data` branch (`raw.githubusercontent.com`) and writes static `Interface\AddOns\auxForever_AppData\prices.lua` and `auxForever_AppData.toc`.
- **Hourly publisher health:** `.github/workflows/publish-prices.yml` runs cleanly every hour at `:17:02` (latest checked: `2026-12-22T00:17:02Z`, `success`).
- **Security rules to preserve:** Read-only HTTPS `GET` only (no redirects, no cookies, no uploads, no telemetry, no login), integer-only JSON validation, refuses paths inside `WTF` or `SavedVariables`, no silent auto-updater, Sigstore build provenance attestation + `SHA256SUMS.txt` + VirusTotal link, and `sha_pinning_required = true` on GitHub Actions. Authenticode signing is not enabled yet (README states SignPath requires broader public visibility before issuing a certificate).
- **Local tests:**
  - `python3 -m unittest discover -s publisher -v` (11 Python stdlib tests)
  - `dotnet run --project src/AuxForeverCompanion.Tests` (21 C# unit and security tests)
- **Branches / PRs:** `gemini/update-dialog-v1.0.4` (`229a863`) is ready to test and release (`v1.0.4`, CI run `48951054407`). Four open Dependabot PRs (#5 to #8) need SHA-pinned review before merging.

## 4. Key technical invariants and Forever facts learned since 2026-11-19

- **Blizzard UI inspection and taint guard (`AGENTS.md`, 2026-12-09, after `FB-092`):** Read the real Forever file in `Gethe/wow-ui-source` (`forever` branch) before touching Blizzard frames, globals, or event payloads. Never call `UpdateUIPanelPositions`, `StaticPopup_Show`, `StaticPopup_Hide`, or `ShowUIPanel` from addon code (use `aux.show_popup` / `aux.hide_popup`). Place child buttons on `PortraitFrameTemplate` frames above `NineSlice` (500) and `CloseButton` (510).
- **Forever `Region-Ruleset` SavedVariables & surnames (`FB-065`, `E12` `[Seen]` 2026-11-25):** `GetRealmName()` returns `""` on live Forever. Saved data is keyed by `Region-Ruleset` (`US-Normal`, etc.) using `GetCurrentRegionName()` / `C_CVar.GetCVar("Portal")` + `C_GameRules.IsGameRuleActive` (`HardcoreRuleset`, `PvPRuleset`, `RPRuleset`). Character keys include Forever surnames (`select(2, UnitName("player"))` and `CHARACTERNAME_SURNAME_SEPARATOR`). Still `[Unknown]`: whether `C_AuctionHouse` `owners` strings include the surname.
- **Windows 32-bit `%d` overflow guard:** `format('%d', n)` overflows signed 32-bit ints above `2^31 - 1` (~214,748g) on Windows WoW. `tests/load_test.lua` enforces this with `wow_format`; use `%.0f` for large copper totals.
- **Other new `[Seen]` Forever facts (`docs/forever-auction-house.md`):**
  - Deposit floor dropped from 1s to 1c (2026-11-20).
  - `Frame:CreateLine()`, `SetStartPoint()`, and `SetThickness()` are natively available (2026-12-09, Probe H1).
  - Expired auction mail returns `nil` from `GetInboxInvoiceInfo`, `0` money, and subjects matching `"Auction expired: <Item Name>"` with `" (N)"` for stacks (2026-12-09, Probe H2; settles `E4` mail format).
- **Settings panel height budget:** Left column controls in `auxForever/frame.lua` must fit inside both the `536px` popup and the `-554` Blizzard Options panel even when the Theme reload row is visible (`load_test.lua` checks this).
- **Fuzz harness runtime:** On 2026-12-12, `AUX_FUZZ_SEEDS=400 AUX_FUZZ_STEPS=250` (~563s+) hit the remote VM's ~600s per-command timeout; `AUX_FUZZ_SEEDS=400 AUX_FUZZ_STEPS=150` completed cleanly (`checks: 6046`, `done, errors: 0`, 1366 purchases, 751 posts, 284 cancels, 447 Sniper deals at the end).
- **CurseForge copy is synced:** `docs/curseforge-description.md` and `docs/curseforge.md` (below `---` except line 1 `[banner]`) are already updated for both `0.10.1` and `0.10.2`. Tyler pastes it manually after release.
- **Testing with Tyler:** Put single-action plain-word steps in `TESTING.md` ("Current build"). When in Antigravity, Gemini used `ask_question` in ~5-step batches; in Claude Code, use your preferred chat/form collection and save results under `TESTING.md` ("Results"). Claude's old claude.ai test page stays retired.

## 5. Everything open and roadmap (`0.10.2` -> `0.11` -> `1.0`)

- **Immediate (`0.10.2`):**
  - Fix `FB-098` (GitHub Issue #55, S1 multi-stack AH mail bug in `core/ledger.lua`).
  - Test and release `0.10.2` (full game restart required for `tabs/post/rules.lua`) and Companion `v1.0.4`.
  - Resolve or reply to GitHub Issue #46 (`NuCl34R`, Post tab chart proposal).
  - BagPad Forever (`TheFerdinandGamer`) outreach snippet using `AuxForeverAPI` was already given to Tyler on 2026-12-12 (also note `0.10.2` ships the opt-in `Auctionator.API.v1` bridge for BagPad / Waylaid Crate addons / DaylightUI users).
- **Deferred feedback:**
  - `FB-093` (Sniper wrong Vendor price reported by `xxkonanxxx`): waiting on an example item.
  - `FB-059` / `FB-042` / `FB-020` (Waylaid Crate Merchant's Favor and Craftsman's Writs): waiting on in-game turn-in screenshots + mockup.
  - `FB-090` (AHDB prices), `FB-053` (gamepad triggers LT/RT experiment), `FB-068` (Point Blank Sniper reply), `FB-097` (addon-channel sharing; Companion App already covers it).
- **Parked for `0.11` (final beta before `1.0`):**
  - Recipe profit list (`FB-079`, `FB-094` crafting cost/profit in tooltips for DaylightUI users).
  - Neutral AH support (pending `E2`).
  - Full scan / Sniper speed pass (`E10` `SearchForItemKeys` when throttle ready, `E11a`/`E11b` browse price sort and mid-browse queries).
  - `1.0` readiness pass (including S-08 row refill check, `E1` sale delay/5% cut invoice check, `E3` cancel cost, `E6` LIFO/FIFO at same price, `E7` replaced search, `E9` `SendSellSearchQuery` on suffixed gear, `E13` `C_EncodingUtil`).
- **GitHub branches (do not delete unless Tyler asks):**
  - `aux-forever`: `main` (`4aeca7e`, released `0.10.1`), `gemini/0.10.2` (active), plus older merged/history branches (`gemini/0.10.1`, `gemini/0.9.1`, `gemini/companion-integration`, `design`, `claude/confident-bohr-vctz8g`, `claude/fervent-planck-ry58jx`, `claude/magical-maxwell-eyud0b`).
  - `aux-forever-companion`: `main` (`0adf2cb`, released `v1.0.3`), `gemini/update-dialog-v1.0.4` (active), `data` (live hourly snapshots), plus older branches and 4 Dependabot branches (#5-#8).
