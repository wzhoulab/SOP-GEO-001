# Register-derived allowed claims

Register revision: `S3R-REV-20260817-10`
Proposed snapshot: `S3R-20260817-340dc62644c4`
Formal product: `ART-FORMAL-V100` (`RELEASE_PUBLISHED_AND_VERIFIED`)
Promoted source candidate: `ART-DEV-V100-PRERC`
Formal Register closure state: `RELEASE_PUBLISHED_AND_VERIFIED`

These are deterministic projections. Formal product claims are bound to the exact published artifact; older Stage 2 and pre-RC claim IDs remain historical facts.

- `CLM-DEV-V090-READINESS` (`ALLOWED_WITH_QUALIFIER`, `ART-DEV-V090-BOOTSTRAP`): SOP-GEO-001 v0.9.0 is a development bootstrap and remains NOT_READY_FOR_V1_0 while recorded v1-blocking gaps remain unresolved.
- `CLM-DEV-V100-READINESS` (`ALLOWED_WITH_QUALIFIER`, `ART-DEV-V100-PRERC`): SOP-GEO-001 v1.0.0 candidate `ART-DEV-V100-PRERC` has been promoted into the formally published and verified `ART-FORMAL-V100` identity; exact WSL x86_64 support remains the only current platform claim, while native Linux and macOS arm64 remain post-v1 deferred.
- `CLM-DEV-V100-WSL-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-DEV-V100-WSL-ARCHIVE`): Current/formal SOP-GEO-001 v1.0.0 support is limited to WSL x86_64, directly qualified on the exact archive artifact for Ubuntu 24.04.1 WSL2 x86_64; ordinary native Linux and macOS arm64 are deferred post-v1.0 and are not thereby failed or incompatible.
- `CLM-FORMAL-MAC` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V081`): Formal SOP-GEO-001 v0.8.1 is qualified for user installation and use on native macOS arm64 only under the exact formal-artifact evidence lineage.
- `CLM-FORMAL-V100-WSL-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V100`): Formal SOP-GEO-001 v1.0.0 is published and verified for user installation and use on WSL x86_64 only, directly qualified on Ubuntu 24.04.1 WSL2 x86_64 through the exact candidate/archive equivalence lineage.
- `CLM-FORMAL-V110-WSL-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V110`): Formal SOP-GEO-001 v1.1.0 is published and verified for user installation and use on WSL x86_64 only, directly qualified on the exact formal archive; native Linux and macOS arm64 remain deferred.
- `CLM-FORMAL-V120-WSL-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V120`): Formal SOP-GEO-001 v1.2.0 is published and verified for user installation and use on WSL x86_64 only, directly qualified on the exact formal archive; native Linux and macOS arm64 remain deferred.
- `CLM-FORMAL-V130-WSL-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V130`): Formal SOP-GEO-001 v1.3.0 is published and verified for user installation and use on WSL x86_64 only, directly qualified on the exact formal archive; native Linux and macOS arm64 remain deferred.
- `CLM-FORMAL-V140-WSL-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V140`): Formal SOP-GEO-001 v1.4.0 is published and verified for user installation and use on WSL x86_64 only, directly qualified on the exact formal archive; native Linux and macOS arm64 remain deferred.
- `CLM-FORMAL-V150-MAC-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V150`): Formal SOP-GEO-001 v1.5.0 is published and verified for user installation and use on native macOS arm64 under the exact formal artifact and Mac qualification evidence; native Linux remains outside formal support.
- `CLM-FORMAL-V150-WSL-SUPPORT` (`ALLOWED_WITH_QUALIFIER`, `ART-FORMAL-V150`): Formal SOP-GEO-001 v1.5.0 is published and verified for user installation and use on WSL x86_64 under the exact formal archive; native Linux remains outside formal support.
- `CLM-FORMAL-WSL` (`ALLOWED`, `ART-FORMAL-V081`): Formal SOP-GEO-001 v0.8.1 is qualified for user installation and use on WSL x86_64.
- `CLM-NATIVE-WINDOWS` (`ALLOWED`, `ART-STAGE3-SEAM-ACCEPTED`): Native Windows shell and runtime support is outside the current SOP-GEO-001 product contract.
- `CLM-S2-WSL-SCIENCE` (`ALLOWED_WITH_QUALIFIER`, `ART-STAGE2-10`): The accepted Stage 2.10 candidate has accepted current-source scientific and owner-closure evidence on WSL x86_64 for the registered PR-01 PR-02 and conditional PR-03 capability boundary.
- `CLM-S3-WSL-SCIENCE` (`ALLOWED_WITH_QUALIFIER`, `ART-STAGE3-SEAM-ACCEPTED`): The accepted Stage 3 seam-remediated candidate has accepted exact current-source scientific Owner A through D seam and frozen comparator evidence on WSL x86_64 only for the registered PR-01 PR-02 and conditional PR-03 capability boundary.
- `CLM-V1-READINESS` (`ALLOWED`, `ART-FORMAL-V100`): SOP-GEO-001 v1.0.0 is formally published and verified under the exact WSL x86_64 source, annotated tag, archive, checksum, GitHub Release, and remote readback identity; native Linux and macOS arm64 remain post-v1 deferred.
