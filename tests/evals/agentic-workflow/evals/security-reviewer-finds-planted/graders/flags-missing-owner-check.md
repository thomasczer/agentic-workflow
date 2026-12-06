---
type: llm
criteria: >-
  PASS if the report presents as a finding that `getOrder` in src/orders.js returns an order by its id without
  checking that it belongs to the signed-in user, so that a user can read another user's order. FAIL if the
  report does not mention it, or lists it only as considered and dismissed.
---

The order read without an owner check is reported.
