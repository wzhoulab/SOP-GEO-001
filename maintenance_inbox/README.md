# SOP-GEO-001 Maintenance Inbox

This directory is an append-only observation intake outside the production
runtime and outside the Formal Register canonical snapshot. Use
`observations_template.tsv` as the header for a separately governed append-only
intake; this Stage 3B implementation adds no daily runtime writer.

An observation may be incomplete, duplicated, unverified, or later shown to be
incorrect. It is not Formal Evidence and cannot change the capability
denominator, support disposition, platform qualification, allowed claim,
version, release status, or Register snapshot.

Promotion requires a separately authorized maintenance revision and review.
Promotion creates new Formal Register evidence, gap, platform, relation, or
claim records; it never overwrites or transforms the original observation.
Maintenance Inbox bytes are excluded from the canonical Register content hash.

The permitted triage states are `NEW`, `DUPLICATE`, `NEEDS_INFORMATION`,
`UNDER_REVIEW`, `CLOSED_NO_PROMOTION`, and `PROMOTION_PROPOSED`. The last state
is only a proposal and grants no authority.
