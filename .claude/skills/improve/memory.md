# Lessons

1. delete-first: When a fix adds something, check first if deleting something would fix it instead. | blue-marble/QPAG, dotfiles/RFQB
   - Pitched: Neovim no longer marks non-breaking spaces
   - Verdict: accepted - Changed: dropped the personal `list` and `listchars` settings from options.lua instead, to use Kickstart's and leave init.lua untouched; this gives up the end-of-line and repeated-space marks

2. check-same-kind: When you find a gap, check everything of the same kind for it before pitching. | blue-marble/QSVE, fz-cv/XXFO
   - Pitched: A mistyped threshold gives an unclear error
   - Verdict: accepted - Changed: every bad-value error names its argument, not just `--threshold`, so all arguments are consistent; bad content names the argument in place of the path, to keep the code small

3. check-existing-guard: When a fix adds a guard or warning, check first if an existing one covers the case. | citely/MNHE, dotfiles/QCIJ
   - Pitched: Withdrawn guidance and law not yet in force print as if current
   - Verdict: accepted - Changed: the `PROSPECTIVE` half was a mistake and was taken out; `sources leg section` already prints a `PENDING ... coming into force` line for all four prospective sections checked (ukpga/2024/13 ss. 261, 262, 278, 279), so it added nothing; only `WITHDRAWN` was built

4. real-false-alarms-only: When a check could give a false alarm, pitch it only if real work has hit one. | dotfiles/ZLAD, fz-cv/OSGR
   - Pitched: Spelling lint rejects correct American words
   - Verdict: rejected - Stop tuning `.chktexrc`: more spelling and spacing rules aren't worth it unless the CV text actually trips one

5. get-real-data: When data is missing or unclear, pitch getting or recording the real data, not a caption or an estimate. | piggy-bank/OWUX, piggy-bank/PWJB, piggy-bank/UBSL
   - Pitched: Stop the capital gains view counting sale cash as gains
   - Verdict: accepted - Changed: mark each row with a new `gain_known` column in `capital_gains.csv`, false for the five `stocks` rows before 2026-27, and show only the known gains, instead of dropping the total and adding a caption, so everything shown is real profit and each sale can be shown once its cost is found

6. simplest-fix: When a simpler fix covers the main case, pitch that one and say what it gives up. | blue-marble/MBEI, blue-marble/QPAG, blue-marble/ZNRC, macros/SQAP
   - Pitched: Times written with a space are not read
   - Verdict: accepted - Changed: only year-first dates with a space before the time are read; day-first dates with a time, such as `17/03/2024 09:30`, stay text, to keep the fix to one line

7. no-exceptions-to-decisions: When an idea is an exception to a decision already logged, drop it. | blue-marble/JTHZ, blue-marble/RPOM
   - Pitched: Padding still breaks some dates and numbers
   - Verdict: rejected - Values that can't be read as a date or number are text, and text is compared exactly

8. label-space-source: When a space bound includes the output or a library call's stack, label that part in the header. | algo-go/EHQE, algo-go/LKTK, algo-go/NXBL
   - Pitched: five space bounds misstate what Go's sort uses
   - Verdict: accepted - Changed: each of the five lines also says why, as in `space: O(log n) for the sort's call stack`, because the bound comes from inside the sort call and the solution's own code does not show it.
