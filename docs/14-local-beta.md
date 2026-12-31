# Photography beta decisions

Local Firebase only. The owner selected 9 am to 6 pm IST daily for response calculations. This is a test schedule, not a public staffing commitment. No real payment collection, commercial launch, new categories or external messages. The founder has since asked for held payments with a 5% commission. They are built in test mode, described below.

Working assumptions for testing, pending operating policy approval

- Adults request a named provider at an agreed public place. The exact meeting point and private gallery are coordinated in the confirmed thread. Only the participants see that thread. Use fictional data locally.
- Request lead time is 24 hours. Acceptance may occur inside that window before expiry. A pending request holds nothing. Rescheduling requires a fresh request against current terms, with the original held until the replacement is accepted. Either party can cancel before start without platform fees. After start use support.
- Providers publish explicit daylight starts, excluding breaks. Remove an opening for time off. Allow 30 minutes between jobs by default. Distances are approximate from a reviewed service base, never a home address.
- Verify identity outside the app in the staffed pilot. Do not upload government IDs. Operators confirm evidence, usage rights, consent and the actual performer before publication. Use separate private operator grants provisioned outside the app. Changes to published terms require another review.
- In-app updates are authoritative. No live SMS, push delivery, analytics or crash uploads against the emulators. Optional referral attribution requires affirmative consent. Review policy, privacy, retention, staffing, devices and operational readiness before any external pilot.

## Changing approved terms

An approved photographer can reopen their answers. The live listing keeps the approved terms until staff approve the new ones. Open times that still fit are kept. Moving to another area retires the listing in the old one, so old favourites and links to it stop working.

## Deleting an account

Deletion is refused while a request or session is open, and for staff until someone else removes their access. It then removes the sign-in, application, public profile, photos and favourites, hides reviews of that photographer and blanks the messages they wrote. Finished bookings, support cases and the audit record remain. How long to keep those needs an approved retention rule before launch.

## Staff access

The staff area appears in Bookings for people with an active record in `operators`. Only the local seed creates one. Staff can't approve, suspend or answer a case for themselves, so use separate accounts. A connected project needs its own controlled way to grant this.

## Held payments in test mode

| Moment | Booking | Money |
|---|---|---|
| Photographer accepts | Waiting for payment, time held for one day | None yet |
| Not paid in time | Not paid in time, time released | None |
| Customer pays | Confirmed, messages open | Full price held |
| Either cancels before the start | Cancelled | Full refund |
| Nothing marked delivered by the agreed day | Customer can claim | Full refund |
| Customer confirms the photos | Completed | 95% to the photographer, 5% to Mithravo |
| Customer never confirms, or a dispute | Staff decide with a reason | Release or full refund |

Each booking keeps the fee it was made with. Every movement is written once to `ledger`. Moving a session at the same price moves the payment with it. A different price is refunded and paid again.

A timer never pays anyone. After delivery with no answer for 48 hours, staff follow up.

`functions/payments.js` refuses to act outside the emulator. Before real money, a licensed payment partner must hold and split the funds, and its signed callbacks must drive these states. That also needs photographer bank and identity onboarding, tax treatment of the commission, a refund policy, reconciliation, and legal and founder approval. The BRD places this in the paid release.
