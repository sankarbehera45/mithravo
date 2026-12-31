# 09  Development roadmap

## Business gates

The simulated SwiftUI demo is historical context. Validate the product manually before inviting beta customers. Proposed four-week sequence from the BRD follows.

1. Interview five recent buyers and five photographers about past transactions.
2. Recruit five checked photographers with at least two real openings each.
3. Gather at least ten unique, reachable, in-area briefs with date, time and budget. Keep low budgets. Introduce up to three consenting options per brief.
4. Verify due deliveries, costs, support effort and reopened slots. Record unmatched demand, unsupported locations, device exclusions, incentives and complaints separately.

Proposed thresholds are two eligible options inside two staffed hours for 7/10, 5/10 confirmed, 4/5 paid and delivered if five due, 3/5 providers willing to return and 3/5 sharing a route. Measure acquisition spend per completed paid booking by source. Follow up at 30 and 60 days. Pause affected activity for open severe incidents. Review misses individually. Require 30 additional briefs and separate demand, capacity, safety, economics, support and founder review before expansion.

## Engineering sequence

| Phase | Deliverable and exit check |
| --- | --- |
| 1. Scope | BRD map, risk register, open decisions and baseline Git snapshot. |
| 2. Design | Tokens, shared controls, flows and review on a narrow phone at large text. |
| 3. Foundation | App root, feature boundaries, environment selection and automated checks. |
| 4. Firebase | Private-by-default rules, emulator tests and public search. Then authenticated dual-role access, protected media and server commands. |
| 5. Customer | Manual and foreground destinations, filters, map/list, profiles, comparisons, phone request, history, delivery and support. |
| 6. Provider | Consent, evidence, review, publication, schedules, requests, shared links and operations console. |
| 7. Verification | Race tests, failure recovery, source privacy, accessibility, device and load results. Close all R01–11, R16–19, R21 and N01–07 gaps. |
| 8. Release | Staff support, exercise restore, review privacy and economics, sign artifacts, enable consent-aware diagnostics and obtain distribution approval. |

Phases 1 to 6 are built locally. Phase 7 is partly done: race, privacy and account tests pass, while load, restore and device accessibility checks remain. Phase 8 has not started.

## Learning path

Read the brief and sketch how a customer decides. Inspect the theme before the widget tree. Follow one form value through the query into the server test. Change a radius boundary and observe the unit test before changing the interface. Start with the README commands. Use the testing guide to isolate failures and the Git guide to save each verified step. The README tracks what actually runs. Each future phase must add its runbook, tests, limitations and review evidence before sign-off.
