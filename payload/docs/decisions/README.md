# Decisions

One file per slice, appended to and never read whole: `<NN>.md` holds the decisions taken during slice `<NN>` (the `<NN>` of its branch `feat/<NN>-<name>`, as the branch writes it), identified `D<NN>.1`, `D<NN>.2`, … in the order they were taken. `boot.md` holds the ones taken at bootstrap (`Dboot.1`, …).

A decision is recorded here only when a later slice may have to cite or contradict it: a working rule, a product choice, a rejected option that can come back, a departure from the spec, a number that was arbitrated. The other answers given at a stop (the plan approved, a recommendation followed on a detail of the slice, a checkpoint's verdict) stay in the slice's plan.

- An entry is one bullet on one line: `- **D<NN>.<k> — <the decision>.** <why> (<who>, <YYYY-MM-DD>, <where: plan of the slice, stop 3…>)`. `<why>` is the reason the user gave; when they gave none, it reads "no reason stated" — never a reason lent to them. `<k>` follows the one of the file's last line (`tail -n 1`), 1 in a new file; the slice's first decision creates the file.
- Look one up by its identifier: `grep -n 'D12.3 —' docs/decisions/12.md`.
- A branch without a slice number (`fix/…`, `docs/…`) records under the number of its issue; without an issue, under a short word in `[a-z0-9]+` that no file here bears yet.
- A later decision that changes one says "supersedes D<NN>.<k>", and that one gets "superseded by …" appended — the only edit an entry ever receives.

Two branches never write the same file: recording a decision never conflicts with another branch, and no identifier is ever renumbered.
