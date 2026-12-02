import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:securevault_app/core/hash_service.dart';
import 'package:securevault_app/models/models.dart';

void main() {
  group('Sha256Service Cryptographic Tests', () {
    test('Computes deterministic 64-char SHA-256 digest and verifies integrity', () {
      final payload = utf8.encode('Aadhaar: 4829 1928 3921 | PAN: ABCDE1234F');
      final hash = Sha256Service.computeHashSync(payload);

      expect(hash.length, 64);
      expect(Sha256Service.verifyIntegritySync(payload, hash), isTrue);

      final tampered = List<int>.from(payload)..[0] ^= 0xFF;
      expect(Sha256Service.verifyIntegritySync(tampered, hash), isFalse);
    });

    test('Constant-time comparison prevents timing leaks', () {
      expect(Sha256Service.fixedTimeEquals('abc123', 'abc123'), isTrue);
      expect(Sha256Service.fixedTimeEquals('abc123', 'abc124'), isFalse);
      expect(Sha256Service.fixedTimeEquals('abc', 'abcd'), isFalse);
    });

    test('Salted HMAC-SHA256 produces different hashes for different salts', () {
      final h1 = Sha256Service.deriveSaltedHash('SecretPass123', 'alice@securevault.ai');
      final h2 = Sha256Service.deriveSaltedHash('SecretPass123', 'bob@securevault.ai');
      expect(h1.length, 64);
      expect(h1, isNot(equals(h2)));
    });

    test('Tamper-evident audit log chaining', () {
      final c1 = Sha256Service.chainAuditLog(
        previousHash: '0' * 64,
        action: 'LOGIN_SUCCESS',
        timestamp: '2026-12-01T10:00:00Z',
        userId: 'user-1',
      );
      final c2 = Sha256Service.chainAuditLog(
        previousHash: c1,
        action: 'UPLOAD_LOCAL_VAULT',
        timestamp: '2026-12-01T10:01:00Z',
        userId: 'user-1',
      );
      expect(c1.length, 64);
      expect(c2.length, 64);
      expect(c1, isNot(equals(c2)));
    });

    test('Formatting helpers format 64-char hashes cleanly', () {
      final hash = 'a' * 64;
      expect(Sha256Service.formatDisplay(hash), 'aaaaaaaa...aaaaaaaa');
      expect(Sha256Service.formatBlocks(hash).split(' ').length, 8);
    });
  });

  group('CustomerProfile & VaultDocument Model Tests', () {
    test('CustomerProfile parses JSON and computes initials and storage', () {
      final profile = CustomerProfile.fromJson({
        'id': 'cust-101',
        'email': 'alice.mercer@securevault.ai',
        'full_name': 'Alice Mercer',
        'total_documents': 3,
        'total_storage_bytes': 1572864, // 1.5 MB
        'high_sensitivity_count': 2,
        'category_breakdown': {'Identity': 1, 'Financial': 2},
        'threat_level': 'OPTIMAL',
        'risk_score': 8,
        'biometrics_enrolled': {'fingerprint': true, 'face_id': false},
      });

      expect(profile.initials, 'AM');
      expect(profile.formattedStorage, '1.50 MB');
      expect(profile.categoryBreakdown['Financial'], 2);
      expect(profile.biometricsEnrolled['fingerprint'], isTrue);
    });

    test('VaultDocument parses content_hash and is_duplicate', () {
      final doc = VaultDocument.fromJson({
        'id': 'doc-1',
        'user_id': 'cust-101',
        'original_name': 'Passport.pdf',
        'file_size': 2048,
        'mime_type': 'application/pdf',
        'category': 'Identity',
        'sensitivity': 'HIGH',
        'content_hash': 'b' * 64,
        'is_duplicate': true,
      });

      expect(doc.formattedSize, '2.0 KB');
      expect(doc.contentHash, 'b' * 64);
      expect(doc.isDuplicate, isTrue);
    });
  });
}
