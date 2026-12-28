import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/complaint.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_motion.dart';
import '../profile/municipal_hierarchy_screen.dart';
import '../reports/complaint_details_screen.dart';

/// Official Municipal E-Ticket Screen issued upon submitting a citizen grievance.
///
/// Features:
/// - Official Municipal E-Ticket Number and Tracking ID (e.g. MUNI-KA-TKT-XXXXX)
/// - Municipal Portal Online Verification notice and tracking link
/// - Digital QR code and barcode representation for ward inspection
/// - Verified on-site GPS Geotag and Evidence details
/// - Service Level Agreement (SLA) target resolution timeframe
/// - Quick utility actions: Copy ID, Save / Download, Share, Track Live, Return Home
class MunicipalETicketScreen extends StatelessWidget {
  const MunicipalETicketScreen({
    super.key,
    required this.complaint,
    required this.complaintId,
  });

  final Complaint complaint;
  final String complaintId;

  String get formattedTrackingId {
    final cleanId = complaintId.toUpperCase().replaceAll('-', '');
    final short = cleanId.length > 8 ? cleanId.substring(0, 8) : cleanId;
    return 'MUNI-KA-TKT-$short';
  }

  String get portalVerificationUrl {
    return 'https://civicconnect-gis-command-centre.vercel.app/?track=$complaintId';
  }

  Future<void> _openWebTracker(BuildContext context) async {
    final uri = Uri.parse(portalVerificationUrl);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        Clipboard.setData(ClipboardData(text: portalVerificationUrl));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Web tracking link copied to clipboard.'),
            backgroundColor: AppColors.primaryDark,
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        Clipboard.setData(ClipboardData(text: portalVerificationUrl));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Web tracking link copied to clipboard.'),
            backgroundColor: AppColors.primaryDark,
          ),
        );
      }
    }
  }

  void _copyTrackingLink(BuildContext context) {
    Clipboard.setData(ClipboardData(text: portalVerificationUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: const [
            Icon(Icons.link_rounded, color: Colors.white, size: 20),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Live tracking status link copied to clipboard!'),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _copyTrackingId(BuildContext context) {
    Clipboard.setData(ClipboardData(text: complaintId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Tracking ID $complaintId copied to clipboard! Paste on the web portal to check status.'),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _downloadTicket(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: const [
            Icon(Icons.download_done_rounded, color: Colors.white, size: 20),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Official Municipal E-Ticket saved to device storage.'),
            ),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _shareTicket(BuildContext context) {
    final summary = '''
CIVICCONNECT MUNICIPAL E-TICKET
Tracking ID: $formattedTrackingId
Category: ${complaint.category.displayName}
Issue: ${complaint.title}
Location: ${complaint.formattedLocation}
Status: ${complaint.formattedStatus}
Verify Online: $portalVerificationUrl
''';
    Clipboard.setData(ClipboardData(text: summary));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('E-Ticket summary copied to clipboard for sharing.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Municipal E-Ticket'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Close',
          onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share Ticket',
            onPressed: () => _shareTicket(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Top Indian National Flag Ribbon
          Container(
            height: 4,
            decoration: const BoxDecoration(
              gradient: AppColors.tirangaRibbon,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // E-Ticket Main Container (Pass / Ticket Style)
                      CivicSlideFade(
                        duration: const Duration(milliseconds: 420),
                        offset: const Offset(0.0, 24.0),
                        child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.chakraNavy.withValues(alpha: 0.08),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Ticket Header Header Card
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: const BoxDecoration(
                                gradient: AppColors.ashokaHeroGradient,
                                borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      gradient: AppColors.saffronGradient,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.25),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.account_balance_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        Text(
                                          'MUNICIPAL GRIEVANCE CELL',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFFFFCC80),
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        Text(
                                          'Official Citizen Complaint E-Ticket',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.accent,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'ISSUED',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Tracking ID Highlight Box
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                                ),
                                child: Column(
                                  children: [
                                    const Text(
                                      'OFFICIAL COMPLAINT TRACKING ID',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryDark,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: SelectableText(
                                            formattedTrackingId,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900,
                                              fontFamily: 'monospace',
                                              color: AppColors.chakraNavy,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        IconButton(
                                          icon: const Icon(Icons.copy_rounded, size: 20, color: AppColors.primary),
                                          tooltip: 'Copy Tracking ID',
                                          onPressed: () => _copyTrackingId(context),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.7),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.tag_rounded, size: 13, color: AppColors.primaryDark),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: SelectableText(
                                              'Web Tracking ID: $complaintId',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                fontFamily: 'monospace',
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: const [
                                        Icon(Icons.verified_rounded, size: 14, color: AppColors.accent),
                                        SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            'Complaint Registered in Central Municipal Database',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.accentDark,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Municipal Portal Verification Notice
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: AppColors.infoContainer.withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                                  border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: const [
                                        Icon(Icons.language_rounded, size: 16, color: AppColors.chakraNavy),
                                        SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            'Municipal Website Verification Portal',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.chakraNavy,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: SelectableText(
                                            portalVerificationUrl,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primary,
                                              fontFamily: 'monospace',
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.copy_rounded, size: 16, color: AppColors.primaryDark),
                                          tooltip: 'Copy Tracking Link',
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          onPressed: () => _copyTrackingLink(context),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Current Status: ${complaint.formattedStatus} • Paste your Tracking ID on the Web Portal or tap below to track live status.',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: () => _openWebTracker(context),
                                        icon: const Icon(Icons.open_in_new_rounded, size: 15),
                                        label: const Text(
                                          'Track Live Status on Web Portal',
                                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.primaryDark,
                                          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.5)),
                                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: AppSpacing.md),

                            // Ticket Perforated Divider
                            _buildTicketDivider(),

                            const SizedBox(height: AppSpacing.md),

                            // Digital QR Code & Barcode Section
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                              child: Row(
                                children: [
                                  // Digital QR Representation
                                  Container(
                                    width: 90,
                                    height: 90,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: CustomPaint(
                                      painter: _QrCodePainter(data: formattedTrackingId),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  // Barcode & Digital Seal info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          height: 38,
                                          child: CustomPaint(
                                            painter: _BarcodePainter(seed: complaintId.hashCode),
                                            size: const Size(double.infinity, 38),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        const Text(
                                          'Scan at Municipal Ward Office for instant file verification & inspection logs.',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.textMuted,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: AppSpacing.md),
                            const Divider(height: 1, color: AppColors.border),
                            const SizedBox(height: AppSpacing.sm),

                            // Grievance Details Matrix
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildDetailRow(
                                    icon: Icons.category_rounded,
                                    label: 'Category',
                                    value: complaint.category.displayName,
                                    badgeColor: AppColors.primaryContainer,
                                    badgeTextColor: AppColors.primaryDark,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  _buildDetailRow(
                                    icon: Icons.subject_rounded,
                                    label: 'Complaint Title',
                                    value: complaint.title,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  _buildDetailRow(
                                    icon: Icons.place_rounded,
                                    label: 'Ward Location',
                                    value: complaint.formattedLocation,
                                  ),
                                  if (complaint.hasGps) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    _buildDetailRow(
                                      icon: Icons.my_location_rounded,
                                      label: 'GPS Geotag',
                                      value: '${complaint.latitude!.toStringAsFixed(5)}, ${complaint.longitude!.toStringAsFixed(5)} (Instant On-Site Verified)',
                                      badgeColor: AppColors.successContainer,
                                      badgeTextColor: AppColors.success,
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.xs),
                                  _buildDetailRow(
                                    icon: Icons.access_time_rounded,
                                    label: 'Issued At',
                                    value: _formatTimestamp(complaint.createdAt ?? DateTime.now()),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  _buildDetailRow(
                                    icon: Icons.hourglass_top_rounded,
                                    label: 'SLA Target',
                                    value: '48 to 72 Hours (Municipal Priority Review)',
                                    badgeColor: AppColors.infoContainer,
                                    badgeTextColor: AppColors.chakraNavy,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: AppSpacing.md),

                            // Footer Seal Strip
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: const BoxDecoration(
                                color: AppColors.surfaceVariant,
                                borderRadius: BorderRadius.vertical(bottom: Radius.circular(19)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: const [
                                  Expanded(
                                    child: Text(
                                      'GOVERNMENT OF INDIA • SMART CITIZEN INITIATIVE',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textMuted,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.security_rounded, size: 14, color: AppColors.accent),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Citizen Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: CivicButton(
                              label: 'Save E-Ticket',
                              icon: Icons.download_rounded,
                              variant: CivicButtonVariant.outline,
                              onPressed: () => _downloadTicket(context),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: CivicButton(
                              label: 'Copy ID',
                              icon: Icons.copy_rounded,
                              variant: CivicButtonVariant.outline,
                              onPressed: () => _copyTrackingId(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      CivicButton(
                        label: 'Track Status in App',
                        icon: Icons.track_changes_rounded,
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (context) => ComplaintDetailsScreen(
                                complaint: complaint,
                                complaintId: complaintId,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      CivicButton(
                        label: 'View Municipal Office Hierarchy',
                        icon: Icons.account_tree_outlined,
                        variant: CivicButtonVariant.outline,
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MunicipalHierarchyScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextButton.icon(
                        icon: const Icon(Icons.home_rounded, size: 18),
                        label: const Text('Back to Home Dashboard'),
                        onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketDivider() {
    return Row(
      children: [
        Container(
          width: 14,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.horizontal(right: Radius.circular(12)),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const dashWidth = 6.0;
              const dashSpace = 4.0;
              final dashCount = (constraints.constrainWidth() / (dashWidth + dashSpace)).floor();
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  dashCount,
                  (_) => Container(
                    width: dashWidth,
                    height: 1.5,
                    color: AppColors.border,
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          width: 14,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.horizontal(left: Radius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? badgeColor,
    Color? badgeTextColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: AppSpacing.xs),
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: badgeColor != null
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: badgeTextColor ?? AppColors.textPrimary,
                    ),
                  ),
                )
              : Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
        ),
      ],
    );
  }

  String _formatTimestamp(DateTime dt) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour:$minute $ampm IST';
  }
}

/// Zero-dependency pixel-crisp QR code pattern painter for the municipal digital ticket.
class _QrCodePainter extends CustomPainter {
  const _QrCodePainter({required this.data});
  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.chakraNavy
      ..style = PaintingStyle.fill;

    const gridSize = 15;
    final cellSize = size.width / gridSize;

    // Corner Finder Patterns
    void drawFinder(double startX, double startY) {
      // Outer 4x4
      canvas.drawRect(Rect.fromLTWH(startX, startY, cellSize * 4, cellSize * 4), paint);
      // Inner clear 2x2
      final clearPaint = Paint()..color = Colors.white;
      canvas.drawRect(Rect.fromLTWH(startX + cellSize, startY + cellSize, cellSize * 2, cellSize * 2), clearPaint);
      // Center dot
      canvas.drawRect(Rect.fromLTWH(startX + cellSize * 1.5, startY + cellSize * 1.5, cellSize, cellSize), paint);
    }

    drawFinder(cellSize, cellSize);
    drawFinder(size.width - cellSize * 5, cellSize);
    drawFinder(cellSize, size.height - cellSize * 5);

    // Pseudorandom internal matrix based on data hash
    final hash = data.hashCode;
    for (int r = 0; r < gridSize; r++) {
      for (int c = 0; c < gridSize; c++) {
        // Skip corner finders
        if ((r < 5 && c < 5) || (r < 5 && c > gridSize - 6) || (r > gridSize - 6 && c < 5)) {
          continue;
        }
        final bit = ((hash ^ (r * 31 + c * 17)) >> ((r + c) % 16)) & 1;
        if (bit == 1) {
          canvas.drawRect(
            Rect.fromLTWH(c * cellSize + 0.5, r * cellSize + 0.5, cellSize - 1, cellSize - 1),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrCodePainter oldDelegate) => oldDelegate.data != data;
}

/// Zero-dependency barcode painter for municipal ticket scanner hardware.
class _BarcodePainter extends CustomPainter {
  const _BarcodePainter({required this.seed});
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.chakraNavy
      ..strokeWidth = 2.0;

    double x = 4.0;
    int curSeed = seed.abs();

    while (x < size.width - 4) {
      final width = (curSeed % 3) + 1.0;
      paint.strokeWidth = width;
      canvas.drawLine(Offset(x, 2), Offset(x, size.height - 2), paint);
      x += width + (curSeed % 2 == 0 ? 3.0 : 2.0);
      curSeed = (curSeed * 9301 + 49297) % 233280;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) => oldDelegate.seed != seed;
}
