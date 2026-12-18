---
name: sql-data-seeding-anonymization
description: >-
  Use when: Onboarding developers with realistic, reproducible local/CI databases without copying raw production PII. Builds idempotent, deterministic development seeds and safe production-to-staging PII anonymization pipelines that preserve referential integrity and data distributions. Produces: PII & secret column classification matrix. | Kích hoạt khi cần: Tạo Dữ liệu Mẫu Tất định và Ẩn danh Hóa PII từ Production - Xây dựng dữ liệu seed phát triển idempotent tất định và luồng ẩn danh hóa PII từ production sang staging vẫn giữ nguyên toàn vẹn tham chiếu và phân phối dữ liệu..
---

# Deterministic Database Seeding and Production PII Anonymization (Tạo Dữ liệu Mẫu Tất định và Ẩn danh Hóa PII từ Production)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Database & SQL Engineering | **Repository:** `vbc-official/sql-data-seeding-anonymization`
> **VI Summary:** Xây dựng dữ liệu seed phát triển idempotent tất định và luồng ẩn danh hóa PII từ production sang staging vẫn giữ nguyên toàn vẹn tham chiếu và phân phối dữ liệu.

## 1. When to Use / Khi nào kích hoạt
- Onboarding developers with realistic, reproducible local/CI databases without copying raw production PII.
- Refreshing staging environments from production snapshots to debug performance or schema migrations.
- Ensuring seed scripts can run repeatedly without duplicating rows or breaking sequences.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Never copy raw production PII (emails, names, phones, tokens, payment IDs) into developer laptops or lower environments.
- Preserve structural properties (row counts, skew, NULL ratios, foreign keys) during anonymization so staging query plans match production.
- Make all seed scripts idempotent (ON CONFLICT DO NOTHING / DO UPDATE) and deterministic (fixed PRNG seed).

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Schema & PII Inventory** | List of tables and columns containing PII, secrets, API keys, or webhooks. |
| **Target Environment** | Local dev/CI minimal seed vs full-scale anonymized staging snapshot. |
| **Referential & Statistical Needs** | Foreign keys, unique constraints, and cardinality skew to preserve. |
| **Tooling** | PostgreSQL anonymizer / SQL scripts, pg_dump, or TypeScript/Python seeders. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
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

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Deterministic Pseudonymization: 'user_' || substr(encode(sha256((id || secret_salt)::bytea), 'hex'), 1, 12) || '@example.invalid' preserves uniqueness without exposing real emails.
- Safe Domain Rule: Always use .invalid or @example.com for synthesized emails so accidental mailers never deliver.
- Sequence Sync: After seeding explicit IDs, run SELECT setval(pg_get_serial_sequence('tbl', 'id'), COALESCE(MAX(id), 1)) FROM tbl;

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Running anonymization UPDATEs on a snapshot and shipping the raw disk without vacuuming/re-dumping, leaving original PII in dead tuples.
- [!] Forgetting to scrub outbound webhook URLs, Slack tokens, or cron targets in staging, causing staging to spam real customers.
- [!] Using non-idempotent seed scripts that fail or duplicate data on the second run.

### Verification Checklist
- [ ] PII & secret column classification matrix.
- [ ] Isolated anonymization SQL pipeline with .invalid email and webhook sinkholing.
- [ ] Idempotent, deterministic dev/CI seed script with sequence reset.
- [ ] Automated post-anonymization verification script.
