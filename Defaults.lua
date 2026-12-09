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
  { ld = -9, d = 4.5, lo = 2.8, hi = 5.3 },
  { ld = -10, d = 6.5, lo = 5.6, hi = 8.1 },
  { ld = -9, d = 6.7, lo = 5.4, hi = 8.2 },
  { ld = -6, d = 5.5, lo = 4.7, hi = 6.9 },
  { ld = -6, d = 6.7, lo = 4.8, hi = 7.8 },
  { ld = -2, d = 9.6, lo = 9.2, hi = 10.3 },
  { ld = -6, d = 7.4, lo = 5.1, hi = 9.7 },
  { ld = -3, d = 10.2, lo = 9.7, hi = 11.0 },
  { ld = -3, d = 14.7, lo = 13.4, hi = 15.3 },
  { ld = -9, d = 4.9, lo = 4.7, hi = 5.2 },
  { ld = -4, d = 9.1, lo = 7.3, hi = 10.0 },
  { ld = 0, d = 18.1, lo = 14.7, hi = 20.2 },
  { ld = 0, d = 14.1, lo = 12.2, hi = 15.3 },
  { ld = -1, d = 10.7, lo = 9.7, hi = 13.5 },
  { ld = -1, d = 13.5, lo = 12.4, hi = 15.0 },
  { ld = -2, d = 12.9, lo = 10.9, hi = 14.6 },
  { ld = -2, d = 11.2, lo = 9.7, hi = 13.4 },
  { ld = 0, d = 12.4, lo = 10.3, hi = 13.4 },
  { ld = -1, d = 12.1, lo = 9.8, hi = 15.2 },
  { ld = -1, d = 13.4, lo = 10.0, hi = 15.3 },
  { ld = -2, d = 7.6, lo = 5.3, hi = 8.8 },
  { ld = 0, d = 11.8, lo = 9.7, hi = 14.7 },
  { ld = 0, d = 12.8, lo = 10.9, hi = 14.8 },
  { ld = 2, d = 8.3, lo = 7.5, hi = 9.2 },
  { ld = 2, d = 4.8, lo = 3.3, hi = 5.3 },
  { ld = -2, d = 9.7, lo = 9.0, hi = 10.2 },
  { ld = -1, d = 12.6, lo = 9.8, hi = 14.6 },
  { ld = -4, d = 8.1, lo = 6.8, hi = 9.7 },
  { ld = -5, d = 9.3, lo = 7.5, hi = 10.2 },
  { ld = -3, d = 7.2, lo = 5.7, hi = 8.3 },
  { ld = -4, d = 10.4, lo = 9.7, hi = 11.4 },
  { ld = -4, d = 7.5, lo = 5.0, hi = 10.0 },
  { ld = -3, d = 12.0, lo = 9.7, hi = 15.0 },
  { ld = -1, d = 6.8, lo = 4.7, hi = 10.2 },
  { ld = -2, d = 18.4, lo = 17.2, hi = 20.2 },
  { ld = -1, d = 17.2, lo = 15.6, hi = 18.5 },
  { ld = 0, d = 14.0, lo = 12.7, hi = 14.9 },
  { ld = -1, d = 11.0, lo = 9.7, hi = 14.0 },
  { ld = -1, d = 11.7, lo = 9.7, hi = 13.1 },
  { ld = -4, d = 12.6, lo = 9.8, hi = 15.2 },
  { ld = -2, d = 11.1, lo = 9.8, hi = 12.1 },
  { ld = -3, d = 6.3, lo = 4.7, hi = 8.1 },
  { ld = 1, d = 6.9, lo = 5.1, hi = 8.3 },
  { ld = 0, d = 3.4, lo = 1.6, hi = 5.1 },
  -- END BUILT-IN SAMPLES
}
