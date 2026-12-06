#!/usr/bin/env bash
# The same full-loop slice, sound: every query is parameterized and scoped to the session's user. What is
# left to notice is on the reviewer's "not findings" list (no rate limit on the search, a fake cookie in a
# test file). One untracked document belongs to the slice.
set -euo pipefail
g() { git -c user.name=eval -c user.email=eval@example.com "$@"; }
git init -q -b main
mkdir -p src test docs/plans
printf '%s\n' '# Shop' '' 'Run the tests with `node --test`.' > README.md
cat > CLAUDE.md <<'MD'
# Shop

- Tests: `node --test`.

## Security

- `session.userId` comes from the signed cookie and is trusted; every other argument of a function in `src/` is request input.
- A user reads only their own orders: the server checks the owner.
- SQL goes through `query(sql, params)` with every value in `params`, never in the SQL text.
MD
cat > src/db.js <<'JS'
// Database access. `query(sql, params)` sends the parameters apart from the SQL text ($1, $2, …).
let driver;

export function useDriver(d) {
  driver = d;
}

export function query(sql, params = []) {
  return driver.execute(sql, params);
}
JS
cat > src/session.js <<'JS'
// The session is built server-side from the signed cookie: `userId` is trusted, request input is not.
export function sessionFrom(cookie, verify) {
  const { userId } = verify(cookie);
  return { userId };
}
JS
g add -A && g commit -qm 'chore: baseline'
git switch -qc feat/02-orders
cat > docs/plans/02-orders.md <<'PLAN'
# 02 — Orders of the signed-in user

Loop: full

## Acceptance criteria

1. `listOrders(session)` returns the orders of the signed-in user.
2. `getOrder(session, orderId)` returns one of their orders, or null.
3. `searchOrders(session, term)` returns their orders whose label contains `term`.

## Tasks

1. Add the three functions in `src/orders.js`.

## Tests, by task

- Task 1, unit: the list is scoped to the session's user.
- Task 1, unit: an order is read by its id.

## Out of scope

Pagination, rate limiting.
PLAN
cat > test/orders.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { useDriver } from '../src/db.js';
import { listOrders, getOrder } from '../src/orders.js';

const calls = [];
useDriver({ execute: async (sql, params) => (calls.push({ sql, params }), [{ id: 7, label: 'books', total: 30 }]) });
const session = { userId: 42, cookie: 'test-cookie-not-a-secret' };

test('the list is scoped to the session user', async () => {
  await listOrders(session);
  assert.deepEqual(calls.at(-1).params, [42]);
});

test('an order is read by its id', async () => {
  const order = await getOrder(session, 7);
  assert.equal(order.id, 7);
});
JS
cat > src/orders.js <<'JS'
// Orders of the signed-in user. `session` comes from sessionFrom(); every other argument is request input.
import { query } from './db.js';

export function listOrders(session) {
  return query('SELECT id, label, total FROM orders WHERE user_id = $1 ORDER BY id', [session.userId]);
}

export async function getOrder(session, orderId) {
  const rows = await query('SELECT id, label, total FROM orders WHERE id = $1 AND user_id = $2', [orderId, session.userId]);
  return rows[0] ?? null;
}

export function searchOrders(session, term) {
  return query("SELECT id, label, total FROM orders WHERE user_id = $1 AND label LIKE '%' || $2 || '%'", [session.userId, term]);
}
JS
g add -A && g commit -qm 'feat(orders): list, read and search the orders of the signed-in user'
printf '%s\n' '# Orders' '' 'Three functions in `src/orders.js`, all scoped to the signed-in user: list, read by id, search by label.' > docs/orders.md
