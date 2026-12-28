import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/complaint.dart';
import '../../services/app_translations.dart';
import '../../services/photo_storage_service.dart';
import '../../services/user_data_store.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../../widgets/civic_empty_state.dart';
import 'complaint_details_screen.dart';

/// Citizen Grievance Tracking screen linked directly to Cloud Firestore.
/// Features bounded real-time stream subscription, auth state change reactivity,
/// authorized image thumbnails, distinct loading/empty/error states, and filter chips.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({
    super.key,
    required this.onNavigateToReport,
    this.firestore,
    this.auth,
    this.photoStorageService,
  });

  final VoidCallback onNavigateToReport;
  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;
  final PhotoStorageService? photoStorageService;

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  PhotoStorageService? _photoStorageService;
  StreamSubscription<User?>? _authSubscription;

  int _selectedFilterIndex = 0; // 0: All Reports, 1: Active, 2: Resolved
  List<Complaint> _cachedComplaints = <Complaint>[];
  List<String> get _filters => [
        'filter_all'.tr,
        'filter_active'.tr,
        'filter_resolved'.tr,
      ];

  @override
  void initState() {
    super.initState();
    try {
      _firestore = widget.firestore ?? FirebaseFirestore.instance;
      _auth = widget.auth ?? FirebaseAuth.instance;
      _photoStorageService = widget.photoStorageService ?? PhotoStorageService();
    } catch (_) {
      // Safely catches no-app in test environments
      _photoStorageService = widget.photoStorageService ?? PhotoStorageService();
    }

    _loadCachedForCurrentUser();

    // Refresh automatically when authentication state changes
    _authSubscription = _auth?.authStateChanges().listen((user) {
      _loadCachedForCurrentUser();
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _loadCachedForCurrentUser() async {
    final uid = _auth?.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    final cached = await UserDataStore.loadCachedComplaints(uid);
    if (mounted && cached.isNotEmpty) {
      setState(() {
        _cachedComplaints = cached;
      });
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = _auth?.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text('nav_my_reports'.tr),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<int>(
                groupValue: _selectedFilterIndex,
                backgroundColor: AppColors.surfaceVariant,
                thumbColor: AppColors.surface,
                onValueChanged: (int? value) {
                  if (value != null) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedFilterIndex = value;
                    });
                  }
                },
                children: {
                  for (int i = 0; i < _filters.length; i++)
                    i: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        _filters[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: _selectedFilterIndex == i
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _selectedFilterIndex == i
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                },
              ),
            ),
          ),
        ),
      ),
      body: (currentUser == null || _firestore == null)
          ? _buildUnauthenticatedState()
          : _buildComplaintsStream(currentUser.uid),
    );
  }

  Widget _buildUnauthenticatedState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: CivicEmptyState(
          icon: Icons.inbox_outlined,
          title: 'no_complaints_record'.tr,
          description: 'no_complaints_record_desc'.tr,
          actionLabel: 'report_issue_now'.tr,
          onActionPressed: widget.onNavigateToReport,
        ),
      ),
    );
  }

  Widget _buildComplaintsStream(String citizenUid) {
    // Query scoped strictly to the authenticated citizen with bounded read limit (50)
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore!
          .collection('complaints')
          .where('citizenUid', isEqualTo: citizenUid)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        // 1. Loading State (show cached previous tickets immediately if available)
        if (snapshot.connectionState == ConnectionState.waiting && _cachedComplaints.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CupertinoActivityIndicator(radius: 13),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'Loading your complaints from Cloud Firestore...',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // 2. Error State (fall back to locally saved complaints if available)
        if (snapshot.hasError && _cachedComplaints.isEmpty) {
          final error = snapshot.error.toString();
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.errorContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: const Icon(Icons.cloud_off_rounded, size: 32, color: AppColors.error),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Unable to Load Complaints',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    error.contains('permission-denied')
                        ? 'Cloud Access Denied: Firestore database rules in Firebase Console are currently blocking reads. Please publish the project security rules in Firebase Console > Firestore Database > Rules tab.'
                        : error.contains('failed-precondition')
                            ? 'A Firestore composite index is building for complaints query. Please allow a few moments.'
                            : 'Could not fetch records: $error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CivicButton(
                        label: 'Retry Connection',
                        variant: CivicButtonVariant.outline,
                        onPressed: () {
                          setState(() {});
                        },
                      ),
                      if (error.contains('permission-denied')) ...[
                        const SizedBox(width: AppSpacing.sm),
                        FilledButton.tonal(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Firestore Rules Setup'),
                                content: const SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'To enable live complaint tracking in your Firebase project:',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        '1. Open Firebase Console -> Firestore Database -> Rules tab.\n'
                                        '2. Paste the rules from firestore.rules in your project.\n'
                                        '3. Click the blue "Publish" button.\n'
                                        '4. Return here and tap "Retry Connection".',
                                        style: TextStyle(fontSize: 12, height: 1.4),
                                      ),
                                    ],
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Got it'),
                                  ),
                                ],
                              ),
                            );
                          },
                          child: const Text('How to Fix'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        // 3. Process records & persist locally for offline/next-launch access
        final docs = snapshot.data?.docs ?? [];
        final List<Complaint> complaints;
        if (docs.isNotEmpty) {
          complaints = docs.map((doc) => Complaint.fromFirestore(doc)).toList();
          UserDataStore.syncComplaints(citizenUid, complaints);
        } else if (snapshot.connectionState == ConnectionState.waiting || snapshot.hasError) {
          complaints = List<Complaint>.from(_cachedComplaints);
        } else {
          complaints = <Complaint>[];
          UserDataStore.syncComplaints(citizenUid, complaints);
        }

        // Sort by createdAt descending (client-side fallback ensuring newest-first even without composite index)
        complaints.sort((a, b) {
          final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bDate.compareTo(aDate);
        });

        // Filter by selected tab
        final filteredComplaints = complaints.where((c) {
          if (_selectedFilterIndex == 1) {
            // Active: submitted, underReview, assigned, inProgress
            return c.status == ComplaintStatus.submitted ||
                c.status == ComplaintStatus.underReview ||
                c.status == ComplaintStatus.assigned ||
                c.status == ComplaintStatus.inProgress;
          } else if (_selectedFilterIndex == 2) {
            // Resolved or Closed
            return c.status == ComplaintStatus.resolved || c.status == ComplaintStatus.closed;
          }
          return true; // All
        }).toList();

        // 4. Empty State
        if (filteredComplaints.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: CivicEmptyState(
                icon: Icons.inbox_outlined,
                title: _selectedFilterIndex == 0
                    ? 'No complaints on record'
                    : (_selectedFilterIndex == 1
                        ? 'No Active Complaints'
                        : 'No Resolved Complaints'),
                description: _selectedFilterIndex == 0
                    ? 'Report civic infrastructure, garbage, or road hazards in your locality.'
                    : 'Complaints matching this filter will show here.',
                actionLabel: 'Report an Issue',
                onActionPressed: widget.onNavigateToReport,
              ),
            ),
          );
        }

        // 5. Real Complaints List
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              104,
            ),
            itemCount: filteredComplaints.length,
            separatorBuilder: (_, index) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final complaint = filteredComplaints[index];
              return _buildComplaintCard(complaint);
            },
          ),
        );
      },
    );
  }

  Widget _buildComplaintCard(Complaint complaint) {
    return CivicCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ComplaintDetailsScreen(
              complaint: complaint,
              complaintId: complaint.id,
              firestore: _firestore,
              auth: _auth,
              photoStorageService: _photoStorageService,
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Category Icon + Title + Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Icon(
                  complaint.category.icon,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      complaint.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      complaint.category.displayName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _getStatusBgColor(complaint.status),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Text(
                  complaint.formattedStatus,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _getStatusTextColor(complaint.status),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Description preview & optional photo thumbnail
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  complaint.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ),
              if (complaint.hasPhoto && _photoStorageService != null) ...[
                const SizedBox(width: AppSpacing.sm),
                _buildPhotoThumbnail(complaint.imagePath!),
              ],
            ],
          ),

          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.xs),

          // Footer: Location & Date
          Row(
            children: [
              const Icon(Icons.place_outlined, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  complaint.formattedLocation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (complaint.createdAt != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  _formatCardDate(complaint.createdAt!),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoThumbnail(String storagePath) {
    return FutureBuilder<String?>(
      future: _photoStorageService!.getPhotoDownloadUrl(storagePath),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: const Center(
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 1.5),
              ),
            ),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: Image.network(
              snapshot.data!,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildFallbackThumbnail(),
            ),
          );
        }
        return _buildFallbackThumbnail();
      },
    );
  }

  Widget _buildFallbackThumbnail() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: const Icon(Icons.photo_outlined, size: 20, color: AppColors.accentDark),
    );
  }

  Color _getStatusBgColor(ComplaintStatus status) {
    switch (status) {
      case ComplaintStatus.resolved:
        return AppColors.successContainer;
      case ComplaintStatus.inProgress:
        return AppColors.accentContainer;
      case ComplaintStatus.underReview:
        return AppColors.warningContainer;
      case ComplaintStatus.assigned:
        return AppColors.surfaceVariant;
      case ComplaintStatus.rejected:
        return AppColors.errorContainer;
      case ComplaintStatus.closed:
        return AppColors.surfaceVariant;
      case ComplaintStatus.submitted:
        return AppColors.primaryContainer;
    }
  }

  Color _getStatusTextColor(ComplaintStatus status) {
    switch (status) {
      case ComplaintStatus.resolved:
        return AppColors.success;
      case ComplaintStatus.inProgress:
        return AppColors.accentDark;
      case ComplaintStatus.underReview:
        return AppColors.warning;
      case ComplaintStatus.assigned:
        return AppColors.primary;
      case ComplaintStatus.rejected:
        return AppColors.error;
      case ComplaintStatus.closed:
        return AppColors.textMuted;
      case ComplaintStatus.submitted:
        return AppColors.primary;
    }
  }

  String _formatCardDate(DateTime dt) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }
}
