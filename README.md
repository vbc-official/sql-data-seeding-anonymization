# Deterministic Database Seeding and Production PII Anonymization (Tạo Dữ liệu Mẫu Tất định và Ẩn danh Hóa PII từ Production)

> **Category / Danh mục:** Database & SQL Engineering | **Repository:** `vbc-official/sql-data-seeding-anonymization` | **License:** MIT

- **EN:** Builds idempotent, deterministic development seeds and safe production-to-staging PII anonymization pipelines that preserve referential integrity and data distributions.
- **VI:** **Tạo Dữ liệu Mẫu Tất định và Ẩn danh Hóa PII từ Production** - Xây dựng dữ liệu seed phát triển idempotent tất định và luồng ẩn danh hóa PII từ production sang staging vẫn giữ nguyên toàn vẹn tham chiếu và phân phối dữ liệu.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Deterministic Database Seeding and Production PII Anonymization** (**Tạo Dữ liệu Mẫu Tất định và Ẩn danh Hóa PII từ Production**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Onboarding developers with realistic, reproducible local/CI databases without copying raw production PII.
- Refreshing staging environments from production snapshots to debug performance or schema migrations.
- Ensuring seed scripts can run repeatedly without duplicating rows or breaking sequences.

**Sample Prompts (EN / VI):**
- *"Use `sql-data-seeding-anonymization` to execute Deterministic Database Seeding and Production PII Anonymization for my current project."*
- *"Áp dụng skill `sql-data-seeding-anonymization` (Tạo Dữ liệu Mẫu Tất định và Ẩn danh Hóa PII từ Production) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Deterministic Database Seeding and Production PII Anonymization."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Never copy raw production PII (emails, names, phones, tokens, payment IDs) into developer laptops or lower environments.
- Preserve structural properties (row counts, skew, NULL ratios, foreign keys) during anonymization so staging query plans match production.
- Make all seed scripts idempotent (ON CONFLICT DO NOTHING / DO UPDATE) and deterministic (fixed PRNG seed).

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Schema & PII Inventory** | List of tables and columns containing PII, secrets, API keys, or webhooks. |
| **Target Environment** | Local dev/CI minimal seed vs full-scale anonymized staging snapshot. |
| **Referential & Statistical Needs** | Foreign keys, unique constraints, and cardinality skew to preserve. |
| **Tooling** | PostgreSQL anonymizer / SQL scripts, pg_dump, or TypeScript/Python seeders. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Schema & PII Inventory": "<List of tables and columns containing PII, secre>",
  "Target Environment": "<Local dev/CI minimal seed vs full-scale anonymiz>",
  "Referential & Statistical Needs": "<Foreign keys, unique constraints, and cardinalit>",
  "Tooling": "<PostgreSQL anonymizer / SQL scripts, pg_dump, or>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Classify PII and Secret Columns
  - Inventory every column across all tables and tag Direct PII (email, phone, SSN), Indirect PII (IP, DOB, zip), and Credentials/Webhooks (tokens, callback URLs).
  - Ensure third-party webhook URLs and OAuth tokens are wiped or replaced with sinkholes so staging never calls customer endpoints.

### Step 2: Run Air-Gapped Anonymization Pipeline
  - Restore production backup into an isolated, network-restricted staging-prep instance (never anonymize in-place on production).
  - Apply deterministic salted hashing (e.g., HMAC/SHA-256) for emails/usernames so joins and uniqueness stay intact without reversibility, and nullify/replace raw secrets.

### Step 3: Preserve Distributions and Vacuum
  - Keep foreign key IDs, timestamps, and tenant skew intact so EXPLAIN plans in staging reflect production.
  - Run VACUUM FULL or pg_dump from the anonymized instance so deleted/original PII pages do not linger in free space.

### Step 4: Build Idempotent Local/CI Seeders
  - Use fixed PRNG seeds and deterministic UUIDs/IDs with INSERT ... ON CONFLICT DO NOTHING/UPDATE.
  - Reset sequence counters (setval) if explicit integer IDs are inserted during seeding.

### Step 5: Verify Zero PII Leakage
  - Run automated assertions on the anonymized snapshot checking that no real email domains, phone patterns, or live webhook URLs remain.
  - Verify all application smoke tests pass against the seeded/anonymized dataset.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Deterministic Pseudonymization: 'user_' || substr(encode(sha256((id || secret_salt)::bytea), 'hex'), 1, 12) || '@example.invalid' preserves uniqueness without exposing real emails.
- Safe Domain Rule: Always use .invalid or @example.com for synthesized emails so accidental mailers never deliver.
- Sequence Sync: After seeding explicit IDs, run SELECT setval(pg_get_serial_sequence('tbl', 'id'), COALESCE(MAX(id), 1)) FROM tbl;

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Running anonymization UPDATEs on a snapshot and shipping the raw disk without vacuuming/re-dumping, leaving original PII in dead tuples.
- [!] Forgetting to scrub outbound webhook URLs, Slack tokens, or cron targets in staging, causing staging to spam real customers.
- [!] Using non-idempotent seed scripts that fail or duplicate data on the second run.

### Verification Checklist
- [ ] PII & secret column classification matrix.
- [ ] Isolated anonymization SQL pipeline with .invalid email and webhook sinkholing.
- [ ] Idempotent, deterministic dev/CI seed script with sequence reset.
- [ ] Automated post-anonymization verification script.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/sql-data-seeding-anonymization.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\sql-data-seeding-anonymization` (Windows) or `~/.gemini/config/plugins/sql-data-seeding-anonymization` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/sql-data-seeding-anonymization/` into `.agents/skills/sql-data-seeding-anonymization` or `.claude/skills/sql-data-seeding-anonymization`.

### Repository Layout / Cấu trúc tệp
```text
sql-data-seeding-anonymization/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/sql-data-seeding-anonymization/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
