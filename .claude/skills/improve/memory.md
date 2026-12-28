# Lessons

1. When a fix adds something, check first if deleting something would fix it instead. | blue-marble/QPAG, dotfiles/RFQB
   - Pitched: Neovim no longer marks non-breaking spaces
   - Verdict: accepted - Changed: dropped the personal `list` and `listchars` settings from options.lua instead, to use Kickstart's and leave init.lua untouched; this gives up the end-of-line and repeated-space marks

2. When you find a gap, check everything of the same kind for it before pitching. | blue-marble/QSVE, fz-cv/XXFO
   - Pitched: A mistyped threshold gives an unclear error
   - Verdict: accepted - Changed: every bad-value error names its argument, not just `--threshold`, so all arguments are consistent; bad content names the argument in place of the path, to keep the code small

3. When a fix adds a guard or warning, check first if an existing one covers the case. | citely/MNHE, dotfiles/QCIJ
   - Pitched: Withdrawn guidance and law not yet in force print as if current
   - Verdict: accepted - Changed: the `PROSPECTIVE` half was a mistake and was taken out; `sources leg section` already prints a `PENDING ... coming into force` line for all four prospective sections checked (ukpga/2024/13 ss. 261, 262, 278, 279), so it added nothing; only `WITHDRAWN` was built

4. When a check could give a false alarm, pitch it only if real work has hit one. | dotfiles/ZLAD, fz-cv/OSGR
   - Pitched: Spelling lint rejects correct American words
   - Verdict: rejected - Stop tuning `.chktexrc`: more spelling and spacing rules aren't worth it unless the CV text actually trips one
