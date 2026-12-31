# 13  Maintenance

## Routine

During staffed hours review urgent cases, blocked contact, missed deadlines, failed notifications and supply gaps. Check reads per search, response percentiles, function errors and approved cost alerts daily. Weekly review missed matches, cancellations, delivered work, source attribution and repeat use. Assign a primary and backup before taking real bookings.

Review Flutter and Node lockfile changes together with dependency advisories. Upgrade one boundary at a time on a branch. Re-run unit, rules, device and accessibility tests. Keep a migration log for schema changes. Prefer additive fields and staged backfills that preserve accepted terms.

## Diagnose a problem

| Symptom | First investigation |
| --- | --- |
| Empty discovery | Check destination, budget, day, travel limit, active catalogue, checks and future inventory. Do not bypass checks. |
| Connection failure | Confirm emulator host and port, process logs, Java and development build. Reproduce with a synthetic request. |
| Permission failure | Identify actor, path and expected policy. Add a failing emulator test before changing rules. |
| Stale booking | Read server revision and retry key, then reconcile event delivery. Never ask the client to force a state. |
| Visual regression | Reproduce at the original width and text size. Inspect the first layout exception and capture the corrected screen. |

## Operations and recovery

Test restores into an isolated project with synthetic data first. Confirm access rules, snapshots, participant visibility, media references and event deduplication. Agree recovery objectives, retention, backup cadence and deletion handling before real data. Record incident owner, timestamps, containment, customer impact, remediation and verification. Never paste sensitive customer records into tickets or commits.
