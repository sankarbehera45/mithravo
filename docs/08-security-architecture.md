# 08  Security boundaries

## First trust boundary

Treat the mobile binary as public. Guest discovery calls a narrow server endpoint with a category, locality, bounded radius and optional preferences. Reject malformed input. Read only bounded inventory, strip internal fields and reject inactive or unchecked people. Deny direct client database and file access until each path has a tested ownership policy. Server Admin SDK code has separate privileges, so every command needs its own checks. The local emulator is for development only.

## Authorization design for beta

| Actor | Server policy |
| --- | --- |
| Guest | Approved public summaries only. No private contact data. |
| Customer | Verify token, phone and current account status. Scope reads to this participant. Reject self-booking and blocked contact. |
| Provider | Same account, verified email, identity and category checks. Verify ownership, approved version and suspension every time. No self-approval. |
| Operator | Separate least-privilege roles issued by trusted administration. Scope case access, record reason and actor, recheck suspensions. |

Use [Firestore transactions](https://firebase.google.com/docs/firestore/manage-data/transactions) for sensitive changes. Clients never write permissions, bookings, prices, badges, review eligibility or payment state. Email verification cannot grant skills. Never trust an acquisition source for monetary decisions. Payment partner integration stays closed.

The app shows a linked phone or Google account for convenience only. Every private command must verify the Firebase ID token and its phone claim on the server. The app never decides who may book.

providerApplication follows this rule. It takes the account from a verified, unrevoked token, reads the current user record for phone and email, accepts only known fields and cannot set an approval. Sent applications are locked until their owner takes them back. The consent wording is a working draft that needs legal review. Raise consentVersion in functions/applications.js whenever the wording changes.

## Privacy and incident checklist

- Ask for one foreground fix only when requested. Offer a suggested locality for confirmation. Do not persist raw coordinates. Show approximate service distance, never travel guarantees.
- Limit precise meeting details and messages to participants on an authorized job. Restrict identity evidence to assigned reviewers. Validate type, size and content before processing files, strip metadata and publish only rights-cleared derivatives.
- Define retention by data type and handle erasure, legal holds and backup expiry with qualified review. Never put evidence, tokens, phone numbers, client imagery or meeting details into logs, push or analytics.
- On suspected exposure disable the affected surface, revoke access, preserve restricted evidence, contact the assigned response owner and document remediation. Require tested recovery before resuming.

These are design controls. Passing local rules tests alone cannot authorize real users or certify production security.
