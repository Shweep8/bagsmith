# BagSmith's tests

They run outside the game against a mock WoW client (`mock.lua`), with Python 3 and `lupa`, from the repository root:

    pip install lupa
    python3 tools/run_tests.py                      # everything: the core suite and every set
    python3 tools/run_tests.py --quick              # every set but the core suite
    python3 tools/run_tests.py -j 1                 # one set at a time (the default runs one per CPU, longest first)
    python3 tools/run_tests.py some_set_tests.lua   # one or more sets, by file name or path

Each set runs in its own Lua runtime, so sets don't affect one another and can run at once. Mock results show the
code's behaviour, not the real game client's.

## Where things are

- `run.lua`: the core suite, the oldest and largest set.
- `features/`: sets for one feature (compact categories, icon corners, the Unusable Item Overlay, ...).
- `releases/<x.y>/`: the sets written for a release or one of its betas, such as
  `releases/1.9/core_1_9_4_beta2_tests.lua`.
- `audits/<x.y>/`: the probes the independent audits supplied or asked for, by the release they audited. Their file
  names are how the audit reports refer to them, so they keep them.
- `plugins/`: the plugin API, the example plugin and the retired Gamepad companion.
- `fixtures/`: other addons' folders the sets load, never run themselves: `BagSmith_Gamepad`, the Gamepad
  companion, retired in 2.5.0 (gamepad support is built into BagSmith), kept so the sets can still check BagSmith
  with it installed.
- `tools/`: probes and scripts that never run with the suite (see `tools/README.md`).
- At the top: `mock.lua`, the files the core suite and sets load (`look.lua`, `lifecycle.lua`, `invariants.lua`,
  `modern_check.lua`, `classic_check.lua`, `companion_loader.lua`), the look baselines and two saved-variables fixtures.
  `layout.lua` gives the mock a layout, the way the game has it: a frame's place is known only once it has been laid
  out at the frame's end (the mock alone has none). A set that tests a measure taken from where frames stand loads it.
  `truetime.lua` boots a session with a true clock (each timer at its time, a layout pass a frame) and can model the game
  losing a list's place: for what a window does over seconds.

## Adding a set

Put it in the folder it belongs to; the runner finds every `.lua` file in `features/`, `releases/`, `audits/` and
`plugins/` (there's no list to add it to). A set starts from a fresh runtime with `check(condition, message)` and
`require("mock")` ready; see any recent set in `releases/` for the usual start. A new helper goes at the top and into
`HELPERS` in `tools/run_tests.py`. The runner refuses to start if it finds a `.lua` file that's neither a set nor a
known helper, so nothing is skipped by being in the wrong place.

## Keep sets quick

A set is written to be quick from the start, so the whole suite stays fast enough to run on every change:

- Aim for under 30 seconds on its own. A set that needs longer is split by what it covers, so the runner can run the
  parts at once.
- Boot the addon once per setup and change settings live, rather than booting again for each case. Use the fewest
  items that show the behaviour, and step only the frames a check needs.
- Cover combinations with a sample (every value of every dimension, and the riskiest together), not every combination.
- The runner prints each set's time (`ok (12s)`). It also keeps each set's last time in `tests/.timings` (not in git)
  and starts the longest first.
