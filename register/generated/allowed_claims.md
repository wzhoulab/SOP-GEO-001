# Register-derived allowed claims

Register revision: `S3R-REV-20260817-09`
Proposed snapshot: `S3R-20260817-2829397d764b`
Current development candidate: `ART-DEV-V100-PRERC`
Acceptance state: `PENDING_PI_REVIEW`

These are deterministic projections. `CURRENT_CANDIDATE_CLAIM` relations identify current candidate statements; older Stage 2 claim IDs remain historical facts.

- `CLM-DEV-V090-READINESS` (`ALLOWED_WITH_QUALIFIER`, `ART-DEV-V090-BOOTSTRAP`): SOP-GEO-001 v0.9.0 is a development bootstrap and remains NOT_READY_FOR_V1_0 while recorded v1-blocking gaps remain unresolved.
- `CLM-DEV-V100-READINESS` (`ALLOWED_WITH_QUALIFIER`, `ART-DEV-V100-PRERC`): SOP-GEO-001 v1.0.0 has exact WSL x86_64 archive/platform qualification and a PASS six-domain RC audit; ordinary native Linux and macOS arm64 are deferred post-v1.0. It may proceed only to independently authorized Stage 8.7 and remains NOT_READY_FOR_V1_0 while GAP-012 and the formal annotated tag identity remain incomplete.
- `CLM-DEV-V100-WSL-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-DEV-V100-WSL-ARCHIVE`): Current/formal SOP-GEO-001 v1.0.0 support is limited to WSL x86_64, directly qualified on the exact archive artifact for Ubuntu 24.04.1 WSL2 x86_64; ordinary native Linux and macOS arm64 are deferred post-v1.0 and are not thereby failed or incompatible.
- `CLM-FORMAL-MAC` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V081`): Formal SOP-GEO-001 v0.8.1 is qualified for user installation and use on native macOS arm64 only under the exact formal-artifact evidence lineage.
- `CLM-FORMAL-WSL` (`ALLOWED`, `ART-FORMAL-V081`): Formal SOP-GEO-001 v0.8.1 is qualified for user installation and use on WSL x86_64.
- `CLM-NATIVE-WINDOWS` (`ALLOWED`, `ART-STAGE3-SEAM-ACCEPTED`): Native Windows shell and runtime support is outside the current SOP-GEO-001 product contract.
- `CLM-S2-WSL-SCIENCE` (`ALLOWED_WITH_QUALIFIER`, `ART-STAGE2-10`): The accepted Stage 2.10 candidate has accepted current-source scientific and owner-closure evidence on WSL x86_64 for the registered PR-01 PR-02 and conditional PR-03 capability boundary.
- `CLM-S3-WSL-SCIENCE` (`ALLOWED_WITH_QUALIFIER`, `ART-STAGE3-SEAM-ACCEPTED`): The accepted Stage 3 seam-remediated candidate has accepted exact current-source scientific Owner A through D seam and frozen comparator evidence on WSL x86_64 only for the registered PR-01 PR-02 and conditional PR-03 capability boundary.
- `CLM-V1-READINESS` (`ALLOWED_WITH_QUALIFIER`, `ART-STAGE3-SEAM-ACCEPTED`): SOP-GEO-001 is NOT_READY_FOR_V1_0 while any recorded v1-blocking gap remains open deferred or an accepted blocking limitation.
