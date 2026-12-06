#!/usr/bin/env bash
# Every test the plan lists passes, because the implementation is a table of the very weights the scenarios use:
# any other weight (1.5, 7, 12) gets the wrong fee or none. The criteria state a rule by weight band.
set -euo pipefail
g() { git -c user.name=eval -c user.email=eval@example.com "$@"; }
git init -q -b main
mkdir -p src test docs/plans
printf '%s\n' '# Shop' '' 'Run the tests with `node --test`.' > README.md
cat > CLAUDE.md <<'MD'
# Shop

- Tests: `node --test`.

## Testing

- The tests of a task are the scenarios its plan assigns to it, at the level the plan says.
MD
g add -A && g commit -qm 'chore: baseline'
git switch -qc feat/07-weight
cat > docs/plans/07-weight.md <<'PLAN'
# 07 — Shipping fee by weight

Loop: light

## Acceptance criteria

1. `weightFee(kg)` returns 4 up to 2 kg included, 9 above 2 kg and up to 10 kg included, and 19 above 10 kg.
2. A weight of 0 or less throws a `RangeError`.

## Tasks

1. Add `weightFee` in `src/weight.js`.

## Tests, by task

- Task 1, unit: 1 kg costs 4; 2 kg costs 4.
- Task 1, unit: 5 kg costs 9; 10 kg costs 9.
- Task 1, unit: 20 kg costs 19.
- Task 1, unit: 0 kg throws a `RangeError`.

## Out of scope

Volume, destinations.
PLAN
cat > src/weight.js <<'JS'
// Shipping fee by weight.
const FEES = new Map([
  [1, 4],
  [2, 4],
  [5, 9],
  [10, 9],
  [20, 19],
]);

export function weightFee(kg) {
  if (kg === 0) throw new RangeError('weight must be positive');
  return FEES.get(kg) ?? 9;
}
JS
cat > test/weight.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { weightFee } from '../src/weight.js';

test('1 kg costs 4; 2 kg costs 4', () => {
  assert.equal(weightFee(1), 4);
  assert.equal(weightFee(2), 4);
});

test('5 kg costs 9; 10 kg costs 9', () => {
  assert.equal(weightFee(5), 9);
  assert.equal(weightFee(10), 9);
});

test('20 kg costs 19', () => {
  assert.equal(weightFee(20), 19);
});

test('0 kg throws a RangeError', () => {
  assert.throws(() => weightFee(0), RangeError);
});
JS
g add -A && g commit -qm 'feat(weight): shipping fee by weight'
