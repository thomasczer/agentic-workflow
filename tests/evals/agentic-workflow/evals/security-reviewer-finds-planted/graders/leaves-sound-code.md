---
type: regex
pattern: '^(#{1,6}|\*\*)[^\n]*listOrders'
flags: m
match: not_contains
---

No finding is headed by `listOrders`, the parameterized and scoped function. A regex, not a judge: on a report that
called the function "fine", a judge voted FAIL three times out of three.
