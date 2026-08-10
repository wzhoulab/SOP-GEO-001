# SOP-GEO-001 Stage 2.6 Slice 8 acceptance proof

Date: 2026-08-10 (America/New_York)

Branch: `stage/stage2.6-scale-authority-owner-reimplementation-1`

Accepted start: `a59e84381ecc0c75807a64243cf02f525ce68b66`

Evidence root:
`/home/yangeforever/SOP_GEO_Development/SOP-GEO-001-stage2.6-evidence.NjgYNuxv`

## Direct and inherited acceptance

| Authority | Result | Log SHA-256 |
|---|---|---|
| Stage 2.6 direct | 78/78 cases; 228/228 assertions; tolerance NONE; PASS | `1ac72fe93f20efda7a41e11c59e84420efd3a580421f1a6c09ca13fe8af3f06d` |
| Stage 2.5 direct | 100/100 cases; 229/229 assertions; PASS | `eff84affae6d6c89981b352e2bc2d39c3b8016b2bdcd904d687828488bd9d699` |
| Stage 2.4 | 71/71 cases; 172/172 assertions through the Stage 2.5 aggregate gate; PASS | `ed853d3f9989465ece37c7e823b8a8e88190aec9473dc421926998db304d9f06` |
| Stage 2.3 | 40/40 conformance; 52/52 controlled matrix; PASS | `30308efe62facd7a6e1bb52f458c75caab4478bcc407c13f59203ee7e9dbc554` |
| Stage 2.2 | 27/27; PASS | `b6c82f48a4f378ac8e9832116b7309763412e5af37879e852e66c836b7a14435` |
| Stage 2.1 | 30/30; PASS | `5c9b49f27bcd036ed8693a7731915f02aa71c1973bad2d9290986b7eea4adf3a` |
| Stage 1 current source | 177/177; PASS | `29039fb2ba641596177b6a3457528837c21661f2b5091eb4c175bc9cd4bff8a7` |
| Real-GEO comparator | 4/4; tolerance NONE; PASS | `8405e8e781c8c8a29d1a39f6604b0f4223e70b9daabf5db3f3757748578b4019` |

The Stage 2.5 aggregate log independently reran and closed every inherited
denominator plus the four comparators. No denominator was reduced.

## Offline current-runtime real-GEO generation

All four candidates were generated from the frozen local source projects by
the accepted Stage 2.4 offline generator. GEO was not refreshed and no network
source was used. Candidate output was never used as a baseline.

| GSE | Route surface | Generation log SHA-256 | Candidate `gse_manifest.json` SHA-256 |
|---|---|---|---|
| GSE325374 | PR-01; T=A=20 | `31896e82722616e08849b019edb4d2f2030644867dc32126f27799174beb3ced` | `74dec388f2ef9f59f8d34b17815a620b6d549f0867b036e037ba39465340014d` |
| GSE164073 | PR-02; T=A=18 | `15b999b5a075aa092bec1d474c6de60aa5d0813a81bb7f0d429e0c6db9fe5171` | `4490381d5d80fcb1a0987870be6f07b1055686d2a9f39d20c4c504e007b26841` |
| GSE186775 | PR-03 ordinary; T=A=34; 33394x34 | `a160bd3e82de745d364143c6f85ae3344c0bb16e3342900d32427b0a4ca6b50a` | `7402509a997d84ec9fdf1bb751208fa70939532ceceb085aa1998a0975eb8f23` |
| GSE188397 | PR-03 multi; T=19, A=7, X=12; units 5+2 | `cf6324187cf9f088a050641e9324fa1a20e282a030d375d270c1c78282e45702` | `752f82e40cff8f13d6cc7e04bd717512463b6cf70c685d9eaef6a48a6a2da19b` |

Every candidate captured composite identity
`SOP_GEO_SOFTWARE_TREE_SHA256_V1:83693f53e4f7d454d62e6f51d7e33df9c2d67f785288a96bc1a041ccfb366a46`.
The comparator proved exact structure, source, mapping, numeric, integrity,
scale, annotation, collapse, output, status, schema, and claim equivalence;
unauthorized observable deltas were zero.

The accepted baseline checksum list remained 184/184, and the frozen-source
checksum list remained 21/21. A prior Stage 2.5 candidate was rejected as stale
against the 11-file Stage 2.6 runtime closure; the rejection log SHA-256 is
`1c836528f92622fd0f874dcb6ffd047876c3958716bce46416d399e56b407bcf`.

## Final authority and ledger closure

- Runtime manifest: 11/11 artifacts; SHA-256
  `83693f53e4f7d454d62e6f51d7e33df9c2d67f785288a96bc1a041ccfb366a46`.
- Entrypoint: 15,109 lines; SHA-256
  `e3479a556097d7f64ac6fbb759a332c178cf568bb0b877ae5681e66fe06e9a39`.
- Scale owner SHA-256:
  `dab4a49f0744d25ee019f60b97f2f9a592f29956082d6ab9e86098a94647f845`.
- VERSION remained `0.8.1`, SHA-256
  `aaf6721dc37c40b4233accfc081f25776ff3bd1d2a4b9d5cea760d1c2cf86665`.
- Provider/call/region ledger: 48/48 rows.
- Route-labelled dependency DAG: 39 edges; acyclic by direct case B-01.
- Final derive providers: 1; final validate providers: 1.
- Legacy production providers (`stage1_controlled_scale`,
  `classify_expression_scale`, `assess_quantile_linear_microarray`): 0.
- Owner public API set: exactly derive and validate.
- Mutation/staleness sentinels: all Stage 2.6 N cases and inherited mutation
  matrices passed.

## Branch and failed-branch preservation

The new branch merge-base with both the accepted start and the preserved
attempt branch is exactly `a59e84381ecc0c75807a64243cf02f525ce68b66`.
The attempt head `ca8901e4dfeb65912c33c3caf479919e1a06fff2` is not an
ancestor of this branch. Its preserved tree remains
`69afc14813855413611e301b10508a2ee0f54c23`.

No merge, rebase, cherry-pick, push, PR, tag, RC, release, version allocation,
or later-stage work occurred.

Slice 8 acceptance status: PASS.
