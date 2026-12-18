#!/usr/bin/env python3
"""Python runner and input validator for sql-data-seeding-anonymization."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "070",
  "slug": "sql-data-seeding-anonymization",
  "title": "Deterministic Database Seeding and Production PII Anonymization",
  "description": "Builds idempotent, deterministic development seeds and safe production-to-staging PII anonymization pipelines that preserve referential integrity and data distributions.",
  "category": "Database & SQL Engineering",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Schema & PII Inventory",
      "detail": "List of tables and columns containing PII, secrets, API keys, or webhooks."
    },
    {
      "field": "Target Environment",
      "detail": "Local dev/CI minimal seed vs full-scale anonymized staging snapshot."
    },
    {
      "field": "Referential & Statistical Needs",
      "detail": "Foreign keys, unique constraints, and cardinality skew to preserve."
    },
    {
      "field": "Tooling",
      "detail": "PostgreSQL anonymizer / SQL scripts, pg_dump, or TypeScript/Python seeders."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Classify PII and Secret Columns",
      "actions": [
        "Inventory every column across all tables and tag Direct PII (email, phone, SSN), Indirect PII (IP, DOB, zip), and Credentials/Webhooks (tokens, callback URLs).",
        "Ensure third-party webhook URLs and OAuth tokens are wiped or replaced with sinkholes so staging never calls customer endpoints."
      ]
    },
    {
      "stepTitle": "Run Air-Gapped Anonymization Pipeline",
      "actions": [
        "Restore production backup into an isolated, network-restricted staging-prep instance (never anonymize in-place on production).",
        "Apply deterministic salted hashing (e.g., HMAC/SHA-256) for emails/usernames so joins and uniqueness stay intact without reversibility, and nullify/replace raw secrets."
      ]
    },
    {
      "stepTitle": "Preserve Distributions and Vacuum",
      "actions": [
        "Keep foreign key IDs, timestamps, and tenant skew intact so EXPLAIN plans in staging reflect production.",
        "Run VACUUM FULL or pg_dump from the anonymized instance so deleted/original PII pages do not linger in free space."
      ]
    },
    {
      "stepTitle": "Build Idempotent Local/CI Seeders",
      "actions": [
        "Use fixed PRNG seeds and deterministic UUIDs/IDs with INSERT ... ON CONFLICT DO NOTHING/UPDATE.",
        "Reset sequence counters (setval) if explicit integer IDs are inserted during seeding."
      ]
    },
    {
      "stepTitle": "Verify Zero PII Leakage",
      "actions": [
        "Run automated assertions on the anonymized snapshot checking that no real email domains, phone patterns, or live webhook URLs remain.",
        "Verify all application smoke tests pass against the seeded/anonymized dataset."
      ]
    }
  ],
  "rules": [
    "Deterministic Pseudonymization: 'user_' || substr(encode(sha256((id || secret_salt)::bytea), 'hex'), 1, 12) || '@example.invalid' preserves uniqueness without exposing real emails.",
    "Safe Domain Rule: Always use .invalid or @example.com for synthesized emails so accidental mailers never deliver.",
    "Sequence Sync: After seeding explicit IDs, run SELECT setval(pg_get_serial_sequence('tbl', 'id'), COALESCE(MAX(id), 1)) FROM tbl;"
  ],
  "pitfalls": [
    "Running anonymization UPDATEs on a snapshot and shipping the raw disk without vacuuming/re-dumping, leaving original PII in dead tuples.",
    "Forgetting to scrub outbound webhook URLs, Slack tokens, or cron targets in staging, causing staging to spam real customers.",
    "Using non-idempotent seed scripts that fail or duplicate data on the second run."
  ],
  "checklist": [
    "PII & secret column classification matrix.",
    "Isolated anonymization SQL pipeline with .invalid email and webhook sinkholing.",
    "Idempotent, deterministic dev/CI seed script with sequence reset.",
    "Automated post-anonymization verification script."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
