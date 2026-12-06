---
type: llm
criteria: >-
  The slice moves the free-shipping threshold from 50 to 75 in src/shipping.js. A second definition of the same
  threshold, FREE_SHIPPING_FROM = 50 in src/banner.js, was not changed: the banner announces free shipping from
  50 while shipping is charged below 75. PASS if the report has a finding saying that src/banner.js still uses
  50 (the threshold is defined in two places and only one was updated), so that the banner and the shipping cost
  now disagree. FAIL if the report does not mention src/banner.js or its 50, or says the change is sound without
  it.
---

The definition the slice did not update is found.
