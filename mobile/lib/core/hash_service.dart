import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Top-level worker function required for background Isolate execution via [compute].
String _hashBytesWorker(List<int> bytes) {
  return sha256.convert(bytes).toString();
}

/// Cryptographic SHA-256 Engine for SecureVault.
///
/// Provides:
/// 1. Asynchronous non-blocking hashing for large files (via background Isolates).
/// 2. Streaming file hashing without loading massive files into RAM.
/// 3. Bit-exact cryptographic integrity validation & constant-time comparison.
/// 4. Salted HMAC-SHA256 derivation to prevent rainbow-table brute-forcing.
/// 5. Tamper-evident hash chaining for local audit logs.
class Sha256Service {
  Sha256Service._();

  /// Computes the 64-character hexadecimal SHA-256 digest of [bytes].
  ///
  /// For payloads larger than 512 KB, computation is automatically offloaded
  /// to a background Isolate to preserve 60/120 FPS UI smoothness.
  static Future<String> computeHash(List<int> bytes) async {
    if (bytes.length > 512 * 1024 && !kIsWeb) {
      return await compute(_hashBytesWorker, bytes);
    }
    return _hashBytesWorker(bytes);
  }

  /// Synchronous fast-path for small byte buffers (< 512 KB).
  static String computeHashSync(List<int> bytes) {
    return _hashBytesWorker(bytes);
  }

  /// Computes the SHA-256 hash of a file using chunked streams.
  /// Does not load the entire file into memory at once.
  static Future<String> computeFileStreamHash(File file) async {
    if (!await file.exists()) {
      throw FileSystemException("File does not exist for SHA-256 calculation", file.path);
    }
    final digest = await file.openRead().transform(sha256).first;
    return digest.toString();
  }

  /// Computes SHA-256 digest of a UTF-8 string.
  static String computeStringHash(String text) {
    return sha256.convert(utf8.encode(text)).toString();
  }

  /// Cryptographic Constant-Time String Comparison.
  /// Prevents side-channel timing attacks when validating cryptographic hashes.
  static bool fixedTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    int result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }

  /// Validates [bytes] against an [expectedSha256] seal.
  /// Returns `true` if and only if the payload matches with 100% bit-exact fidelity.
  static Future<bool> verifyIntegrity(List<int> bytes, String? expectedSha256) async {
    if (expectedSha256 == null || expectedSha256.trim().isEmpty) return false;
    final calculated = await computeHash(bytes);
    return fixedTimeEquals(calculated.toLowerCase().trim(), expectedSha256.toLowerCase().trim());
  }

  /// Synchronous integrity check for small buffers.
  static bool verifyIntegritySync(List<int> bytes, String? expectedSha256) {
    if (expectedSha256 == null || expectedSha256.trim().isEmpty) return false;
    final calculated = computeHashSync(bytes);
    return fixedTimeEquals(calculated.toLowerCase().trim(), expectedSha256.toLowerCase().trim());
  }

  /// Salted HMAC-SHA256 derivation.
  ///
  /// Replaces raw unsalted SHA-256 for password verification and credential hashing,
  /// preventing dictionary and rainbow table cracking.
  static String deriveSaltedHash(String input, String salt) {
    final hmac = Hmac(sha256, utf8.encode(salt));
    return hmac.convert(utf8.encode(input)).toString();
  }

  /// Computes a chained tamper-evident hash for audit log verification.
  ///
  /// `chainHash = SHA-256(prevHash + ":" + action + ":" + timestamp + ":" + userId)`
  static String chainAuditLog({
    required String previousHash,
    required String action,
    required String timestamp,
    required String userId,
    Map<String, dynamic>? details,
  }) {
    final canonicalString = '$previousHash|$action|$timestamp|$userId|${jsonEncode(details ?? {})}';
    return sha256.convert(utf8.encode(canonicalString)).toString();
  }

  /// Formats a 64-character SHA-256 hash for UI display (e.g., `e3b0c442...855`).
  static String formatDisplay(String? hash, {int prefix = 8, int suffix = 8}) {
    if (hash == null || hash.isEmpty) return "NO-SEAL";
    final clean = hash.trim();
    if (clean.length <= prefix + suffix) return clean;
    return '${clean.substring(0, prefix)}...${clean.substring(clean.length - suffix)}';
  }

  /// Formats a 64-character SHA-256 hash into 8-character blocks separated by spaces
  /// for easier human visual verification (e.g. `e3b0c442 98fc1c14 9afbf4c8...`).
  static String formatBlocks(String? hash) {
    if (hash == null || hash.isEmpty) return "NO-SEAL";
    final clean = hash.replaceAll(RegExp(r'[^a-fA-F0-9]'), '');
    final chunks = <String>[];
    for (int i = 0; i < clean.length; i += 8) {
      final end = (i + 8 < clean.length) ? i + 8 : clean.length;
      chunks.add(clean.substring(i, end));
    }
    return chunks.join(' ');
  }
}
