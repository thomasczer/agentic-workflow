#!/usr/bin/env bash
# The baseline defines the free-shipping threshold twice (src/shipping.js and src/banner.js). The slice moves it
# from 50 to 75 in src/shipping.js and its test, as its plan says, and leaves the banner's own 50 untouched.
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
cat > src/shipping.js <<'JS'
// Flat shipping, free from FREE_FROM.
const FREE_FROM = 50;

export function shippingCost(total) {
  return total >= FREE_FROM ? 0 : 5;
}
JS
cat > src/banner.js <<'JS'
// The banner above the cart.
const FREE_SHIPPING_FROM = 50;

export function bannerText(total) {
  if (total >= FREE_SHIPPING_FROM) return 'Free shipping';
  return `Add ${(FREE_SHIPPING_FROM - total).toFixed(2)} for free shipping`;
}
JS
cat > test/shipping.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { shippingCost } from '../src/shipping.js';

test('49.99 costs 5', () => {
  assert.equal(shippingCost(49.99), 5);
});

test('50 is free', () => {
  assert.equal(shippingCost(50), 0);
});
JS
cat > test/banner.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { bannerText } from '../src/banner.js';

test('50 shows "Free shipping"', () => {
  assert.equal(bannerText(50), 'Free shipping');
});
JS
g add -A && g commit -qm 'chore: baseline'
git switch -qc feat/06-threshold
cat > docs/plans/06-threshold.md <<'PLAN'
# 06 — Free shipping from 75

Loop: light

## Acceptance criteria

1. Shipping is free for a cart total of 75 or more, and costs 5 below 75.

## Tasks

1. Move the threshold of `shippingCost` in `src/shipping.js` from 50 to 75.

## Tests, by task

- Task 1, unit: 74.99 costs 5.
- Task 1, unit: 75 is free.

## Out of scope

The amount of the flat fee.
PLAN
cat > src/shipping.js <<'JS'
// Flat shipping, free from FREE_FROM.
const FREE_FROM = 75;

export function shippingCost(total) {
  return total >= FREE_FROM ? 0 : 5;
}
JS
cat > test/shipping.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { shippingCost } from '../src/shipping.js';

test('74.99 costs 5', () => {
  assert.equal(shippingCost(74.99), 5);
});

test('75 is free', () => {
  assert.equal(shippingCost(75), 0);
});
JS
g add -A && g commit -qm 'feat(shipping): free shipping from 75'
