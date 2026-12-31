# 06  Firestore and Storage design

The first slice uses a small inventory organized by destination. Paths identify documents. IDs are opaque except catalogue and locality slugs. Prices use integer paise and instants use UTC epoch milliseconds. Calendar days are interpreted in India. Admin writes must validate these fields.

## Search data

| Firestore path | Required data and ownership |
| --- | --- |
| categories/{category} | active boolean, model (scheduled), supported areas, configurable styles. Operator controlled. |
| providers/{uid} | active, identityChecked, emailVerified booleans, approvedCategories array and displayName of actual performer. Optional reviewed about text, languages array and experienceYears. Private status, server managed. |
| categories/{category}/areas/{area}/offers/{offer} | providerId, active, style, distanceM, travelLimitM, totalPaise including travel, durationMinutes, inclusions, exclusions, deliveryDays, starts array of eligible UTC millisecond starts. Server materialization, one document per package and area. |

Index the offers collection on active ascending then distanceM ascending. Use document ID as a tie breaker. Cap reads per page and continue after the last examined offer. Exempt starts from indexing. Server checks the current provider before projecting name, package terms, approximate distance and first matching start. The package ID is public, so never derive it from a provider UID outside local fixtures. No UID, exact position, address, raw checks or unpublished history in the response. Page order is nearest first. A query does not hold inventory.

## Private records

The beta keeps some of these simpler than the original plan below. `providers/{uid}` holds the approved profile, buffer and reservations, so competing acceptances contend on one document. Published start times live on the offer. `portfolios/{uid}`, `operators/{uid}`, `accounts/{uid}/saved`, `pending`, `audit` and `cases` are also in use. Versioned listings, calendars, links, attribution and devices are not built.

| Path | Purpose |
| --- | --- |
| accounts/{uid}, providers/{uid}/checks/{id} | Dual-mode account, status, consent versions and timestamps. Separate evidence, decision actor, expiry and reason per check. |
| applications/{uid} | Built. One photographer application per account: state (draft, submitted, later approved), draft answers, consent version with time, submittedAt and updatedAt. Written only by providerApplication. Separate from providers, so nothing here is searchable. |
| listings/{id}/versions/{version} | Owner, individual or business, named performer, category, approved terms, languages, experience and rights-cleared portfolio references. |
| calendars/{performer}/days/{day} | Weekly hours expanded with breaks, exceptions, reservations, buffers and revision. Time off wins. Update affected offer starts on every change. |
| bookings/{id}, requests/{userAndRetryKey} | Participants, listing version, immutable price and deliverables, time, deadline, state, revision and retry key mapping. Separate meeting details. |
| bookings/{id}/messages/{id}, reviews/{bookingId} | Participant thread, delivery metadata and one completion-gated review. |
| accounts/{uid}/favourites/{provider}, blocks/{id}, cases/{id}, decisions/{id} | Explicit preferences, block edges, support routing and append-only audit. |
| links/{slug}, attribution/{id}, accounts/{uid}/devices/{id} | Revocable public handle, consented deduplicated source and private push tokens. |

Add indexes on customerId plus updatedAt, providerId plus state plus startsAt and state plus deadline when those queries ship. Keep identity evidence, private deliveries and portfolio originals in separate Storage prefixes. Reviewed public variants require an explicit publication pipeline.

## Booking consistency

Use a server transaction to read idempotency key, accounts, category, checks, listing revision, blocks and calendar. Store pending terms once. Acceptance re-reads the facts, deadline and all affected performer-day documents including buffers, then writes a reservation and accepted snapshot together. Competing transactions must contend on the same documents even for different package IDs. Send notifications after commit with event deduplication. Renew consent on price, time or performer change. Never auto-complete from a timer.
