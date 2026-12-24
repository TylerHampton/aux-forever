# Full code review

- Date: 2026-12-22. By: Claude Code, asked by Tyler ("do a pretty extensive review of the current
  code for gaps or oversights").
- Read: branch `claude/exciting-carson-wuiuaf`, commit `326775f` (0.10.2 build 2). Every Lua file of
  the addon.
- No addon code was changed by the review. N-01 to N-06 and N-15 were fixed in 0.10.2 build 3
  (2026-12-23, Tyler: "Make build 3"), each with tests that fail on build 2; answers under each finding.
  N-07 to N-14 and N-16 are not built yet.
- Severity: P1 can cost the player gold. P2 shows or records something wrong. P3 is small.
- "Proven" means it was replayed in the test harness and went wrong. "Read in the code" means it was
  not replayed. Nothing here was seen in the game.

| # | Severity | Finding | How sure |
| --- | --- | --- | --- |
| N-01 | P1 | Search: after a purchase the buy bar moves on to a different item | Proven |
| N-02 | P1 | Bids and Auctions: when the selected auction ends, another one is selected | Proven |
| N-03 | P2 | Ledger: one purchase recorded twice, another never | Proven |
| N-04 | P2 | Filter Builder: can show an older search and write it over the search bar | Proven |
| N-05 | P2 | Recipe line: materials priced as if the cheapest auction had enough | Proven |
| N-06 | P2 | Items a vendor sells for tokens count as free | Proven, one Unknown |
| N-07 | P3 | "Your Avg Buy" tooltip: a short stutter after each trade with a long Ledger | Measured |
| N-08 | P3 | Exact name and Item boxes: slow at each letter | Measured |
| N-09 | P3 | History search misses gear with endings | Proven |
| N-10 | P3 | "Owned" switch is per character, the tracking behind it is not | Proven |
| N-11 | P3 | Alts' auction and mail counts include things they no longer have, or never had | Read in the code |
| N-12 | P3 | aux's popups ignore Escape, and one stays after the auction house closes | Read in the code |
| N-13 | P3 | History window: two labels promise something else than the number | Read in the code |
| N-14 | P3 | Ledger: a mail taken just before closing the mailbox may be missed | Proven for one event order |
| N-15 | Tests | The harness shows no table rows, so N-01 and N-02 could not be caught | Proven |

## P1

### N-01: after a purchase the buy bar moves on to a different item
`gui/auction_listing.lua:1058` (`SetDatabase`). When the bought auction was the last one in its row,
the row leaves the table and whatever now stands in its place is selected. The buy bar loads it, and
Buy is lit again after a quarter of a second (`HOLD_SECONDS`).

Replayed with a Full search for "sword": Sword at 2g, Sword of Kings at 900g. Buy on the Sword, then a
second click half a second after the purchase: both were bought, the second for 900g. The button does
say "Buy for 900g" by then, so the promise "never more than shown" holds, but a habitual second click
buys something the player never picked. This may be part of FB-051 ("sometimes a purchase happens
twice"); that is a guess.

Fix: keep a selection after a purchase only while the same item at the same price is left. Otherwise
select nothing. The Sniper already works this way (H-010, finding 3).

Answer (build 3): fixed. `SetDatabase` no longer selects by row position. Kept: the same auction, the
next auction at the same price, and for a trade good the next price of the same item. The line that
says what was bought stays on the bar.

### N-02: when the selected auction ends, another one is selected
The same line, on the Bids and Auctions tabs. Both read their lists again at least every 10 seconds,
as new records.

- Bids: an auction with a 10s buyout selected, it ends, the next row (50g buyout) becomes selected by
  itself, and Buyout buys that one for 50g. On a gamepad, Y does the same.
- Auctions: the selected auction sells, the next row becomes selected, and Cancel cancels it. Its
  deposit is lost.

H-010 kept this on purpose, because these tabs have no other way to keep a selection over a refresh.
They do: every record has its auction ID.

Fix: find the selected auction again by its auction ID. When it is gone, select nothing.

Answer (build 3): fixed (`select_by_auction` on both tables). Found on the way: two bids that look alike
were one row, and which of the two it stood for could change at each refresh; they are two rows now.

## P2

### N-03: one purchase recorded twice, another never
`core/ledger.lua:343` (`consume_pending_buy`). A purchase made in aux is written down at once, and its
mail is then skipped. The match takes the best pending purchase of the same item even when neither the
quantity nor the price fits.

Replayed: 20 Linen Cloth for 20s bought in aux, 5 for 5s bought in Blizzard's window, the mail with 5
opened first. The Ledger ends with "20 for 20s" twice and no "5 for 5s". Pending purchases also carry
no character name, so an alt's mail can use up the main character's (read in the code).

Fix: match only when quantity and total agree, and for the same character. One Unknown first: whether
Forever ever sends one purchase in several mails. If it does, their parts must be added up.

Answer (build 3): fixed. The match needs the same units, total and character (a purchase waiting since
before build 3 has no character and matches on the other two). Still Unknown: one purchase in several
mails. If Forever does that, it would now be recorded twice; steps 21 to 23 of the build's test show it.

### N-04: the Filter Builder can show an older search
`tabs/search/filter.lua:409`. The builder skips reading the search bar when it holds the text the
builder wrote last. That note is not cleared when another search is loaded in between.

Replayed: build "percent/50", load "max-level/20", go back to "percent/50" (as the `<` button does).
The bar says percent/50, the builder still shows max-level/20, and the next edit in the builder writes
max-level/20 over the bar.

Fix: forget the last written text whenever the builder loads another one.

Answer (build 3): fixed.

### N-05: the recipe line prices materials as if the cheapest auction had enough
`tabs/search/recipe.lua:128` (`recipe_costs`), the line under a recipe search and in quick searches.

Replayed: 20 needed, 1 listed at 1s, the rest at 5s. The line says 20s; buying them costs 96s. With a
product that sells for 76s after the cut it shows a 56s profit where there is a 20s loss. The Shopping
List walks the listings and says 96s for the same search, so the two screens disagree.

Fix: use the Shopping List's way of adding up. The count of folded gear has to be added too.

Answer (build 3): fixed; the line and the Shopping List use one function (`material_ah_cost`). Not
added: the count of folded gear. It matters only for a craft that needs more than 20 of a piece of gear
at one price; both screens then estimate at the lowest price.

### N-06: items a vendor sells for tokens count as free
`core/cache.lua:111`. Blizzard's vendor list gives such an item a gold price of 0 and
`hasExtendedCost` (Code: `MerchantFrameDocumentation.lua`, branch forever). aux ignores the second and
stores "a vendor sells this for 0". Recipe cost, crates and the Shopping List then treat it as free.

Unknown: which vendors on Forever sell crafting materials this way.

Fix: skip items with an extended cost or a price of 0, and drop stored prices of 0.

Answer (build 3): fixed. An item that costs gold and tokens has no vendor price either.

## P3

- **N-07** `core/ledger.lua:395` (`ensure_cache`). Every trade makes the next tooltip unpack and sort the
  whole Ledger: 18 ms at 3,000 trades here, about one frame at 60 fps; the Ledger holds up to 10,000.
  Only with "Your Avg Buy" on (off by default) or the History window open. Fix: add the new trade to
  the list instead of building it anew.
- **N-08** `util/completion.lua:49`. 15 ms per letter with 25,000 known items. The search bar had the
  same fault and was fixed in 0.8.2.1; these two boxes were missed.
- **N-09** `core/history.lua:1134`. The search looks at the first 2,500 recorded items, in no fixed
  order. With 6,000 recorded, 19 of 30 names were not found. Plain items are found another way.
- **N-10** `frame.lua:570`. Turning "Owned" off on one character stops the tracking for all, while another
  character's switch still says on.
- **N-11** `core/inventory.lua:201` and `:253`. An alt's listings count as owned until that alt opens the
  auction house again, however old (the time is saved but never used). Items in a cash-on-delivery
  mail count as owned before they are paid for. With "Count alts" on, the Shopping List then says to
  buy too few.
- **N-12** `gamepad.lua:540` and `:953`. With mouse and keyboard, Escape closes aux and leaves the popup.
  The "already has a bid" question also stays when the auction house closes; Accept then does nothing.
- **N-13** `gui/history_frame.lua:1145`. "Usual (30d)" and "Usual (14d)" show the same number (the 14-day
  one). "Today's Market" can be a price from days ago.
- **N-14** `core/ledger.lua:932`. If the game confirms the mail after the mailbox closed, that trade is not
  recorded. Which comes first in the game is Unknown.
- **N-16** (added 2026-12-23, read in the code) `tabs/search/recipe.lua`, `saved_recipe`. A recipe search in
  Recent or Favorites keeps the materials it had when it was saved. Blizzard is reported to have cut
  the materials of many recipes around 2026-12-08, so an old entry can show the old cost, and its search
  still names the old materials. Alt-click on the recipe itself reads it anew. Fix: read the recipe
  again (its ID is saved) when the entry is run.

### N-15: why the tests did not catch N-01 and N-02
The stub tables have no height, so they show no rows, and "select the row in the same place" never
runs. The random player has the same blind spot. Give the tables rows in both, and let the random
player check that a selection never moves to another auction by itself.

Answer (build 3): done. The random player's tables have rows, and it fails when a refresh moves a
selection to another item, price or auction. On build 2's code it finds N-01 and N-02 by itself, within
its 6 short sessions.

## A decision, not a fault
Est. Profit in the Ledger: buy 1, gather 19, sell 20, and all 20 get the cost of the one bought. The
result is a guess either way.

## Looked at and found sound
Buy bar price guard, Confirm and the label check on click; posting, its confirm and time-outs; Posting
Rules maths; the Sniper's rounds and holding; cancelling and its time-out; search folding and
refill; Live mode; scan priority, throttle and Full scan failure; price keys and history; the
Auctionator bridge; crates; gamepad bindings and combat; the search language; the FB-098 fix.

## Runs
- 44 long random-player sessions of 250 steps: 22 as they are (11 per look) and 22 with table rows
  visible. 0 errors.
- The regular suite was not run again as a whole: no code changed since its last pass on this commit
  (1,906 checks in both looks, 0 errors).

## Not covered
Layout and anything only the game can show; the companion app; whether the P1 faults happen in the
game as they do here (the code path is the same, the timing is the fake auction house's).
