# SecureVault AI

An encrypted personal & enterprise document vault combining **AES-256-GCM cryptography**, **SHA-256 integrity & deduplication**, **on-device OCR & PII classification**, **Sentence-BERT + FAISS semantic search**, **biometric/facial-landmark lock**, and **Isolation Forest behavioral anomaly detection**.

---

## Architecture

| Layer | Stack & Key Capabilities |
|---|---|
| **Backend (`backend/`)** | **FastAPI**, **SQLAlchemy (Async)** with automatic PostgreSQL-to-SQLite fallback, **AES-256-GCM + Argon2id**, **FAISS + `all-MiniLM-L6-v2`**, **Scikit-Learn Isolation Forest**, **OCR & PII Redaction** |
| **Mobile (`mobile/`)** | **Flutter** (`provider`, `dio`, `flutter_secure_storage`, `local_auth`, `google_mlkit_text_recognition`, `google_mlkit_face_detection`, `crypto`) with **REST + Local Device Vault Index** offline resilience |

---

## Key Features

- **Zero-Knowledge Cryptography & SHA-256 Engine**:
  - AES-256-GCM authenticated encryption on the backend.
  - Client-side `Sha256Service` (`mobile/lib/core/hash_service.dart`) with Isolate offloading for payloads > 512 KB, streaming file hashing, constant-time hash comparison (`fixedTimeEquals`), salted HMAC-SHA256 credential hashing, and content-addressable deduplication.
- **On-Device OCR & PII Detection**:
  - Extracts text from images and PDFs (`ClientOCRService` / `ocr_service.py`) and automatically classifies documents (`Identity`, `Financial`, `Medical`, `Educational`, `Legal`) while detecting & redacting Aadhaar, PAN, SSN, Credit Cards, Emails, and Phone numbers.
- **Individual Customer Profile & Directory**:
  - Dedicated `CustomerProfileScreen` (`mobile/lib/screens/customer_profile_screen.dart`) displaying customer KYC metadata, encrypted storage metrics, category breakdown, biometric enrollment status, security audit trail, profile editing, compliance certificate export, and a multi-customer directory switcher.
- **Hybrid Semantic Search**:
  - Dense vector search via FAISS + Sentence-BERT (`POST /api/v1/documents/search`) with an intelligent client-side semantic & Levenshtein fuzzy-matching fallback.
- **Biometric & Behavioral Security**:
  - Device fingerprint (`local_auth`) + Google ML Kit 468-point facial landmark verification (`BiometricService`).
  - Isolation Forest behavioral risk scoring (`POST /api/v1/security/telemetry`, `GET /api/v1/security/status`) for off-hours, burst-velocity, and unrecognized IP detection.
- **Time-Limited, Password-Protected Share Links**:
  - Burn-after-read share links (`POST /api/v1/documents/{doc_id}/share`, `GET /api/v1/share/{share_id}`).

---

## Project Structure

```text
securevault/
├── backend/
│   ├── app/
│   │   ├── api/endpoints.py          # FastAPI routes (Auth, Profiles, Documents, Search, Security)
│   │   ├── core/config.py            # App & storage settings
│   │   ├── core/security.py          # JWT & password hashing
│   │   ├── models/models.py          # SQLAlchemy async models & SQLite fallback
│   │   ├── schemas/schemas.py        # Pydantic request/response schemas
│   │   └── services/                 # Crypto, OCR, PII, FAISS Search, Isolation Forest
│   ├── requirements.txt
│   ├── test_backend.py               # Core crypto, PII, and Isolation Forest tests
│   └── test_full_e2e_and_acid.py     # Full E2E API + Database ACID property test suite
└── mobile/
    ├── lib/
    │   ├── core/                     # ApiService, Sha256Service, BiometricService, OCR, PII, Theme
    │   ├── models/models.dart        # VaultDocument, SearchResult, SecurityStats, CustomerProfile
    │   ├── providers/                # AuthProvider, VaultProvider, SecurityProvider
    │   └── screens/                  # Home, Vault, Search, Security, CustomerProfile, Biometrics
    ├── test/
    │   └── sha256_and_profile_test.dart
    └── pubspec.yaml
```

---

## Setup & Running

### 1. Backend (FastAPI)

```powershell
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

- If `DATABASE_URL` is not configured or unreachable, the backend automatically falls back to local SQLite (`backend/securevault.db`).

### 2. Mobile (Flutter)

```powershell
cd mobile
flutter pub get
flutter run
```

To build the release Android APK:

```powershell
cd mobile
flutter build apk --release
```

---

## Running Tests

### Backend End-to-End & ACID Property Tests
```powershell
backend\venv\Scripts\python.exe -u backend\test_full_e2e_and_acid.py
```
Covers all 10 API workflows (Auth, Upload + AES-256-GCM + SHA-256 deduplication, Multi-tenant isolation, Download, Redaction, Share links, Customer Profiles, Isolation Forest telemetry, Deletion) and verifies **Atomicity, Consistency, Isolation, and Durability (ACID)**.

### Mobile Unit Tests & Static Analysis
```powershell
cd mobile
flutter analyze
flutter test test/sha256_and_profile_test.dart
```
