# Source: GitHub Issue #55 (katimi, 2026-12-15)

- URL: https://github.com/TylerHampton/aux-forever/issues/55
- Author: katimi (GitHub username; in-game name unknown)
- Created: 2026-12-15 (UTC `2026-12-15T11:49:56Z`)
- Title: Ledger records incorrectly when AH mail contains multiple stacks

## Message (verbatim)

When buying more than one stack from the AH the ledger records the purchase every time a stack is removed (for the full price of the entire purchase every time).

Example:
I buy 60 feathers (3 stacks) for 60s. I will get the ledger entries:
20 feathers for 60s (3s ea)
40 feathers for 60s (1s 50c ea)
60 feathers for 60s (1s ea)

It thinks I spent 1g 80s, when I only spent 60s, and gives me a avgbuy of 1s 50c when it should be 1s
