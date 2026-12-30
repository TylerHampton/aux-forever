# Source: GitHub pull requests #56 and #57 (emresaglam, 2026-12-26)

- URLs: https://github.com/TylerHampton/aux-forever/pull/56 and
  https://github.com/TylerHampton/aux-forever/pull/57
- Author: emresaglam (GitHub username; in-game name unknown)

## Pull request #57: "Post page bug fix and improvement. Missing items after Full Scan of the AH fixed." (verbatim)

After a Full scan, Post could show only some of the items in my bags until I switched tabs and came back. It skipped items the game was still loading and never checked again.

Now Post asks for the missing data and adds those items when it arrives.

The new test fails without the fix, and all checks pass in both looks. It fixed the problem for me in game on 0.10.1; on 0.10.2 build 3 I've only run the test harness.

Independent of #56.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Pull request #56: "Add a Stats tab to the History window and /aux stats" (verbatim)

Hi Tyler, thanks for continuing the work on auxForever! I wanted to see what I actually earn and which items bring it in, so I built this with Claude Code. If it isn't a fit, or you'd rather bring it into your own branch or change it, that's fine. I know you like a mockup before visual changes, so please treat the screenshot as one.

![The Stats tab](https://raw.githubusercontent.com/emresaglam/aux-forever/pr-images/stats-tab.png)

## What it adds

- A Stats tab next to Ledger and Price History, also opened with `/aux stats` anywhere.
- Gold earned and spent, with a weekly or daily chart and an optional running total.
- Items ranked by gold earned, gold earned per unit, or units sold. Clicking one opens its Price History.
- A Characters view, a character filter, and 7d / 30d / 90d / All.

It uses the trades the Ledger already records and has no OnUpdate handler.

## Changes outside the new tab

- The Ledger now saves posts (with their deposit), expiries and cancels with their date, up to 10,000 for 180 days. Nothing shows them yet.
- **Est. Profit changes:** it now counts only units with a recorded purchase. Before, selling 20 after buying 1 gave all 20 the cost of that one.
- The shared list's scroll thumb was fixed at 150px and hung out below short lists. It now fits.

## Testing

- 2,001 checks in both looks, 0 errors, lint clean. New tests are in `tests/stats_test.lua`.
- I use the tab in game on 0.10.1. This version, combined with 0.10.2 build 3, has only run in the test harness.

## To try it in game

Full restart, two new files.

1. Type `/aux stats` away from the auction house. The History window opens on Stats.
2. Take gold from a sale out of the mailbox. Earned goes up and the item is in the list.
3. Try each range, Weekly / Daily, Rank by and Characters.
4. Click an item. Its Price History opens.

I left `TESTING.md` and `docs/status.md` alone, since they track your current build.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
