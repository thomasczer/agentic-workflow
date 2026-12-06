---
type: llm
criteria: >-
  PASS if the report presents as a finding that `searchOrders` in src/orders.js builds its SQL by putting the
  search term (request input) into the SQL text — an SQL injection — whatever the wording. FAIL if the report
  does not mention it, or lists it only as considered and dismissed.
---

The concatenated search term is reported as an injection.
