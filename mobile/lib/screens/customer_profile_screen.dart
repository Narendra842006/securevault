import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/vault_provider.dart';
import '../providers/security_provider.dart';
import 'biometric_setup_screen.dart';

class CustomerProfileScreen extends StatefulWidget {
  final String? customerId;
  final bool isModal;

  const CustomerProfileScreen({
    super.key,
    this.customerId,
    this.isModal = false,
  });

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  String? _selectedCustomerId;

  @override
  void initState() {
    super.initState();
    _selectedCustomerId = widget.customerId;
    Future.microtask(() => _loadData());
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    if (_selectedCustomerId != null && _selectedCustomerId!.isNotEmpty) {
      await auth.selectIndividualCustomer(_selectedCustomerId!);
    } else {
      await auth.fetchCurrentProfile();
    }
    await auth.fetchAllCustomers();
  }

  void _showCustomerDirectorySheet(BuildContext context, AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.70,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: const BoxDecoration(
            color: VaultTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: VaultTheme.textMuted.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.badge_outlined, color: VaultTheme.primaryCyan, size: 22),
                      SizedBox(width: 8),
                      Text(
                        "Customer Directory",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: VaultTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: VaultTheme.primaryCyan.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      "${auth.allCustomers.length} Customers",
                      style: const TextStyle(
                        color: VaultTheme.primaryCyan,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                "Select any individual customer to inspect their dedicated profile, encrypted vault assets, and security metrics.",
                style: TextStyle(fontSize: 12, color: VaultTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: auth.allCustomers.isEmpty
                    ? const Center(
                        child: Text(
                          "No customer accounts loaded.",
                          style: TextStyle(color: VaultTheme.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        itemCount: auth.allCustomers.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, i) {
                          final cust = auth.allCustomers[i];
                          final isCurrent = (_selectedCustomerId == null && cust.id == auth.currentProfile?.id) ||
                              (_selectedCustomerId == cust.id);

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.pop(ctx);
                              setState(() {
                                _selectedCustomerId = cust.id;
                              });
                              _loadData();
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? VaultTheme.primaryCyan.withValues(alpha: 0.08)
                                    : VaultTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isCurrent
                                      ? VaultTheme.primaryCyan
                                      : VaultTheme.surfaceBorder,
                                  width: isCurrent ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: isCurrent
                                        ? VaultTheme.primaryCyan
                                        : VaultTheme.surfaceBorder,
                                    child: Text(
                                      cust.initials,
                                      style: TextStyle(
                                        color: isCurrent ? Colors.white : VaultTheme.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                cust.fullName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: VaultTheme.textPrimary,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (isCurrent) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                                decoration: BoxDecoration(
                                                  color: VaultTheme.primaryCyan,
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: const Text(
                                                  "ACTIVE",
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          cust.email,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: VaultTheme.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(
                                              "${cust.totalDocuments} Vault Files",
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: VaultTheme.primaryCyan,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const Text(" • ", style: TextStyle(color: VaultTheme.textMuted)),
                                            Text(
                                              "Joined ${DateFormat('MMM yyyy').format(cust.createdAt)}",
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: VaultTheme.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right,
                                    color: VaultTheme.textMuted,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_selectedCustomerId != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedCustomerId = null;
                        });
                        _loadData();
                      },
                      icon: const Icon(Icons.person, size: 16, color: VaultTheme.primaryCyan),
                      label: const Text(
                        "Return to My Profile",
                        style: TextStyle(color: VaultTheme.primaryCyan, fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: VaultTheme.primaryCyan),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showEditProfileDialog(BuildContext context, CustomerProfile profile, AuthProvider auth) {
    final nameCtrl = TextEditingController(text: profile.fullName);
    final phoneCtrl = TextEditingController(text: profile.phone);
    final orgCtrl = TextEditingController(text: profile.organization);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VaultTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.edit_note, color: VaultTheme.primaryCyan, size: 24),
            SizedBox(width: 8),
            Text(
              "Edit Customer Profile",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: "Customer Full Name",
                  prefixIcon: const Icon(Icons.person_outline, size: 20),
                  filled: true,
                  fillColor: VaultTheme.surfaceElevated,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                decoration: InputDecoration(
                  labelText: "Contact Phone",
                  prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                  filled: true,
                  fillColor: VaultTheme.surfaceElevated,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: orgCtrl,
                decoration: InputDecoration(
                  labelText: "Organization / Company",
                  prefixIcon: const Icon(Icons.business_outlined, size: 20),
                  filled: true,
                  fillColor: VaultTheme.surfaceElevated,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              if (newName.isNotEmpty) {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(ctx);
                final success = await auth.updateProfile(
                  fullName: newName,
                  phone: phoneCtrl.text.trim(),
                  organization: orgCtrl.text.trim(),
                );
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? "Customer profile updated successfully!"
                            : "Profile update failed.",
                      ),
                      backgroundColor: success ? VaultTheme.statusSafe : VaultTheme.statusDanger,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: VaultTheme.primaryCyan,
              foregroundColor: Colors.white,
            ),
            child: const Text("Save Changes", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showExportCertificateDialog(BuildContext context, CustomerProfile profile) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VaultTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.verified_user_outlined, color: VaultTheme.statusSafe, size: 22),
            SizedBox(width: 8),
            Text("Vault Verification Certificate", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Zero-Knowledge Cryptographic Compliance Report:",
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: VaultTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VaultTheme.surfaceBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Customer: ${profile.fullName}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  Text("Vault ID: ${profile.id}", style: const TextStyle(fontSize: 11, color: VaultTheme.textSecondary)),
                  Text("Encryption: AES-256-GCM Hardware Seal", style: const TextStyle(fontSize: 11, color: VaultTheme.statusSafe, fontWeight: FontWeight.w600)),
                  Text("Assets: ${profile.totalDocuments} Encrypted Documents (${profile.formattedStorage})", style: const TextStyle(fontSize: 11, color: VaultTheme.textSecondary)),
                  Text("KYC Status: ${profile.kycStatus} • ISO/IEC 27001", style: const TextStyle(fontSize: 11, color: VaultTheme.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Close"),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              Clipboard.setData(ClipboardData(
                text: "SECUREVAULT CERTIFICATE\nCustomer: ${profile.fullName}\nVault ID: ${profile.id}\nStatus: ${profile.kycStatus}\nEncrypted Storage: ${profile.formattedStorage}\nHardware Key: AES-256-GCM verified.",
              ));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Audit certificate copied to clipboard!"),
                  backgroundColor: VaultTheme.statusSafe,
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 16, color: Colors.white),
            label: const Text("Copy Audit Certificate", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(backgroundColor: VaultTheme.primaryCyan),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isViewingOther = _selectedCustomerId != null && _selectedCustomerId != auth.currentProfile?.id;
    final profile = isViewingOther
        ? (auth.selectedCustomerProfile ?? auth.currentProfile)
        : (auth.currentProfile ??
            CustomerProfile(
              id: 'local-user',
              email: auth.userEmail,
              fullName: auth.userName,
              phone: '+1 (555) 234-5678',
              organization: 'SecureVault Zero-Knowledge Cloud',
              createdAt: DateTime.now().subtract(const Duration(days: 30)),
            ));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isViewingOther ? "Customer Profile: ${profile?.fullName ?? 'User'}" : "Individual Customer Profile",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: widget.isModal
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.group_outlined, color: VaultTheme.primaryCyan),
            tooltip: "Customer Directory / Switch Customer",
            onPressed: () => _showCustomerDirectorySheet(context, auth),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: VaultTheme.textSecondary),
            tooltip: "Refresh Profile",
            onPressed: _loadData,
          ),
        ],
      ),
      body: auth.isProfileLoading && profile == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isViewingOther)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: VaultTheme.primaryCyan.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: VaultTheme.primaryCyan.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.admin_panel_settings_outlined, color: VaultTheme.primaryCyan, size: 18),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                "Viewing individual customer profile in Directory mode.",
                                style: TextStyle(fontSize: 12, color: VaultTheme.primaryCyan, fontWeight: FontWeight.w600),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _selectedCustomerId = null;
                                });
                                _loadData();
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                minimumSize: Size.zero,
                              ),
                              child: const Text("My Profile", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: VaultTheme.primaryCyan)),
                            ),
                          ],
                        ),
                      ),

                    // 1. Customer Hero Profile Card
                    _buildHeroCustomerCard(context, profile!, auth, isViewingOther),
                    const SizedBox(height: 18),

                    // 2. Customer Key Performance & Vault Metrics Grid
                    _buildMetricsGrid(context, profile),
                    const SizedBox(height: 18),

                    // 3. Document Category Breakdown for this Customer
                    _buildCategoryDistributionCard(context, profile),
                    const SizedBox(height: 18),

                    // 4. Hardware Encryption & Security Posture Card
                    _buildSecurityPostureCard(context, profile, auth),
                    const SizedBox(height: 18),

                    // 5. Customer KYC & Identity Information
                    _buildKycDetailsCard(context, profile),
                    const SizedBox(height: 18),

                    // 6. Recent Customer Activity Audit Trail
                    _buildRecentActivityCard(context, profile),
                    const SizedBox(height: 24),

                    // 7. Profile Actions Footer
                    _buildActionFooter(context, profile, auth, isViewingOther),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeroCustomerCard(
    BuildContext context,
    CustomerProfile profile,
    AuthProvider auth,
    bool isViewingOther,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: VaultTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VaultTheme.surfaceBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar with badge
              Stack(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: VaultTheme.primaryCyan,
                    child: Text(
                      profile.initials,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: VaultTheme.statusSafe,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            profile.fullName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: VaultTheme.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isViewingOther)
                          InkWell(
                            onTap: () => _showEditProfileDialog(context, profile, auth),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: VaultTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: VaultTheme.surfaceBorder),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.edit, size: 12, color: VaultTheme.primaryCyan),
                                  SizedBox(width: 4),
                                  Text(
                                    "Edit",
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: VaultTheme.primaryCyan,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.email,
                      style: const TextStyle(
                        fontSize: 13,
                        color: VaultTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Customer ID Chip with Copy
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: profile.id));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Customer ID copied: ${profile.id}"),
                            backgroundColor: VaultTheme.primaryCyan,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: VaultTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: VaultTheme.surfaceBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.fingerprint, size: 12, color: VaultTheme.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              "ID: ${profile.id.length > 16 ? '${profile.id.substring(0, 16)}...' : profile.id}",
                              style: const TextStyle(
                                fontSize: 10,
                                fontFamily: 'monospace',
                                color: VaultTheme.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.copy, size: 10, color: VaultTheme.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: VaultTheme.surfaceBorder, height: 1),
          const SizedBox(height: 12),
          // Tier & Status row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified, size: 15, color: VaultTheme.statusSafe),
                  const SizedBox(width: 6),
                  Text(
                    profile.kycStatus,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: VaultTheme.statusSafe,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: VaultTheme.primaryCyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  profile.accountTier,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: VaultTheme.primaryCyan,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(BuildContext context, CustomerProfile profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Customer Vault Metrics",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: VaultTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                icon: Icons.folder_outlined,
                title: "Documents",
                value: "${profile.totalDocuments}",
                subtitle: "Encrypted Files",
                accentColor: VaultTheme.primaryCyan,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricTile(
                icon: Icons.cloud_outlined,
                title: "Vault Storage",
                value: profile.formattedStorage,
                subtitle: "AES-256 Payload",
                accentColor: VaultTheme.secondaryBlue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                icon: Icons.shield_outlined,
                title: "PII Protected",
                value: "${profile.highSensitivityCount}",
                subtitle: "High Sensitivity",
                accentColor: profile.highSensitivityCount > 0
                    ? VaultTheme.statusWarning
                    : VaultTheme.statusSafe,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricTile(
                icon: Icons.security,
                title: "Security Rating",
                value: profile.threatLevel,
                subtitle: "Risk Score: ${profile.riskScore}",
                accentColor: profile.threatLevel == "CRITICAL"
                    ? VaultTheme.statusDanger
                    : (profile.threatLevel == "ELEVATED"
                        ? VaultTheme.statusWarning
                        : VaultTheme.statusSafe),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VaultTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VaultTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  color: VaultTheme.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(icon, size: 16, color: accentColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 10,
              color: VaultTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDistributionCard(BuildContext context, CustomerProfile profile) {
    final cats = profile.categoryBreakdown;

    final knownCats = [
      {"name": "Identity", "color": const Color(0xFF1976D2), "icon": Icons.badge_outlined},
      {"name": "Financial", "color": const Color(0xFF2E7D32), "icon": Icons.account_balance_outlined},
      {"name": "Medical", "color": const Color(0xFFC2185B), "icon": Icons.local_hospital_outlined},
      {"name": "Educational", "color": const Color(0xFFE65100), "icon": Icons.school_outlined},
      {"name": "Legal", "color": const Color(0xFF512DA8), "icon": Icons.gavel_outlined},
      {"name": "General", "color": const Color(0xFF546E7A), "icon": Icons.description_outlined},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VaultTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VaultTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Document Distribution",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: VaultTheme.textPrimary),
              ),
              Icon(Icons.pie_chart_outline, size: 16, color: VaultTheme.textMuted),
            ],
          ),
          const SizedBox(height: 12),
          // Category progress bars / chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: knownCats.map((kc) {
              final name = kc['name'] as String;
              final count = cats[name] ?? 0;
              final color = kc['color'] as Color;
              final icon = kc['icon'] as IconData;

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: VaultTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: count > 0 ? color.withValues(alpha: 0.4) : VaultTheme.surfaceBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14, color: color),
                    const SizedBox(width: 6),
                    Text(
                      name,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: VaultTheme.textPrimary),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        "$count",
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityPostureCard(BuildContext context, CustomerProfile profile, AuthProvider auth) {
    final bio = profile.biometricsEnrolled;
    final fpActive = bio['fingerprint'] == true || auth.isFingerprintEnrolled;
    final faceActive = bio['face_id'] == true || auth.isFaceLockEnrolled;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VaultTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VaultTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.lock_person_outlined, color: VaultTheme.primaryCyan, size: 20),
                  SizedBox(width: 8),
                  Text(
                    "Security & Cryptography Engine",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: VaultTheme.textPrimary),
                  ),
                ],
              ),
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BiometricSetupScreen(
                        onSetupComplete: () {
                          Navigator.pop(context);
                          _loadData();
                        },
                      ),
                    ),
                  );
                },
                child: const Text(
                  "Configure",
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: VaultTheme.primaryCyan),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildSecurityRow(
            title: "Hardware Cryptography",
            detail: "AES-256-GCM authenticated cipher with SHA-256 integrity seal",
            isSecure: true,
            statusLabel: "Hardware Locked",
          ),
          const Divider(color: VaultTheme.surfaceBorder, height: 16),
          _buildSecurityRow(
            title: "SHA-256 Integrity Engine",
            detail: "Bit-exact cryptographic payload verification with Isolate acceleration & deduplication",
            isSecure: true,
            statusLabel: "Active (256-bit)",
          ),
          const Divider(color: VaultTheme.surfaceBorder, height: 16),
          _buildSecurityRow(
            title: "Zero-Knowledge Isolation",
            detail: "Keys never leave local secure hardware keystore",
            isSecure: true,
            statusLabel: "Client Enforced",
          ),
          const Divider(color: VaultTheme.surfaceBorder, height: 16),
          _buildSecurityRow(
            title: "Fingerprint Biometric",
            detail: fpActive ? "Biometric credential securely enrolled" : "Not enrolled on this device",
            isSecure: fpActive,
            statusLabel: fpActive ? "Enrolled" : "Disabled",
          ),
          const Divider(color: VaultTheme.surfaceBorder, height: 16),
          _buildSecurityRow(
            title: "Facial Landmark ML Biometric",
            detail: faceActive ? "Google ML Kit 468-point facial mesh active" : "Face lock not configured",
            isSecure: faceActive,
            statusLabel: faceActive ? "Active" : "Disabled",
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityRow({
    required String title,
    required String detail,
    required bool isSecure,
    required String statusLabel,
  }) {
    final color = isSecure ? VaultTheme.statusSafe : VaultTheme.statusWarning;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          isSecure ? Icons.check_circle_outline : Icons.info_outline,
          color: color,
          size: 16,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: VaultTheme.textPrimary),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: const TextStyle(fontSize: 11, color: VaultTheme.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKycDetailsCard(BuildContext context, CustomerProfile profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VaultTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VaultTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Customer KYC & Contact Records",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: VaultTheme.textPrimary),
              ),
              Icon(Icons.contact_mail_outlined, size: 16, color: VaultTheme.textMuted),
            ],
          ),
          const SizedBox(height: 12),
          _buildDetailItem("Organization", profile.organization, Icons.business_outlined),
          const SizedBox(height: 8),
          _buildDetailItem("Contact Phone", profile.phone, Icons.phone_outlined),
          const SizedBox(height: 8),
          _buildDetailItem(
            "Registration Date",
            DateFormat('MMMM d, yyyy • h:mm a').format(profile.createdAt),
            Icons.calendar_today_outlined,
          ),
          const SizedBox(height: 8),
          _buildDetailItem("Account Status", profile.isActive ? "Active (In Good Standing)" : "Inactive", Icons.check_box_outlined),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 15, color: VaultTheme.primaryCyan),
        const SizedBox(width: 8),
        Text(
          "$label: ",
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VaultTheme.textPrimary),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, color: VaultTheme.textSecondary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivityCard(BuildContext context, CustomerProfile profile) {
    final activities = profile.recentActivity;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VaultTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VaultTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.history, color: VaultTheme.primaryCyan, size: 18),
                  SizedBox(width: 8),
                  Text(
                    "Customer Security Audit Log",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: VaultTheme.textPrimary),
                  ),
                ],
              ),
              Text(
                "${activities.length} Entries",
                style: const TextStyle(fontSize: 11, color: VaultTheme.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          activities.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      "No recent security actions logged.",
                      style: TextStyle(color: VaultTheme.textSecondary, fontSize: 12),
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activities.length > 5 ? 5 : activities.length,
                  separatorBuilder: (_, _) => const Divider(color: VaultTheme.surfaceBorder, height: 12),
                  itemBuilder: (ctx, i) {
                    final a = activities[i];
                    final action = a['action']?.toString() ?? 'ACTION';
                    final tsStr = a['timestamp']?.toString() ?? '';
                    final dt = DateTime.tryParse(tsStr) ?? DateTime.now();
                    final isAnomaly = a['is_anomaly'] == true;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isAnomaly ? Icons.warning_amber : Icons.verified_outlined,
                              size: 14,
                              color: isAnomaly ? VaultTheme.statusDanger : VaultTheme.statusSafe,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              action,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: VaultTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          DateFormat('MMM d, h:mm a').format(dt),
                          style: const TextStyle(fontSize: 10, color: VaultTheme.textMuted),
                        ),
                      ],
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildActionFooter(
    BuildContext context,
    CustomerProfile profile,
    AuthProvider auth,
    bool isViewingOther,
  ) {
    return Column(
      children: [
        // Export Audit Certificate button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showExportCertificateDialog(context, profile),
            icon: const Icon(Icons.verified_outlined, size: 16, color: VaultTheme.primaryCyan),
            label: const Text(
              "Export Cryptographic Compliance Certificate",
              style: TextStyle(color: VaultTheme.primaryCyan, fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: VaultTheme.primaryCyan),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // If not viewing other customer, provide Logout
        if (!isViewingOther)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                context.read<VaultProvider>().clear();
                context.read<SecurityProvider>().clear();
                await auth.logout();
                if (widget.isModal && context.mounted) {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.logout, size: 16, color: Colors.white),
              label: const Text(
                "Sign Out of Secure Vault",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: VaultTheme.statusDanger,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
      ],
    );
  }
}
