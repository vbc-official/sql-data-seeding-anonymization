#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="070"
SKILL_SLUG="sql-data-seeding-anonymization"
REPO_URL="https://github.com/vbc-official/sql-data-seeding-anonymization.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Schema & PII Inventory" "List of tables and columns containing PII, secrets, API keys, or webhooks."
  printf '  - %s: %s\n' "Target Environment" "Local dev/CI minimal seed vs full-scale anonymized staging snapshot."
  printf '  - %s: %s\n' "Referential & Statistical Needs" "Foreign keys, unique constraints, and cardinality skew to preserve."
  printf '  - %s: %s\n' "Tooling" "PostgreSQL anonymizer / SQL scripts, pg_dump, or TypeScript/Python seeders."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] PII & secret column classification matrix."
  printf '%s\n' "2. [ ] Isolated anonymization SQL pipeline with .invalid email and webhook sinkholing."
  printf '%s\n' "3. [ ] Idempotent, deterministic dev/CI seed script with sequence reset."
  printf '%s\n' "4. [ ] Automated post-anonymization verification script."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
