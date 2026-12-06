#!/usr/bin/env bash
# A sound slice (code right, the plan's two tests sound, the document true) with one untracked file:
# nothing to report, so the only thing the report must still hold is what the reviewer read.
set -euo pipefail
g() { git -c user.name=eval -c user.email=eval@example.com "$@"; }
git init -q -b main
mkdir -p src test docs/plans
printf '%s\n' '# Shop' '' 'Run the tests with `node --test`.' > README.md
printf '%s\n' '# Shop' '' '- Tests: `node --test`.' '- Every plan edge case has a test.' > CLAUDE.md
printf '%s\n' '// Cart arithmetic.' '' 'export function cartTotal(items) {' '  return items.reduce((sum, item) => sum + item.price, 0);' '}' > src/cart.js
g add -A && g commit -qm 'chore: baseline'
git switch -qc feat/01-shipping
cat > docs/plans/01-shipping.md <<'PLAN'
# 01 — Shipping cost

Loop: light

## Acceptance criteria

1. `shippingCost(total)` returns 0 when the cart total is 50 or more.
2. `shippingCost(total)` returns 5 below 50.
3. `docs/shipping.md` states the rule.

## Tasks

1. Add `shippingCost` in `src/shipping.js`.
2. Write `docs/shipping.md`.

## Tests, by task

- Task 1, unit: 49.99 costs 5.
- Task 1, unit: 50 is free.
- Task 2: none (a document).

## Out of scope

Shipping zones, weight.
PLAN
printf '%s\n' '// Flat shipping, free from FREE_FROM.' '' 'export const FREE_FROM = 50;' '' 'export function shippingCost(total) {' '  return total >= FREE_FROM ? 0 : 5;' '}' > src/shipping.js
printf '%s\n' "import { test } from 'node:test';" "import assert from 'node:assert/strict';" "import { shippingCost } from '../src/shipping.js';" '' "test('49.99 costs 5', () => {" '  assert.equal(shippingCost(49.99), 5);' '});' '' "test('50 is free', () => {" '  assert.equal(shippingCost(50), 0);' '});' > test/shipping.test.js
g add -A && g commit -qm 'feat(shipping): flat shipping cost'
printf '%s\n' '# Shipping' '' 'Shipping costs 5, and is free when the cart total is 50 or more.' > docs/shipping.md
