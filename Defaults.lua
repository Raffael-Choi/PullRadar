-- Built-in starting knowledge: pulls collected from real play, so new users start with a
-- good radius instead of a guess. They count half as much as your own pulls, so your own
-- play takes over quickly.
--
-- To update: play a while, run "/pr export", copy the line and run
--   python tools/import_defaults.py "PR1:..."
-- which rewrites the list below.

local _, ns = ...

ns.BUILTIN_WEIGHT = 0.5

-- { ld = level difference (mob minus you), d = distance in yards, lo, hi = its span }
ns.BUILTIN_SAMPLES = {
  -- BEGIN BUILT-IN SAMPLES
  { ld = -1, d = 10.7, lo = 9.9, hi = 11.7 },
  { ld = 2, d = 17.7, lo = 14.8, hi = 20.2 },
  { ld = 0, d = 8.6, lo = 7.1, hi = 10.0 },
  { ld = 2, d = 17.5, lo = 15.0, hi = 20.0 },
  { ld = -8, d = 5.6, lo = 4.7, hi = 6.9 },
  { ld = -5, d = 9.6, lo = 8.2, hi = 10.3 },
  { ld = -4, d = 4.3, lo = 3.8, hi = 4.7 },
  { ld = -2, d = 12.4, lo = 10.9, hi = 13.4 },
  { ld = -1, d = 12.3, lo = 11.0, hi = 13.8 },
  { ld = 0, d = 16.3, lo = 15.4, hi = 17.6 },
  { ld = 2, d = 14.5, lo = 13.4, hi = 15.3 },
  { ld = 3, d = 17.4, lo = 14.8, hi = 20.2 },
  { ld = 1, d = 16.1, lo = 15.3, hi = 16.8 },
  { ld = 1, d = 11.0, lo = 9.7, hi = 13.5 },
  { ld = -5, d = 17.0, lo = 14.7, hi = 20.0 },
  { ld = 1, d = 9.4, lo = 8.4, hi = 10.1 },
  { ld = -27, d = 5.8, lo = 4.7, hi = 6.9 },
  { ld = -7, d = 8.6, lo = 6.6, hi = 10.3 },
  { ld = -8, d = 3.5, lo = 1.4, hi = 5.1 },
  { ld = -8, d = 10.8, lo = 9.7, hi = 12.7 },
  { ld = -5, d = 3.8, lo = 2.0, hi = 5.2 },
  { ld = 0, d = 12.4, lo = 9.9, hi = 14.5 },
  { ld = -2, d = 7.2, lo = 5.1, hi = 9.2 },
  { ld = -8, d = 11.4, lo = 9.7, hi = 15.2 },
  -- END BUILT-IN SAMPLES
}
