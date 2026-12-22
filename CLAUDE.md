# auxForever (Claude Code)

The shared guide for every AI agent on this project is AGENTS.md, loaded here:

@AGENTS.md

## Claude Code specifics

- **Your role since 2026-12-21 (Opus 5.6): the primary engineer.** Tyler handed primary
  engineering back from Gemini Neon to Claude Code (Opus 5.6) on 2026-12-21 (`AGENTS.md`, "Roles";
  the handover brief is `docs/takeover-2026-12.md`). You
  plan and build, own the active build branch (named in `docs/handoff.md`),
  make the zips, write each build's steps in `TESTING.md`, read Tyler's results, and run releases
  when he asks. Gemini Neon is now the reviewer (and previously held the role from 2026-11-19 to
  2026-12-21; see `docs/takeover-2026-11.md`). Also note the companion repository,
  `TylerHampton/aux-forever-companion`.
- **"Check the handoff"** from Tyler means: pull the active branch named in `docs/handoff.md` (it
  may differ from this session's branch), do the open notes addressed to Claude, and end the reply
  with the "Next:" line that file asks for.
- Before starting or reviewing: pull, read `docs/status.md` ("Start here"), `docs/handoff.md` and
  `git log`, and run the tests yourself (`AGENTS.md`, "Tests"). Every bug fix gets a test that
  fails without the fix, and every fact about Forever's auction house is labeled (Seen, Code,
  Outside, Unknown).
- **Test page per build (Tyler, 2026-12-21: "like you used to do"):** each build's steps go on the
  claude.ai test page (https://claude.ai/artifact/LUCZVgJV27irizAyKHTjhJ, private to Tyler). Update that same page: change `BUILD` (the new build's id, such as
  `0-10-2-build-2`), `AREAS` (the steps) and the intro in
  `docs/test-results/claude-test-page-template.html`, publish it over the live version, and save the
  file back here. `TESTING.md` keeps the same steps with the same numbers. Never reuse a build id or
  rename a step id once he has answers saved. When he says "done", read the page's database,
  collection `builds/<build id>/results` (status, note, screenshots per step id; he often leaves only
  a screenshot, so look at each one), and write the results in `TESTING.md`. Screenshots show other
  players' names: never put them in this repository. Older answers:
  `docs/test-results/test-page-results.md`. Mockup pages are copied to `docs/mockups/`.
- If Tyler asks you for a zip: name it after the version and build,
  `auxForever-<version>-build<n>.zip` (Tyler, 2026-10-08), with the `auxForever` folder at its top:
  `zip -qr <scratchpad>/auxForever-0.6-build2.zip auxForever -x '*.git*'`, then send it with the
  file-sending tool.
- In a cloud session, develop on the branch the session names; the active build branch is the one
  `docs/handoff.md` names.
