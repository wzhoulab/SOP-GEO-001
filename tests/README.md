# Tests

Tests must default to non-network execution and must not create pipeline run
directories for CLI help, version, or invalid-argument cases.

Sanitized, minimal fixtures may use CSV, TSV, TXT, log, `SUCCESS`, or `FAILED`
files when needed to test schemas and controlled workflow states. Fixtures must
not contain real GEO expression data, credentials, personal data, or copied
production outputs.

Executable behavior changes require corresponding tests. Real-GEO validation
is outside automated-test authority and requires PI execution and approval.
