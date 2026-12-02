import os
import sys
import uuid
import hashlib
import tempfile
import asyncio
from pathlib import Path
from datetime import datetime, timezone

# Ensure backend package is importable
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

# Force isolated temporary SQLite DB and vault dir BEFORE importing app modules
_TEST_DIR = Path(tempfile.mkdtemp(prefix="securevault_test_"))
_TEST_DB = _TEST_DIR / "test_acid_e2e.db"
os.environ["DATABASE_URL"] = f"sqlite+aiosqlite:///{_TEST_DB.as_posix()}"
os.environ["HF_HUB_OFFLINE"] = "1"

import httpx
from sqlalchemy import text, event
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from sqlalchemy.future import select

from app.core.config import settings
settings.VAULT_DIR = _TEST_DIR / "vault_storage"
settings.VAULT_DIR.mkdir(parents=True, exist_ok=True)
settings.FAISS_INDEX_DIR = _TEST_DIR / "faiss_index"
settings.FAISS_INDEX_DIR.mkdir(parents=True, exist_ok=True)
settings.DB_PATH = _TEST_DB
settings.DATABASE_URL = f"sqlite+aiosqlite:///{_TEST_DB.as_posix()}"

from app.main import app
from app.models.models import Base, User, Document, AuditLog, AnomalyAlert, init_db
import app.models.models as models_mod


async def run_e2e_api_tests():
    print("\n" + "=" * 70)
    print("PART 1: END-TO-END FEATURE & API TEST SUITE")
    print("=" * 70)

    await init_db()

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://testserver") as client:
        # 1. Root health check
        r = await client.get("/")
        assert r.status_code == 200, f"Root check failed: {r.text}"
        assert r.json()["status"] == "online"
        print("[PASS] 1. Root health endpoint (/): online")

        # 2. Register Customer A & Customer B
        cust_a_email = f"alice_{uuid.uuid4().hex[:6]}@securevault.ai"
        cust_b_email = f"bob_{uuid.uuid4().hex[:6]}@securevault.ai"

        r_reg_a = await client.post("/api/v1/auth/register", json={
            "email": cust_a_email,
            "password": "StrongPassword!123",
            "full_name": "Alice Mercer"
        })
        assert r_reg_a.status_code == 200, f"Register A failed: {r_reg_a.text}"
        token_a = r_reg_a.json()["access_token"]
        user_a_id = r_reg_a.json()["user_id"]

        r_reg_b = await client.post("/api/v1/auth/register", json={
            "email": cust_b_email,
            "password": "StrongPassword!456",
            "full_name": "Bob Vance"
        })
        assert r_reg_b.status_code == 200, f"Register B failed: {r_reg_b.text}"
        token_b = r_reg_b.json()["access_token"]
        user_b_id = r_reg_b.json()["user_id"]

        # Duplicate registration should fail with 400
        r_dup = await client.post("/api/v1/auth/register", json={
            "email": cust_a_email,
            "password": "AnotherPassword",
            "full_name": "Dup"
        })
        assert r_dup.status_code == 400
        print("[PASS] 2. Auth Registration & Duplicate Email Guard")

        # 3. Login tests (invalid vs valid)
        r_bad_login = await client.post("/api/v1/auth/login", json={
            "email": cust_a_email,
            "password": "WrongPassword",
            "client_ip": "127.0.0.1"
        })
        assert r_bad_login.status_code == 401

        r_good_login = await client.post("/api/v1/auth/login", json={
            "email": cust_a_email,
            "password": "StrongPassword!123",
            "client_ip": "127.0.0.1"
        })
        assert r_good_login.status_code == 200
        token_a = r_good_login.json()["access_token"]
        headers_a = {"Authorization": f"Bearer {token_a}"}
        headers_b = {"Authorization": f"Bearer {token_b}"}

        r_me = await client.get("/api/v1/auth/me", headers=headers_a)
        assert r_me.status_code == 200
        assert r_me.json()["email"] == cust_a_email
        print("[PASS] 3. Auth Login, Invalid Credentials Rejection & /auth/me")

        # 4. Document Upload + PII + AES-256-GCM + SHA-256 Deduplication
        sample_content = (
            b"CONFIDENTIAL TAX & KYC STATEMENT\n"
            b"Name: Alice Mercer\n"
            b"Aadhaar: 4829 1928 3921\n"
            b"PAN: ABCDE1234F\n"
            b"Email: alice@securevault.ai\n"
            b"Phone: +91-9876543210\n"
        )
        expected_sha256 = hashlib.sha256(sample_content).hexdigest()

        r_up1 = await client.post(
            "/api/v1/documents/upload",
            headers=headers_a,
            files={"file": ("Alice_Tax_KYC.txt", sample_content, "text/plain")}
        )
        assert r_up1.status_code == 200, f"Upload failed: {r_up1.text}"
        doc1 = r_up1.json()
        doc1_id = doc1["id"]
        assert doc1["sensitivity"] == "HIGH"
        assert doc1["content_hash"] == expected_sha256
        assert doc1["is_duplicate"] is False

        # Verify encrypted file on disk is NOT plaintext
        enc_path = settings.VAULT_DIR / f"{doc1_id}.enc"
        assert enc_path.exists(), "Encrypted file missing on disk!"
        assert b"4829 1928 3921" not in enc_path.read_bytes(), "Plaintext leaked to disk!"

        # Upload exact same file again -> SHA-256 deduplication hit
        r_up_dup = await client.post(
            "/api/v1/documents/upload",
            headers=headers_a,
            files={"file": ("Alice_Tax_KYC_Copy.txt", sample_content, "text/plain")}
        )
        assert r_up_dup.status_code == 200
        assert r_up_dup.json()["is_duplicate"] is True
        assert r_up_dup.json()["id"] == doc1_id
        print("[PASS] 4. Document Upload, AES-256-GCM Encryption, PII Detection & SHA-256 Deduplication")

        # 5. Multi-tenant isolation & Document List
        r_up_b = await client.post(
            "/api/v1/documents/upload",
            headers=headers_b,
            files={"file": ("Bob_Note.txt", b"Bob private medical report", "text/plain")}
        )
        assert r_up_b.status_code == 200

        r_list_a = await client.get("/api/v1/documents/", headers=headers_a)
        assert r_list_a.status_code == 200
        assert len(r_list_a.json()) == 1
        assert r_list_a.json()[0]["id"] == doc1_id

        # Customer B must NOT be able to download Customer A's document
        r_forbidden_dl = await client.get(f"/api/v1/documents/{doc1_id}/download", headers=headers_b)
        assert r_forbidden_dl.status_code == 404
        print("[PASS] 5. Multi-Tenant Document Isolation")

        # 6. Decrypted Download & Bit-Exact SHA-256 Integrity + Redacted Preview
        r_dl = await client.get(f"/api/v1/documents/{doc1_id}/download", headers=headers_a)
        assert r_dl.status_code == 200
        assert r_dl.content == sample_content
        assert hashlib.sha256(r_dl.content).hexdigest() == expected_sha256

        r_red = await client.get(f"/api/v1/documents/{doc1_id}/redacted", headers=headers_a)
        assert r_red.status_code == 200
        red_text = r_red.json()["redacted_text"]
        assert "4829 1928 3921" not in red_text
        assert "[AADHAAR_REDACTED]" in red_text
        assert "[PAN_CARD_REDACTED]" in red_text
        print("[PASS] 6. AES-256-GCM Decrypted Download & PII-Redacted Preview")

        # 7. Secure Share Link (Password + Burn-after-1-download)
        r_share = await client.post(
            f"/api/v1/documents/{doc1_id}/share",
            headers=headers_a,
            json={"expires_in_hours": 1, "password": "ShareSecret99", "max_downloads": 1}
        )
        assert r_share.status_code == 200
        share_id = r_share.json()["share_id"]

        r_share_bad = await client.get(f"/api/v1/share/{share_id}?password=wrong")
        assert r_share_bad.status_code == 401

        r_share_ok = await client.get(f"/api/v1/share/{share_id}?password=ShareSecret99")
        assert r_share_ok.status_code == 200
        assert r_share_ok.content == sample_content

        # Second access should be burned (410 Gone)
        r_share_burned = await client.get(f"/api/v1/share/{share_id}?password=ShareSecret99")
        assert r_share_burned.status_code == 410
        print("[PASS] 7. Secure Share Link (Password Guard + Burn-After-Read)")

        # 8. Customer Profile & Directory Endpoints
        r_prof = await client.get("/api/v1/users/profile", headers=headers_a)
        assert r_prof.status_code == 200
        prof = r_prof.json()
        assert prof["email"] == cust_a_email
        assert prof["total_documents"] == 1
        assert prof["high_sensitivity_count"] == 1

        r_upd = await client.put("/api/v1/users/profile", headers=headers_a, json={"full_name": "Alice M. Updated"})
        assert r_upd.status_code == 200
        assert r_upd.json()["full_name"] == "Alice M. Updated"

        r_custs = await client.get("/api/v1/users/customers", headers=headers_a)
        assert r_custs.status_code == 200
        assert len(r_custs.json()) >= 2

        r_prof_b = await client.get(f"/api/v1/users/{user_b_id}/profile", headers=headers_a)
        assert r_prof_b.status_code == 200
        assert r_prof_b.json()["email"] == cust_b_email
        print("[PASS] 8. Individual Customer Profile, Update & Directory")

        # 9. Security Telemetry (Isolation Forest Attack & Normalization)
        r_attack = await client.post("/api/v1/security/telemetry", headers=headers_a, json={
            "hour": 3.2,
            "access_frequency": 24.0,
            "ip_changed": True,
            "failed_attempts": 4,
            "high_sens_count": 5
        })
        assert r_attack.status_code == 200
        assert r_attack.json()["is_anomaly"] is True
        assert r_attack.json()["risk_score"] > 60

        r_sec_elevated = await client.get("/api/v1/security/status", headers=headers_a)
        assert r_sec_elevated.status_code == 200
        assert r_sec_elevated.json()["active_threat_level"] in ["ELEVATED", "CRITICAL"]

        r_norm = await client.post("/api/v1/security/telemetry", headers=headers_a, json={
            "hour": 14.5,
            "access_frequency": 2.0,
            "ip_changed": False,
            "failed_attempts": 0,
            "high_sens_count": 1
        })
        assert r_norm.status_code == 200
        assert r_norm.json()["is_anomaly"] is False

        r_sec_ok = await client.get("/api/v1/security/status", headers=headers_a)
        assert r_sec_ok.status_code == 200
        assert r_sec_ok.json()["active_threat_level"] == "OPTIMAL"
        print("[PASS] 9. Isolation Forest Security Telemetry & Threat Normalization")

        # 10. Document Deletion
        r_del = await client.delete(f"/api/v1/documents/{doc1_id}", headers=headers_a)
        assert r_del.status_code == 200
        assert not enc_path.exists(), "Encrypted file was not removed on delete!"
        r_list_after = await client.get("/api/v1/documents/", headers=headers_a)
        assert len(r_list_after.json()) == 0
        print("[PASS] 10. Document Deletion & Disk Cleanup")


async def run_acid_tests():
    print("\n" + "=" * 70)
    print("PART 2: DATABASE ACID PROPERTIES VERIFICATION")
    print("=" * 70)

    acid_db = _TEST_DIR / "acid_check.db"
    acid_url = f"sqlite+aiosqlite:///{acid_db.as_posix()}"
    acid_engine = create_async_engine(acid_url, echo=False)

    # Enable SQLite Foreign Key enforcement on every connection
    @event.listens_for(acid_engine.sync_engine, "connect")
    def _set_sqlite_pragma(dbapi_connection, connection_record):
        cursor = dbapi_connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    AcidSession = sessionmaker(acid_engine, class_=AsyncSession, expire_on_commit=False)

    async with acid_engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    # --- A: ATOMICITY ---
    atomic_uid = f"atomic-{uuid.uuid4().hex[:8]}"
    atomic_doc_id = f"atomic-doc-{uuid.uuid4().hex[:8]}"
    try:
        async with AcidSession() as session:
            async with session.begin():
                session.add(User(
                    id=atomic_uid,
                    email=f"{atomic_uid}@acid.test",
                    hashed_password="hash",
                    full_name="Atomic User"
                ))
                await session.flush()
                session.add(Document(
                    id=atomic_doc_id,
                    user_id=atomic_uid,
                    original_name="atomic.pdf",
                    encrypted_filename="atomic.enc",
                    file_size=128,
                    mime_type="application/pdf"
                ))
                await session.flush()
                raise RuntimeError("Simulated mid-transaction crash!")
    except RuntimeError:
        pass

    async with AcidSession() as verify_sess:
        u_res = await verify_sess.execute(select(User).where(User.id == atomic_uid))
        d_res = await verify_sess.execute(select(Document).where(Document.id == atomic_doc_id))
        assert u_res.scalars().first() is None, "Atomicity violated: partial User persisted!"
        assert d_res.scalars().first() is None, "Atomicity violated: partial Document persisted!"
    print("[PASS] A - Atomicity: Mid-transaction failure rolled back all writes (0 partial records).")

    # --- C: CONSISTENCY ---
    cons_uid = f"cons-{uuid.uuid4().hex[:8]}"
    cons_email = f"{cons_uid}@acid.test"
    async with AcidSession() as session:
        session.add(User(id=cons_uid, email=cons_email, hashed_password="h", full_name="Cons User"))
        await session.commit()

    # 1) Unique email constraint violation
    unique_violated = False
    try:
        async with AcidSession() as session:
            session.add(User(id=f"dup-{uuid.uuid4().hex[:8]}", email=cons_email, hashed_password="h", full_name="Dup"))
            await session.commit()
    except IntegrityError:
        unique_violated = True
    assert unique_violated, "Consistency violated: duplicate email allowed!"

    # 2) Foreign key constraint violation
    fk_violated = False
    try:
        async with AcidSession() as session:
            session.add(Document(
                id=f"orphan-{uuid.uuid4().hex[:8]}",
                user_id="non-existent-user-id",
                original_name="orphan.txt",
                encrypted_filename="orphan.enc",
                file_size=10,
                mime_type="text/plain"
            ))
            await session.commit()
    except IntegrityError:
        fk_violated = True
    assert fk_violated, "Consistency violated: orphan Document without valid User allowed!"
    print("[PASS] C - Consistency: Unique email and Foreign Key constraints strictly enforced.")

    # --- I: ISOLATION ---
    iso_uid = f"iso-{uuid.uuid4().hex[:8]}"
    sess1 = AcidSession()
    sess2 = AcidSession()
    try:
        await sess1.begin()
        sess1.add(User(id=iso_uid, email=f"{iso_uid}@acid.test", hashed_password="h", full_name="Iso User"))
        await sess1.flush()  # Flushed in sess1, NOT committed yet

        # Concurrent session 2 must NOT see uncommitted data (no dirty read)
        res_before = await sess2.execute(select(User).where(User.id == iso_uid))
        assert res_before.scalars().first() is None, "Isolation violated: dirty read of uncommitted User!"

        await sess1.commit()
        await sess2.commit()

        # After commit, a fresh read sees the committed record
        async with AcidSession() as sess3:
            res_after = await sess3.execute(select(User).where(User.id == iso_uid))
            assert res_after.scalars().first() is not None, "Committed record not visible!"
    finally:
        await sess1.close()
        await sess2.close()
    print("[PASS] I - Isolation: Uncommitted writes invisible to concurrent sessions (no dirty reads).")

    # --- D: DURABILITY ---
    dur_uid = f"dur-{uuid.uuid4().hex[:8]}"
    async with AcidSession() as session:
        session.add(User(id=dur_uid, email=f"{dur_uid}@acid.test", hashed_password="h", full_name="Durable User"))
        await session.commit()

    # Completely dispose engine and reopen a brand-new engine from disk
    await acid_engine.dispose()

    reopened_engine = create_async_engine(acid_url, echo=False)
    ReopenedSession = sessionmaker(reopened_engine, class_=AsyncSession, expire_on_commit=False)
    async with ReopenedSession() as session:
        res_dur = await session.execute(select(User).where(User.id == dur_uid))
        found = res_dur.scalars().first()
        assert found is not None and found.full_name == "Durable User", "Durability violated!"
    await reopened_engine.dispose()
    print("[PASS] D - Durability: Committed data survived full engine disposal and disk reload.")


async def main():
    await run_e2e_api_tests()
    await run_acid_tests()
    print("\n" + "=" * 70)
    print("ALL END-TO-END FEATURE TESTS & ACID PROPERTY CHECKS PASSED!")
    print("=" * 70)

if __name__ == "__main__":
    asyncio.run(main())
