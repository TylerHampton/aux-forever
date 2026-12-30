# Fresh-eyes review

- Date: 2026-12-29. By: Claude Code, asked by Tyler to look at the whole addon as if for the first
  time and say where we are doing things poorly.
- Read: branch `claude/sharp-carson-esxduv`, commit `b9ebb92` (0.10.2 build 4).
- The review changed no addon code. F-02, F-05, F-06 and the texts of F-04 were fixed in 0.10.2 build 5
  (2026-12-29, Tyler: "Make build 5"), with tests that fail on build 4; answers under each finding. The
  rest is not built.
- Severity: P1 can cost a player gold. P2 shows or records something wrong. P3 is small.
- "Proven" means it was replayed against the fake auction house (`tests/slow_server.lua`) and went
  wrong. "Read in the code" means it was not replayed. Nothing here was seen in the game.
- N-07 to N-14 and N-16 (`2026-12-22-full-code-review.md`) and the open R- findings
  (`2026-11-10-outside-review.md`) are still open and are not repeated.

**The short version:** the code around buying, scans and events is careful. The weak part is how aux
decides what something is worth. It trusts one listing too easily: the cheapest one, the only one,
or the player's own.

| # | Severity | Finding | How sure |
| --- | --- | --- | --- |
| F-01 | P1 | Post prices the whole stack from one cheap unit, with no warning | Proven |
| F-02 | P1 | aux counts the player's own listings as the market; with Posting Rules the price climbs by itself | Proven |
| F-03 | P1 | One overpriced listing becomes the usual price, and a normal price then shows as a big Sniper deal | Proven |
| F-04 | P2 | "One cheap auction cannot set the price" is not true with 40 or fewer units listed | Proven |
| F-05 | P2 | Auctions says "Undercut" for one cheaper unit and offers to cancel everything | Proven |
| F-06 | P2 | Ledger shows a loss on goods the player mostly gathered | Proven |
| F-07 | P3 | Picking another row while a purchase is on its way loses its message and leaves old counts | Proven |
| F-08 | P3 | Shopping List forgets what was bought when the auction house closes | Read in the code |
| F-09 | P3 | Small things, listed together | Read in the code |
| F-10 | Process | Too much is added between tests in the game | From the records |

## Findings

### F-01: Post prices the whole stack from one cheap unit (P1, proven)
- **Where:** `auto_pick_price` in `tabs/post/core.lua`.
- **What:** the price starts at the lowest listing, however few units it holds.
- **Replayed:** Rough Stone, usual price 1g, 1 unit listed at 10c and 500 at 1g. aux filled in 10c (9c in
  Undercut mode) with the note "Same as the lowest listing", and Post listed all 20 at 10c each. The
  vendor warning stayed hidden, because 10c is above the vendor price.
- **Why it matters:** a seller can lose nearly the whole value of a stack, and another player can cause it on
  purpose with one unit. The "% of usual" next to the price is the only sign.
- **Not affected:** with Posting Rules on, the floor (80% of usual) stops it. Rules are off by default.
- **Suggested:** for trade goods, when only a few units are below the real supply, start at the price
  where the supply begins and say so ("1 cheaper at 10c, 500 at 1g"). Clicking the cheap row still
  matches it. For gear, where each listing is one item, warn when the price is far below usual. This
  changes a default, so Tyler decides, from a mockup.

### F-02: aux learns prices from the player's own listings (P1 with Posting Rules, else P2, proven)
- **Where:** `history.record_view_of`, `process_price` and the Full scan in `core/scan.lua`. None
  leaves out the player's own auctions.
- **Replayed, one search:** an item with Value 10g, whose only listing is the player's own at 50g. After
  the search, Value is 50g.
- **Replayed, Posting Rules:** usual price 1g, nobody else selling, "Normal" at its default 120%,
  relisted every 2 days, one complete look a day. aux posted at 1.20g, then 1.44g, 1.73g, 2.07g and
  2.49g within 28 days. Nothing sold; aux was reading its own price back and adding 20%.
- **Why it matters:** the seller of an uncommon item prices themselves out of the market, and Value, recipe
  profit and the Sniper believe the number. Posting Rules are new in 0.10.2, so no player has this yet.
- **Suggested:** leave own auctions out when a price is recorded; if there is nothing else, record
  nothing. Search results say which auctions are the player's. Whether Forever's Full scan names the
  owner is **[Unknown]** and has to be checked first.

**Fixed in build 5 for searches.** Own auctions are not recorded; if nobody else sells the item, the last
price stays. In a Full scan it works only if Forever names the seller, which is **[Unknown]** until step 4
of the build 5 test (experiment E14). A row of gear at one price shared by the player and others still
counts all its units, at a price others ask too. Old recorded prices are not changed.

### F-03: one overpriced listing becomes the usual price (P1, proven)
- **Where:** `compute_value` in `core/history.lua`; `judge` and `rest_market` in `tabs/sniper/core.lua`.
- **What:** the usual price is what sellers ask. Nothing shows how many listings are behind it, although the
  number of units is saved for each day.
- **Replayed:** a sword whose only listing was 50g for four days. Someone lists one at 10g. The Sniper shows
  a deal at 20% of usual with 37.50g profit. The check against the rest of the market does not help,
  as it needs 3 units.
- **Why it matters:** the player spends 10g because of a price nobody ever paid.
- **Suggested:** keep the deal, and show how thin the evidence is ("usual from 1 listing a day"). A
  setting for the fewest listings is possible later.

### F-04: one cheap auction can set the day's price (P2, proven)
- **Where:** `market_price` in `core/history.lua`.
- **What:** it takes the middle of the cheapest 5% of units. Up to 40 units, that is simply the cheapest one.
- **Replayed:** 1 unit at 10c with 39 at 1g gives 10c. With 60 at 1g it gives 1g, but 3 at 10c with 60 at
  1g gives 10c again. Separately, an item with a usual price of 5g dropped to 1g after four days with one 1g
  listing seen a day.
- **Why it matters:** most gear has fewer than 40 listed. It may also be behind FB-087 ("stuck at 5% or
  10%"), which got a manual reset only; that link is a guess. The README and the CurseForge page tell
  players one cheap auction cannot do this.
- **Suggested:** a rule for small numbers (for example, skip a lowest price far below the next ones), and
  correct the two texts whatever is decided.

**Texts corrected in build 5** (README and both CurseForge texts; Tyler pastes the page text by hand at the
release). The rule itself is open.

### F-05: "Undercut" by one unit (P2, proven)
- **Where:** `check_prices` and `auction_status` in `tabs/auctions/core.lua`.
- **Replayed:** the player has 200 up at 1g, someone lists 1 at 99s 99c. The status is "Undercut" and Cancel
  undercut picks all 200.
- **Why it matters:** cancelling loses the deposit (Code), over one unit that will probably sell first.
- **Suggested:** show the amount: "Undercut by 1c (1 unit)". The player decides.

**Fixed in build 5:** "Undercut by 1c (1 unit)", and the line under the table says how many are cheaper.
What Cancel undercut picks is unchanged.

### F-06: the Ledger shows a loss on gathered goods (P2, proven)
- **Where:** the profit of a sale in `core/ledger.lua` (`basis = floor(avg * row.qty + .5)`).
- **Replayed:** bought 5 for 5g, sold 20 for 16g. aux shows Est. Profit -4g. It charges all 20 at the price
  paid for 5, though it already knows only 5 were bought (`matched`).
- **Suggested:** charge only the units bought, and say how many had no known cost. Pull request #56 also
  changes Est. Profit, so settle both together.

**Fixed in build 5, a little differently than suggested.** Profit is only for the units bought (here -1g for
the 5), and the row's hover says how many had no buying price. Charging 5 against the sale of all 20
(+11g) would give another answer when the same 20 are sold in two parts, since a sale without a known
cost shows no profit.

### F-07: a purchase loses its message (P3, proven)
- **Where:** `gui/buy_bar.lua`, choosing another row during `BUYING`.
- **Replayed:** the purchase went through, but there was no "Bought" message and the row still showed 40
  units, not 39. No gold is at risk: a later buy is still checked against the price shown.

### F-08: the Shopping List forgets purchases (P3, read in the code)
- **Where:** `aux.event.CLOSE` in `tabs/search/shopping.lua`.
- **What:** closing the auction house clears what was bought. Until the mail is opened, the list asks for
  those materials again, unless "Count alts" is on. A player who steps away and returns can buy twice.

### F-09: small things (P3, read in the code)
- Recipe and Shopping List profit assume every craft sells at the cheapest listing of the finished item.
- Disenchant value counts a material with no known price as 0 without saying so.
- The opt-in Auctionator bridge offers only part of Auctionator's functions. An addon that only checks
  whether Auctionator exists could then fail. Not compared with the real addon.
- `place_bid` treats any auction house error as its own purchase failing.
- The first-login item walk pauses by a fixed count, not by the clock (`aux.coro_slice`).
- Posting Rules defaults are written in three places, so they can drift apart.
- `auxForever/README.md` is still the Classic one ("Former Vanilla (1.12) addon") and ships to players, with
  a texture nothing uses (`WORLDSTATEFINALSCORE-HIGHLIGHT.BLP`).

**In build 5:** the in-addon README was replaced and the unused texture removed. The rest is open.

### F-10: how we work (process)
- **Too much per build.** 0.10.2 is on its fourth build and has 27 test steps; none of the four has been
  tested in the game. If something breaks, it will be hard to tell which change did it.
- **Fast releases.** 20 releases from 0.5 (2026-10-07) to 0.10.1 (2026-12-09), the last two on the same day.
  The fourth-number versions are repairs by definition.
- **The oldest money questions are still open.** E1 (the 5% cut) and E6 (does the newest listing at a price
  sell first?) decide "You get" and the default of matching the lowest price. Neither has been run.
- **The notes are heavy.** About 1 MB of documents, and a 39 KB guide read at the start of every session.
- **Suggested:** one theme per version, at most about 10 test steps, and E1 and E6 before more
  features that calculate profit.

## What is done well
- Buying never spends more than the price shown; this held in every replay and random session.
- aux does not call something "gone" or "lowest" after an incomplete scan.
- Tracking other characters is opt-in, and Blizzard's protected code is left alone.
- A real price change is followed at a sensible speed: after a price halved, the usual price followed
  on the 6th day.

## Not covered
- Read only in part or skimmed: `gui/core.lua`, `gui/history_frame.lua`, `gui/auction_listing.lua`, `frame.lua`,
  `core/slash.lua`, `tabs/search/frame.lua`, `tabs/post/frame.lua`, `tabs/auctions/frame.lua`,
  `tabs/sniper/frame.lua`.
- Not read: `gamepad.lua`, `gui/listing.lua`, the Filter Builder files, the Companion app.
- How the window looks and feels in the game.

## Suggested order
1. **0.10.2 build 5, before the in-game test:** F-02 and F-06, the false sentences of F-04, the unit count
   of F-05, the old README and texture. Small, and it saves testing twice.
2. **Next version, one theme, "prices you can trust":** F-01 (mockup first), F-03, the small-number rule of
   F-04.
3. **Later:** F-07, F-08, F-09.
