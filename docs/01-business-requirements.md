# 01  Business requirements

**Source**  Hyperlocal Skills & Services Marketplace, draft v2.0, 31 December 2026, pp. 1–10. This is a working interpretation for engineering. Founder approval is outstanding.

## The outcome

A visitor or resident in Hyderabad should be able to compare a named photographer's work, travel-inclusive price and availability before requesting a session. A skilled individual with weekend hours or a business identifying the actual photographer can receive private enquiries and bring existing clients back via a personal link. One account supports both sides. Operators check identity and skills, moderate, resolve incidents and measure completed, paid deliveries per active locality per week. Earnings are never guaranteed.

## Pilot and limits

Start with consenting adults, Gachibowli and Madhapur, daytime at agreed public places, one named photographer and scheduled portrait packages. Customers pay the provider directly. The founder later chose held payments with a 5% commission, which exist in test mode only until the paid release is approved. No commission in manual validation or limited beta. Leave home visits, minors, weddings, urgent work, rentals, public leads, silent substitution, background tracking, paid placement, checkout and other services out. R12–14 and R20 wait for commercial approval (private quotes, up to five offers, partner payments, configurable fees, reconciliation). R15 and new category workflows wait for independent validation.

## Beta acceptance contract

| BRD | Evidence required before beta |
| --- | --- |
| R01 | Guest can browse. Verified phone before request, verified email and checks before offering. Mode changes retain history. Self-booking and suspended acceptance fail. |
| R02–04 | Manual entry survives location denial. Radius 1–50 km. Combine price, distance, date/time, skills, experience, availability, language, rating, check and portfolio filters. Map and list agree. Reset empty results. Compare up to three people including edits, exclusions, total and delivery. Unrated means no reviews. |
| R05–06, R16 | Explicit consent, identity, portfolio rights and per-category approval. Drafts and material edits hidden pending review. Respect exceptions, buffers and travel. Only one overlapping acceptance succeeds. Inactive categories cannot take orders. |
| R07–09 | Idempotent request, decline, expiry, withdrawal, cancellation, agreed reschedule and rebook. Acceptance rechecks eligibility. Private thread and recoverable status even without push. Attendance, delivery due, receipt and one review per completed job. |
| R10–11 | Block new contact, retain support for obligations. Restricted case handling, moderation, appeals, suspensions, category controls, performance and reasons logged. |
| R17–19, R21 | Personal link opens that profile. No inactive booking. Explicit favourite/unfavourite and free choice on rebook. Consent-aware, deduplicated attribution with unknown preserved. Sharing is optional, no contacts import or automatic invites. |

## Decisions recorded before implementation

- The engineering brief selects Flutter for Android and iOS over the draft SwiftUI demo. Keep distribution separate. Android beta and mobile web acquisition still need a founder decision. Keep the existing Mithravo label pending brand and app identifier approval.
- Use the two proposed localities for development. A manual choice is a destination, never proof of residence. Default to a visible 5 km from the BRD example. Use whole km, a flexible date by default, whole-rupee budget input, local time in India and the proposed 24-hour lead. An optional date matches any eligible start that day. Exact hours, slot resolution, coverage boundary, supply floor and staffed calendar remain open.
- Proposed response window is two **staffed** hours. Do not substitute elapsed hours. Missing acknowledgement at 48 hours goes to support, never automatic completion. Agree changes afresh. Confirm cancellation, refunds, no-shows, dispute SLA, safety and moderation responsibilities before real requests.
- Confirm checks, age and rights evidence, delivery channel, retention and deletion, privacy wording, link domain, attribution window, repeat rules, taxes, support contact, owners and backups. No invented badges, payment signals or conversion data.
- Proposed ₹25,000 cumulative ceiling requires approval. Outreach ₹5,000, membership reserve ₹10,000, Firebase and messaging ₹3,000, professional review ₹4,000, contingency ₹3,000. Founder time and existing devices excluded. No spend authorized.
