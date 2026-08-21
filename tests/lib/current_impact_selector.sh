#!/usr/bin/env bash

# Minimal changed-path selector for the current-source portfolio.

current_impact_select() {
  local path
  local -a impacts=()
  local -a domains=()
  local -a runners=()
  local -A seen_impacts=() seen_domains=() seen_runners=()
  local authority_file='tests/fixtures/current_test_authority.tsv'

  selector_add_impact() {
    local value=$1
    [[ -n ${seen_impacts[$value]+yes} ]] || {
      seen_impacts[$value]=1
      impacts+=("$value")
    }
  }
  selector_add_domain() {
    local value=$1 runner
    [[ -n ${seen_domains[$value]+yes} ]] || {
      seen_domains[$value]=1
      domains+=("$value")
    }
    runner=$(awk -F '\t' -v domain="$value" '$1 == domain { print $2; exit }' "$authority_file")
    if [[ -n $runner && -z ${seen_runners[$runner]+yes} ]]; then
      seen_runners[$runner]=1
      runners+=("$runner")
    fi
  }

  selector_add_default_domains() {
    local domain runner context default_ci trigger
    while IFS=$'\t' read -r domain runner context default_ci trigger; do
      [[ $domain == responsibility_domain ]] && continue
      [[ $default_ci == TRUE ]] || continue
      selector_add_domain "$domain"
    done < "$authority_file"
  }

  for path in "$@"; do
    case $path in
      tests/run_frozen_rc_platform_acceptance_tests.sh|tests/run_historical_release_identity_tests.*)
        selector_add_impact candidate-or-formal-special
        ;;
      README.md|docs/*|CHANGELOG.md)
        selector_add_impact documentation
        ;;
      tests/*)
        selector_add_impact tests
        selector_add_domain authority-self
        while IFS=$'\t' read -r domain runner context default_ci trigger; do
          [[ $domain == responsibility_domain ]] && continue
          if [[ $path == "$runner" ]]; then
            selector_add_domain "$domain"
          fi
        done < "$authority_file"
        ;;
      VERSION|software_tree_manifest.tsv|SOP_GEO_001_v*.R)
        selector_add_impact current-identity
        selector_add_domain release-bundle-installation
        selector_add_domain register-current-consistency
        selector_add_default_domains
        ;;
      bin/*|packaging/*|scripts/render_launcher.sh|scripts/build_release_bundle.sh)
        selector_add_impact installer-launcher
        selector_add_domain cli-doctor
        selector_add_domain release-bundle-installation
        ;;
      dependency_manifest.tsv|R/*dependency*|packaging/dependency_preflight.sh)
        selector_add_impact package-dependency
        selector_add_domain cli-doctor
        selector_add_domain scientific-contract
        ;;
      R/maintenance_mode.R|validation/validated_real_geo_coverage.tsv)
        selector_add_impact package-dependency
        selector_add_impact register-validation
        selector_add_domain cli-doctor
        selector_add_domain register-current-consistency
        ;;
      validation/*|register/*|scripts/register_*|scripts/generate_register_views.R|scripts/validate_register.R)
        selector_add_impact register-validation
        selector_add_domain register-current-consistency
        ;;
      R/scientific_*|R/canonical_gsm_identity.R)
        selector_add_impact science
        selector_add_domain scientific-contract
        ;;
      R/machine_*|R/terminal_contract.R|R/lifecycle_terminal_decision.R)
        selector_add_impact non-science-runtime
        selector_add_domain workflow-terminal-state
        selector_add_domain output-machine-record
        ;;
      register/*|scripts/register_*|scripts/generate_register_views.R|scripts/validate_register.R)
        selector_add_impact register-validation
        selector_add_domain register-current-consistency
        ;;
      *schema*|*machine_record*)
        selector_add_impact output-schema
        selector_add_impact destructive-schema-review
        selector_add_domain output-machine-record
        ;;
      *)
        selector_add_impact conservative-full-portfolio
        selector_add_default_domains
        ;;
    esac
  done

  IFS=$'\n' impacts=($(printf '%s\n' "${impacts[@]}" | LC_ALL=C sort -u))
  IFS=$'\n' domains=($(printf '%s\n' "${domains[@]}" | LC_ALL=C sort -u))
  IFS=$'\n' runners=($(printf '%s\n' "${runners[@]}" | LC_ALL=C sort -u))
  CURRENT_IMPACT_LABELS=$(IFS=,; printf '%s' "${impacts[*]}")
  CURRENT_SELECTED_DOMAINS=$(IFS=,; printf '%s' "${domains[*]}")
  CURRENT_SELECTED_RUNNERS=$(IFS=,; printf '%s' "${runners[*]}")
}
