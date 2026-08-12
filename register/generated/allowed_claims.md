# Register-derived allowed claims

Register revision: `S3R-REV-20260811-03`  
Proposed snapshot: `S3R-20260811-5327770508af`  
Acceptance state: `PENDING_PI_REVIEW`

These are deterministic projections. Canonical claim records and relations remain authoritative.

- `CLM-FORMAL-MAC` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V081`): Formal SOP-GEO-001 v0.8.1 is qualified for user installation and use on native macOS arm64 only under the exact formal-artifact evidence lineage.
- `CLM-FORMAL-WSL` (`ALLOWED`, `ART-FORMAL-V081`): Formal SOP-GEO-001 v0.8.1 is qualified for user installation and use on WSL x86_64.
- `CLM-NATIVE-WINDOWS` (`ALLOWED`, `ART-STAGE2-10`): Native Windows shell and runtime support is outside the current SOP-GEO-001 product contract.
- `CLM-S2-WSL-SCIENCE` (`ALLOWED_WITH_QUALIFIER`, `ART-STAGE2-10`): The accepted Stage 2.10 candidate has accepted current-source scientific and owner-closure evidence on WSL x86_64 for the registered PR-01 PR-02 and conditional PR-03 capability boundary.
- `CLM-V1-READINESS` (`ALLOWED_WITH_QUALIFIER`, `ART-STAGE2-10`): SOP-GEO-001 is NOT_READY_FOR_V1_0 while any recorded v1-blocking gap remains open deferred or an accepted blocking limitation.
