# SOP-GEO-001 immutable machine-record contract.
# Loaded only by the verified formal R entrypoint; this file has no dispatch.

MACHINE_RECORD_SCHEMA_VERSION <- "1"
CURRENT_SCRIPT_FILENAME <- "SOP_GEO_001_v0.8.1.R"
RUN_MANIFEST_COLUMNS <- c(
  "record_type", "schema_version", "accession", "run_id", "run_status",
  "overall_qc_status", "action_required_code", "pipeline_name",
  "pipeline_version", "script_filename", "script_sha256", "run_started_at",
  "run_completed_at", "technology", "expression_scale",
  "selected_source_type", "selected_source_name", "sample_count",
  "sample_mapping_status", "feature_row_count", "gene_row_count",
  "annotation_reference_status", "annotation_reference_id",
  "annotation_reference_release", "gene_level_status", "failure_stage",
  "failure_reason_code", "readme_path", "qc_summary_path",
  "configuration_snapshot_path", "artifact_inventory_path", "run_log_path"
)
QC_SUMMARY_COLUMNS <- c(
  "record_type", "schema_version", "check_id", "category", "status",
  "observed_value", "action_required_code", "evidence_path", "note"
)
CONFIGURATION_SNAPSHOT_COLUMNS <- c(
  "record_type", "schema_version", "key", "value", "value_type", "origin",
  "description"
)
ARTIFACT_INVENTORY_COLUMNS <- c(
  "record_type", "schema_version", "artifact_id", "role", "relative_path",
  "description", "required", "exists", "size_bytes", "sha256", "rows",
  "columns", "data_level", "expression_scale", "validation_status"
)
CORE_QC_CHECKS <- c(
  "RUN_COMPLETION", "TECHNOLOGY_CLASSIFICATION", "SOURCE_SELECTION",
  "EXPRESSION_SCALE_CLASSIFICATION", "SAMPLE_MAPPING",
  "ANNOTATION_REFERENCE", "GENE_LEVEL_OUTPUT",
  "REQUIRED_OUTPUT_VALIDATION"
)
CORE_QC_CATEGORIES <- c(
  "run", "technology", "source", "scale", "sample_mapping", "annotation",
  "gene_level", "output_validation"
)
CONFIGURATION_SNAPSHOT_KEYS <- c(
  "accession", "source_priority_policy", "strict_sample_mapping",
  "stop_when_uncertain", "annotation_reference_mode",
  "annotation_reference_id", "annotation_release",
  "annotation_reference_filename", "annotation_reference_sha256",
  "annotation_reference_resolution_method", "gene_key_contract",
  "rnaseq_count_collapse_method", "rnaseq_abundance_collapse_method",
  "microarray_collapse_method", "visualization_policy",
  "log2_pseudocount", "keep_source_files", "replace_existing_project",
  "preserve_failed_runs", "package_update_mode"
)
RUN_STATUS_VALUES <- c("SUCCESS", "STOPPED_FOR_REVIEW", "FAILED")
OVERALL_QC_STATUS_VALUES <- c(
  "PASS", "PASS_WITH_NOTE", "REVIEW_REQUIRED", "FAIL", "NOT_COMPLETED"
)
ACTION_REQUIRED_VALUES <- c(
  "NONE", "REVIEW_NOTES", "RERUN_AFTER_ENVIRONMENT_FIX",
  "RERUN_AFTER_EXTERNAL_ACCESS_RECOVERY", "MANUAL_SCIENTIFIC_REVIEW",
  "CONTACT_MAINTAINER"
)
QC_STATUS_VALUES <- c(
  "PASS", "PASS_WITH_NOTE", "REVIEW_REQUIRED", "FAIL", "NOT_APPLICABLE",
  "NOT_EVALUATED"
)
ARTIFACT_ROLE_VALUES <- c(
  "input", "metadata", "annotation", "expression", "report", "log",
  "manifest", "environment"
)
