#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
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
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
