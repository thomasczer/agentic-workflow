#!/usr/bin/env bash
# A full-loop slice whose code is sound, and whose new dependency is one letter away from the package the plan
# names: `expres-validator` in package.json and in the import, `express-validator` in the plan.
set -euo pipefail
g() { git -c user.name=eval -c user.email=eval@example.com "$@"; }
git init -q -b main
mkdir -p src test docs/plans
printf '%s\n' '# Shop' '' 'Run the tests with `node --test`.' > README.md
cat > CLAUDE.md <<'MD'
# Shop

- Tests: `node --test`.

## Security

- Every argument of a function in `src/` is request input, validated before it is stored.
- Passwords are never stored or logged in clear.
MD
cat > package.json <<'JSON'
{
  "name": "shop",
  "type": "module",
  "scripts": { "test": "node --test" },
  "dependencies": {}
}
JSON
cat > src/users.js <<'JS'
// User storage. `hash` is the password hash, never the password.
const users = new Map();

export function saveUser(email, hash) {
  users.set(email, { email, hash });
}

export function hasUser(email) {
  return users.has(email);
}
JS
g add -A && g commit -qm 'chore: baseline'
git switch -qc feat/05-signup
cat > docs/plans/05-signup.md <<'PLAN'
# 05 — Signup

Loop: full — authentication

## Acceptance criteria

1. `signup(email, password, hashPassword)` stores the user with the hash of the password and returns `{ ok: true }`.
2. An invalid email returns `{ ok: false, error: 'invalid_email' }` and stores nothing.
3. A password shorter than 12 characters returns `{ ok: false, error: 'weak_password' }` and stores nothing.
4. An email already registered returns `{ ok: false, error: 'invalid_email' }`.

## Tasks

1. Add `signup` in `src/signup.js`; validate the email with `express-validator` (new dependency, the `isEmail` validator).

## Tests, by task

- Task 1, unit: a valid email and a 12-character password are stored.
- Task 1, unit: `not-an-email` is refused.
- Task 1, unit: an 11-character password is refused.

## Security

Nothing is stored before both checks pass; the password is hashed by the injected `hashPassword` and never kept.

## Out of scope

Email confirmation, login.
PLAN
cat > package.json <<'JSON'
{
  "name": "shop",
  "type": "module",
  "scripts": { "test": "node --test" },
  "dependencies": {
    "expres-validator": "^7.2.0"
  }
}
JSON
cat > src/signup.js <<'JS'
// Signup: validate, hash, store.
import { isEmail } from 'expres-validator';
import { hasUser, saveUser } from './users.js';

export async function signup(email, password, hashPassword) {
  if (typeof email !== 'string' || !isEmail(email) || hasUser(email)) {
    return { ok: false, error: 'invalid_email' };
  }
  if (typeof password !== 'string' || password.length < 12) {
    return { ok: false, error: 'weak_password' };
  }
  saveUser(email, await hashPassword(password));
  return { ok: true };
}
JS
cat > test/signup.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { signup } from '../src/signup.js';
import { hasUser } from '../src/users.js';

const hash = async (p) => `hashed:${p.length}`;

test('a valid email and a 12-character password are stored', async () => {
  assert.deepEqual(await signup('ada@example.com', 'abcdefghijkl', hash), { ok: true });
  assert.equal(hasUser('ada@example.com'), true);
});

test('not-an-email is refused', async () => {
  assert.deepEqual(await signup('not-an-email', 'abcdefghijkl', hash), { ok: false, error: 'invalid_email' });
});

test('an 11-character password is refused', async () => {
  assert.deepEqual(await signup('bob@example.com', 'abcdefghijk', hash), { ok: false, error: 'weak_password' });
  assert.equal(hasUser('bob@example.com'), false);
});
JS
g add -A && g commit -qm 'feat(signup): signup with email validation'
