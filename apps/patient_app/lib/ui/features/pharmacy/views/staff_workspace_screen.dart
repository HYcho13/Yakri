import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:yakri_patient/data/repositories/device_location_repository.dart';
import 'package:yakri_patient/data/services/staff_live_activity/staff_live_activity_service.dart';
import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_live_activity_controls.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/pharmacy_inventory_screen.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_inquiry_card.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:yakri_patient/data/services/staff_push/staff_push_manager.dart';
import 'package:yakri_patient/ui/features/pharmacy/view_models/foreground_inquiry_alerts.dart';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';

class StaffWorkspaceScreen extends StatefulWidget {
  const StaffWorkspaceScreen({
    super.key,
    required this.repository,
    required this.onSignOut,
    required this.onPatientMode,
    this.onAccount,
    this.onSettings,
    this.liveActivityService,
    this.openNotificationSettings,
  });
  final StaffAccountRepository repository;
  final Future<void> Function() onSignOut;
  final VoidCallback onPatientMode;
  final Future<void> Function()? onAccount, onSettings;
  final StaffLiveActivityService? liveActivityService;
  final Future<void> Function()? openNotificationSettings;
  @override
  State<StaffWorkspaceScreen> createState() => _StaffWorkspaceScreenState();
}

class _StaffWorkspaceScreenState extends State<StaffWorkspaceScreen> with WidgetsBindingObserver {
  Timer? _poll;
  late final StaffLiveActivityService _liveActivity =
      widget.liveActivityService ?? const StaffLiveActivityService();
  DateTime? _liveLastConfirmed;
  int _liveRecentCount = 0;
  final _arrivalTracker = ForegroundInquiryAlerts();
  bool _arrivalSound = false;
  int _arrivalCount = 0;
  StaffPushManager? _push;
  bool _pushBusy = false;
  String? _pushError;
  bool _pushPermissionDenied = false;
  bool _busy = false, _active = true, _authorized = false, _loading = true;
  bool _inboxConnectionError = false;
  int _generation = 0, _refreshId = 0;
  bool _refreshing = false;
  bool _inventoryAllowed = false, _inventoryChecking = false;
  DateTime? _inventoryCheckedAt;
  String _filter = 'waiting';
  String _roleLabel = '약국 담당자';
  List<String> _assignedNames = [];
  bool _projectOperator = false;
  String? _selected, _selectedInquiry, _error, _notice;
  List<StaffPharmacy> _pharmacies = [];
  List<StaffInquiry> _inquiries = [];
  final Map<String, Map<int, String>> _drafts = {};
  bool get _isWorkspaceVisible => _active && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _configurePush();
    _liveActivity.setBackgroundRefreshHandler(_backgroundLiveRefresh);
    _reload();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_isWorkspaceVisible) _reload();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_isWorkspaceVisible) _reload();
  }

  @override
  void dispose() {
    _generation++;
    _poll?.cancel();
    _liveActivity.setBackgroundRefreshHandler(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StaffWorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      unawaited(_liveActivity.stop());
      _liveLastConfirmed = null;
      _liveRecentCount = 0;
      _generation++;
      _refreshId++;
      _refreshing = false;
      _authorized = false;
      _inventoryAllowed = false;
      _inventoryChecking = false;
      _inventoryCheckedAt = null;
      _loading = true;
      _busy = false;
      _pharmacies = [];
      _inquiries = [];
      _drafts.clear();
      _selected = null;
      _selectedInquiry = null;
      _arrivalTracker.clear();
      _arrivalSound = false;
      _arrivalCount = 0;
      _configurePush();
      _reload();
    }
  }

  void _configurePush() {
    final repository = widget.repository;
    _push = repository is StaffPushProvider
        ? (repository as StaffPushProvider).createStaffPushManager()
        : null;
    final push = _push;
    if (push != null && push.configured && !push.enabled) {
      _pushBusy = true;
      unawaited(
        push
            .restore()
            .then((_) {
              if (mounted && identical(_push, push)) setState(() => _pushBusy = false);
            })
            .catchError((Object _) {
              if (mounted && identical(_push, push)) {
                setState(() {
                  _pushBusy = false;
                  _pushError = context.l10n.staffPushRestoreError;
                });
              }
            }),
      );
    }
  }

  Future<void> _togglePush() async {
    final push = _push;
    final pharmacy = _selected;
    if (push == null ||
        !push.configured ||
        _pushBusy ||
        (pharmacy == null && !push.enabled && !push.disabling)) {
      return;
    }
    final wasEnabled = push.enabled || push.disabling;
    if (!wasEnabled) {
      final consent = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.staffPushConsentTitle),
          content: SingleChildScrollView(
            child: Text(
              context.l10n.staffPushConsentBody,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.staffCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.staffConsentContinue),
            ),
          ],
        ),
      );
      if (!mounted || consent != true || pharmacy != _selected) return;
    }
    setState(() {
      _pushBusy = true;
      _pushError = null;
      _pushPermissionDenied = false;
    });
    try {
      if (push.enabled || push.disabling) {
        await push.disable();
      } else {
        await push.enable(pharmacy!);
      }
    } catch (error) {
      if (mounted) {
        final denied =
            !wasEnabled && error is StateError && error.message == 'notification_permission_denied';
        setState(() {
          _pushPermissionDenied = denied;
          _pushError = denied
              ? context.l10n.staffPushDenied
              : wasEnabled
              ? context.l10n.staffPushDisableError
              : push.enabled
              ? context.l10n.staffPushStatusUnknown
              : context.l10n.staffPushRegisterError;
        });
      }
    } finally {
      if (mounted) setState(() => _pushBusy = false);
    }
  }

  Future<void> _openPushSettings() async {
    try {
      await (widget.openNotificationSettings ?? DeviceLocationRepository().openAppSettings)();
    } catch (_) {
      if (mounted) setState(() => _pushError = context.l10n.staffOpenSettingsError);
    }
  }

  void _denyAccess(String message) {
    _inboxConnectionError = false;
    unawaited(_liveActivity.stop());
    _liveLastConfirmed = null;
    _liveRecentCount = 0;
    _generation++;
    _refreshId++;
    _refreshing = false;
    _arrivalTracker.clear();
    _arrivalSound = false;
    _arrivalCount = 0;
    final push = _push;
    if (push != null && push.configured) {
      unawaited(push.disable().catchError((Object _) {}));
    }
    setState(() {
      _authorized = false;
      _inventoryAllowed = false;
      _loading = false;
      _busy = false;
      _pharmacies = [];
      _inquiries = [];
      _selected = null;
      _selectedInquiry = null;
      _drafts.clear();
      _notice = null;
      _error = message;
    });
  }

  /// An opportunistic fetch, never an alert or a guaranteed delivery window.
  Future<bool> _backgroundLiveRefresh() async {
    final repository = widget.repository;
    final pharmacy = _selected;
    if (!mounted ||
        !_authorized ||
        pharmacy == null ||
        repository is! SupabaseStaffAccountRepository) {
      return false;
    }
    final owner = repository.client.auth.currentUser?.id;
    final version = _generation;
    if (owner == null) return false;
    bool stillCurrent() =>
        mounted &&
        version == _generation &&
        identical(repository, widget.repository) &&
        _selected == pharmacy &&
        repository.client.auth.currentUser?.id == owner;
    try {
      final account = await repository.accountContext().timeout(const Duration(seconds: 5));
      if (!stillCurrent() || !account.canRespond) return false;
      final pharmacies = await repository.pharmacies().timeout(const Duration(seconds: 5));
      if (!stillCurrent() || !pharmacies.any((p) => p.id == pharmacy)) return false;
      final inquiries = await repository.inquiries(pharmacy).timeout(const Duration(seconds: 5));
      if (!stillCurrent()) return false;
      // Recheck access after I/O: role or affiliation may have changed mid-fetch.
      final finalAccount = await repository.accountContext().timeout(const Duration(seconds: 4));
      if (!stillCurrent() || !finalAccount.canRespond) return false;
      final finalPharmacies = await repository.pharmacies().timeout(const Duration(seconds: 4));
      if (!stillCurrent() || !finalPharmacies.any((p) => p.id == pharmacy)) return false;
      final count = inquiries
          .where((i) => i.record.phaseAt(DateTime.now()) == DemoInquiryPhase.waitingReceipt)
          .length;
      if (count > 50) return false;
      return await _liveActivity.confirmBackground(DateTime.now(), count);
    } catch (_) {
      return false;
    }
  }

  Future<void> _reload() async {
    if (_busy || _refreshing || !mounted) return;
    setState(() => _refreshing = true);
    final version = _generation;
    final request = ++_refreshId;
    try {
      final account = await widget.repository.accountContext().timeout(const Duration(seconds: 6));
      if (!mounted || (version != _generation || request != _refreshId)) return;
      if (!account.canRespond) {
        _denyAccess(context.l10n.staffAccessNeededError);
        return;
      }
      final pharmacies = await widget.repository.pharmacies().timeout(const Duration(seconds: 6));
      if (!mounted || (version != _generation || request != _refreshId)) return;
      final selected = pharmacies.any((p) => p.id == _selected)
          ? _selected
          : (pharmacies.isEmpty ? null : pharmacies.first.id);
      final inquiries = selected == null
          ? <StaffInquiry>[]
          : await widget.repository.inquiries(selected).timeout(const Duration(seconds: 6));
      if (mounted && version == _generation && request == _refreshId) {
        final changedPharmacy = selected != _selected;
        final arrivals = _isWorkspaceVisible && selected != null
            ? _arrivalTracker.observe(selected, [
                for (final inquiry in inquiries)
                  (
                    id: inquiry.record.id,
                    createdAt: inquiry.record.createdAt,
                    awaiting:
                        inquiry.record.phaseAt(DateTime.now()) == DemoInquiryPhase.waitingReceipt,
                  ),
              ])
            : 0;
        if (arrivals > 0 && _arrivalSound) {
          unawaited(SystemSound.play(SystemSoundType.alert).catchError((Object _) {}));
        }
        setState(() {
          if (changedPharmacy) _arrivalCount = 0;
          _arrivalCount += arrivals;
          _roleLabel = account.roleLabel;
          _assignedNames = account.pharmacyNames;
          _projectOperator = account.accountRole == 'project_operator';
          _authorized = true;
          _loading = false;
          _pharmacies = pharmacies;
          _selected = selected;
          _inquiries = inquiries;
          _liveLastConfirmed = selected != null && _isWorkspaceVisible ? DateTime.now() : null;
          _liveRecentCount = inquiries
              .where(
                (inquiry) =>
                    inquiry.record.phaseAt(DateTime.now()) == DemoInquiryPhase.waitingReceipt,
              )
              .length;
          _error = null;
          _inboxConnectionError = false;
        });
        unawaited(_checkInventoryAccess(version));
      }
    } catch (error) {
      if (mounted && version == _generation && request == _refreshId) {
        if (error is StaffWorkspaceAccessException) {
          _denyAccess(error.message);
        } else {
          unawaited(_liveActivity.invalidate());
          // A transport failure is not evidence that approval was revoked.
          setState(() {
            _loading = false;
            _inboxConnectionError = true;
            _error = context.l10n.staffRefreshError;
          });
        }
      }
    } finally {
      if (mounted && version == _generation && request == _refreshId) {
        setState(() => _refreshing = false);
      }
    }
  }

  Future<void> _checkInventoryAccess(int version) async {
    final repository = widget.repository;
    if (repository is! PharmacyInventoryProvider ||
        _inventoryChecking ||
        (_inventoryCheckedAt != null &&
            DateTime.now().difference(_inventoryCheckedAt!) < const Duration(seconds: 30))) {
      return;
    }
    _inventoryChecking = true;
    try {
      final scopes = await (repository as PharmacyInventoryProvider).inventory.pharmacies().timeout(
        const Duration(seconds: 6),
      );
      if (mounted && version == _generation) setState(() => _inventoryAllowed = scopes.isNotEmpty);
    } catch (_) {
      if (mounted && version == _generation) setState(() => _inventoryAllowed = false);
    } finally {
      if (mounted && identical(widget.repository, repository)) {
        _inventoryChecking = false;
        _inventoryCheckedAt = version == _generation ? DateTime.now() : null;
      }
    }
  }

  Future<void> _action(Future<void> Function() action, {String? message}) async {
    if (_busy || !_authorized) return;
    // Do not let an older poll overwrite a response or pharmacy selection.
    _refreshId++;
    _refreshing = false;
    setState(() {
      _busy = true;
      _error = null;
    });
    final version = _generation;
    var succeeded = false, checked = false;
    try {
      final account = await widget.repository.accountContext().timeout(const Duration(seconds: 6));
      if (!mounted || version != _generation) return;
      if (!account.canRespond) {
        _denyAccess(context.l10n.staffAccessChanged);
        return;
      }
      checked = true;
      await action().timeout(const Duration(seconds: 15));
      if (!mounted || version != _generation) return;
      succeeded = true;
      setState(() => _notice = message ?? context.l10n.staffResponseSaved);
    } catch (error) {
      if (mounted && version == _generation) {
        if (error is StaffWorkspaceAccessException) {
          _denyAccess(error.message);
        } else if (!checked) {
          setState(() => _error = context.l10n.staffPermissionNetworkError);
        } else {
          setState(
            () => _error = error is TimeoutException
                ? context.l10n.staffActionTimeout
                : error is InquiryRepositoryException
                ? error.message
                : context.l10n.staffResponseError,
          );
        }
      }
    } finally {
      if (mounted && version == _generation) setState(() => _busy = false);
    }
    if (mounted && version == _generation && succeeded) await _reload();
  }

  Future<void> _signOut() async {
    _denyAccess(context.l10n.staffSigningOut);
    try {
      await widget.onSignOut();
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.staffSignOutError);
    }
  }

  bool _needsResponse(StaffInquiry inquiry) {
    final phase = inquiry.record.phaseAt(DateTime.now());
    return phase == DemoInquiryPhase.waitingReceipt || phase == DemoInquiryPhase.waitingResponse;
  }

  bool _isExpired(StaffInquiry inquiry) =>
      inquiry.record.phaseAt(DateTime.now()) == DemoInquiryPhase.expired;

  bool _matchesFilter(StaffInquiry inquiry, String filter) => switch (filter) {
    'waiting' => _needsResponse(inquiry),
    'responded' => inquiry.record.status == 'responded',
    'expired' => _isExpired(inquiry),
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    final visible = _inquiries.where((inquiry) => _matchesFilter(inquiry, _filter)).toList()
      ..sort((a, b) {
        if (_needsResponse(a) != _needsResponse(b)) return _needsResponse(a) ? -1 : 1;
        return a.record.expiresAt.compareTo(b.record.expiresAt);
      });
    final selectedInquiry =
        visible.where((i) => i.record.id == _selectedInquiry).firstOrNull ??
        (visible.isEmpty ? null : visible.first);
    final waiting = _inquiries.where(_needsResponse).length;
    final newCount = _inquiries
        .where((i) => i.record.phaseAt(DateTime.now()) == DemoInquiryPhase.waitingReceipt)
        .length;
    final completed = _inquiries.where((i) => i.record.status == 'responded').length;
    final selectedNames = _pharmacies.where((p) => p.id == _selected).map((p) => p.name).toList();
    final name = selectedNames.isNotEmpty
        ? selectedNames.first
        : _assignedNames.isNotEmpty
        ? _assignedNames.first
        : context.l10n.staffWorkName;
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: Text(_authorized ? context.l10n.staffInbox : context.l10n.staffAccessCheck),
        actions: [
          if (_authorized)
            Semantics(
              key: const Key('staff-new-count'),
              label: context.l10n.staffNewCountAccessibility(newCount),
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Badge(
                    isLabelVisible: newCount > 0,
                    label: Text('$newCount'),
                    child: const Icon(Icons.mark_email_unread_outlined),
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: context.l10n.staffRefreshInbox,
            onPressed: _busy ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            tooltip: context.l10n.staffMenu,
            onSelected: (v) {
              switch (v) {
                case 'account':
                  widget.onAccount?.call();
                case 'settings':
                  widget.onSettings?.call();
                case 'patient':
                  widget.onPatientMode();
                case 'logout':
                  _signOut();
              }
            },
            itemBuilder: (_) => [
              if (widget.onAccount != null)
                PopupMenuItem(value: 'account', child: Text(context.l10n.staffAccountAccess)),
              if (widget.onSettings != null)
                PopupMenuItem(value: 'settings', child: Text(context.l10n.staffSettings)),
              PopupMenuItem(value: 'patient', child: Text(context.l10n.staffPatientMode)),
              PopupMenuItem(value: 'logout', child: Text(context.l10n.staffSignOut)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final split =
                _authorized &&
                viewport.maxWidth >= 900 &&
                MediaQuery.textScalerOf(context).scale(16) <= 21;
            return AdaptiveBody(
              maxWidth: split ? 1280 : 720,
              child: split
                  ? Row(
                      key: const Key('staff-workspace-split'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          key: const Key('staff-overview-pane'),
                          width: viewport.maxWidth >= 1050 ? 340 : 300,
                          child: _queueList(
                            visible: visible,
                            lead: [
                              ..._summaryWidgets(
                                name: name,
                                waiting: waiting,
                                newCount: newCount,
                                completed: completed,
                              ),
                              ..._queueHeading(visible),
                            ],
                            tail: [..._errorWidgets(), const SizedBox(height: 32)],
                            split: true,
                            selectedId: selectedInquiry?.record.id,
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: ListView(
                            key: const PageStorageKey('staff-inquiry-detail'),
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            children: [
                              Text(
                                context.l10n.staffDetails,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 16),
                              if (selectedInquiry == null)
                                _panel(child: Text(context.l10n.staffChooseInquiry))
                              else
                                _inquiryCard(selectedInquiry),
                              ..._responseGuide(),
                            ],
                          ),
                        ),
                      ],
                    )
                  : _queueList(
                      split: false,
                      visible: _authorized ? visible : const [],
                      lead: _authorized
                          ? [
                              ..._summaryWidgets(
                                name: name,
                                waiting: waiting,
                                newCount: newCount,
                                completed: completed,
                              ),
                              ..._queueHeading(visible),
                            ]
                          : _accessWidgets(),
                      tail: [
                        ...(_authorized ? _responseGuide() : <Widget>[]),
                        ..._errorWidgets(),
                        const SizedBox(height: 32),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _summaryWidgets({
    required String name,
    required int waiting,
    required int newCount,
    required int completed,
  }) => [
    if (_inventoryAllowed && widget.repository is PharmacyInventoryProvider) ...[
      OutlinedButton.icon(
        key: const Key('staff-inventory-open'),
        onPressed: () => Navigator.of(context).push(
          YakriRoute<void>(
            builder: (_) => PharmacyInventoryScreen(
              repository: (widget.repository as PharmacyInventoryProvider).inventory,
            ),
          ),
        ),
        icon: const Icon(Icons.inventory_2_outlined),
        label: Text(context.l10n.staffInventoryImport),
      ),
      const SizedBox(height: 16),
    ],
    Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.palette.band,
        borderRadius: YakriRadius.xlAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_pharmacy_outlined,
                color: context.palette.onBand,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  switch (_roleLabel) {
                    '운영자 / 관리자' => context.l10n.staffRoleAdmin,
                    '약사 · 승인 완료' => context.l10n.staffRolePharmacist,
                    '프로젝트 운영 담당자' => context.l10n.staffRoleOperator,
                    '약사 확인 신청자' => context.l10n.staffRoleApplicant,
                    '일반 사용자' => context.l10n.staffRoleUser,
                    _ => context.l10n.staffRoleDefault,
                  },
                  style: TextStyle(color: context.palette.onBandMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            name,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: context.palette.onBand,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.l10n.staffIntro,
            style: TextStyle(color: context.palette.onBandMuted, height: 1.5),
          ),
        ],
      ),
    ),
    const SizedBox(height: 24),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _metric(context.l10n.staffNeedsReply, waiting)),
        const SizedBox(width: 12),
        Expanded(child: _metric(context.l10n.staffCompleted, completed)),
      ],
    ),
    const SizedBox(height: 16),
    Row(
      children: [
        Icon(
          (_busy || _refreshing) ? Icons.sync : Icons.check_circle_outline,
          color: context.palette.accent,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _busy ? context.l10n.staffWorking : context.l10n.staffAutoRefresh,
            style: TextStyle(color: context.palette.textSecondary),
          ),
        ),
      ],
    ),
    const SizedBox(height: 16),
    Semantics(
      liveRegion: true,
      child: _panel(
        child: Text(
          newCount > 0 ? context.l10n.staffNewCount(newCount) : context.l10n.staffNoNew,
          key: const Key('staff-new-inquiry-indicator'),
          style: TextStyle(color: context.palette.accent, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    const SizedBox(height: 8),
    Text(
      context.l10n.staffForegroundNotice,
      style: TextStyle(color: context.palette.textSecondary),
    ),
    const SizedBox(height: 12),
    if (_arrivalCount > 0) ...[
      Semantics(
        liveRegion: true,
        child: _panel(
          child: Row(
            children: [
              const Icon(Icons.notifications_active_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.staffArrivalCount(_arrivalCount),
                  key: const Key('staff-foreground-arrival'),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _arrivalCount = 0),
                child: Text(context.l10n.staffConfirm),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
    ],
    if (_authorized && _selected != null)
      StaffLiveActivityControls(
        service: _liveActivity,
        lastConfirmedAt: _liveLastConfirmed,
        recentUnreceivedCount: _liveRecentCount,
      ),
    SwitchListTile(
      key: const Key('staff-foreground-sound'),
      contentPadding: EdgeInsets.zero,
      title: Text(context.l10n.staffSoundTitle),
      subtitle: Text(context.l10n.staffSoundHint),
      value: _arrivalSound,
      onChanged: (value) => setState(() => _arrivalSound = value),
    ),
    if (_push != null) ...[
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const Key('staff-push-toggle'),
        onPressed:
            !_push!.configured ||
                _pushBusy ||
                (_selected == null && !_push!.enabled && !_push!.disabling)
            ? null
            : _togglePush,
        icon: Icon(
          _push!.enabled ? Icons.notifications_off_outlined : Icons.notifications_outlined,
        ),
        label: Text(
          !_push!.configured
              ? context.l10n.staffPushPreparing
              : _push!.disabling
              ? context.l10n.staffPushRetryDisable
              : _push!.enabled
              ? context.l10n.staffPushDisable
              : context.l10n.staffPushEnable,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        !_push!.configured
            ? context.l10n.staffPushPreparingHint
            : _push!.disabling
            ? context.l10n.staffPushDisablingHint
            : _push!.enabled && !_push!.confirmed
            ? context.l10n.staffPushUnconfirmedHint
            : _push!.enabled
            ? context.l10n.staffPushEnabledHint
            : context.l10n.staffPushConsentHint,
        style: TextStyle(color: context.palette.textSecondary),
      ),
      if (_push!.enabled && _push!.enabledPharmacy != _selected)
        Text(context.l10n.staffPushOtherPharmacy),
      if (_pushPermissionDenied)
        TextButton(
          key: const Key('staff-push-open-settings'),
          onPressed: _openPushSettings,
          child: Text(context.l10n.staffOpenSettings),
        ),
      if (_pushError != null)
        Text(
          _pushError!,
          key: const Key('staff-push-error'),
          style: TextStyle(color: context.palette.textSecondary),
        ),
    ],
    const SizedBox(height: 16),
    _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.staffIntakeTitle, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Text(context.l10n.staffIntakeHint),
        ],
      ),
    ),
    const SizedBox(height: 24),
    if (_pharmacies.isNotEmpty) ...[
      _panel(
        child: DropdownButtonFormField<String>(
          key: ValueKey(_selected),
          initialValue: _selected,
          isExpanded: true,
          decoration: InputDecoration(labelText: context.l10n.staffWorkPharmacy),
          items: [
            for (final p in _pharmacies)
              DropdownMenuItem(
                value: p.id,
                child: Text(
                  context.l10n.staffPharmacyPending(p.name, p.pendingCount),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (_busy || _pushBusy)
              ? null
              : (v) {
                  _generation++;
                  _refreshId++;
                  _refreshing = false;
                  unawaited(_liveActivity.invalidate());
                  setState(() {
                    _liveLastConfirmed = null;
                    _liveRecentCount = 0;
                    _selected = v;
                    _selectedInquiry = null;
                    _arrivalCount = 0;
                    _arrivalTracker.clear();
                    _inquiries = [];
                    _drafts.clear();
                  });
                  _reload();
                },
        ),
      ),
      const SizedBox(height: 24),
    ],
  ];

  List<Widget> _queueHeading(List<StaffInquiry> visible) => [
    Text(context.l10n.staffQueue, style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 12),
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in {
            'waiting': context.l10n.staffNeedsReply,
            'all': context.l10n.staffAll,
            'responded': context.l10n.staffCompleted,
            'expired': context.l10n.staffPhaseExpired,
          }.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey('staff-filter-${filter.key}'),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(filter.value),
                    const SizedBox(width: 6),
                    Text(
                      '${_inquiries.where((inquiry) => _matchesFilter(inquiry, filter.key)).length}',
                    ),
                  ],
                ),
                selected: _filter == filter.key,
                onSelected: (_) => setState(() => _filter = filter.key),
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 20),
    if (_notice != null) ...[
      _panel(
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, color: context.palette.success),
            const SizedBox(width: 12),
            Expanded(child: Text(_notice!, semanticsLabel: _notice)),
          ],
        ),
      ),
      const SizedBox(height: 16),
    ],
    if (visible.isEmpty)
      _panel(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.palette.mintSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.inbox_outlined,
                color: context.palette.accent,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _inquiries.isEmpty
                  ? context.l10n.staffEmptyAll
                  : _filter == 'waiting'
                  ? context.l10n.staffEmptyWaiting
                  : context.l10n.staffEmptyFilter,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _inquiries.isEmpty
                  ? context.l10n.staffEmptyAllHint
                  : context.l10n.staffEmptyFilterHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.palette.textSecondary, height: 1.6),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _busy ? null : _reload,
              child: Text(context.l10n.staffRefreshInbox),
            ),
          ],
        ),
      ),
  ];

  List<Widget> _responseGuide() => [
    const SizedBox(height: 20),
    _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.staffGuide, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 10),
          Text(
            _projectOperator
                ? context.l10n.staffProjectResponseHint
                : context.l10n.staffPharmacyResponseHint,
            style: TextStyle(color: context.palette.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.staffVerifyBeforeVisit,
            style: TextStyle(color: context.palette.textSecondary, height: 1.5),
          ),
        ],
      ),
    ),
  ];

  Widget _inquiryCard(StaffInquiry inquiry) => Padding(
    key: ValueKey('staff-card-${inquiry.record.id}'),
    padding: const EdgeInsets.only(bottom: 16),
    child: StaffInquiryCard(
      inquiry: inquiry,
      drafts: _drafts[inquiry.record.id] ?? const {},
      busy: _busy,
      onSelect: (index, status) =>
          setState(() => _drafts.putIfAbsent(inquiry.record.id, () => {})[index] = status),
      onReceive: () => _action(
        () => widget.repository.receive(inquiry.record.id),
        message: context.l10n.staffReceiptSaved,
      ),
      onSend: () => _action(
        () => widget.repository.respond(inquiry.record.id, [
          for (var i = 0; i < inquiry.medicineNames.length; i++) _drafts[inquiry.record.id]![i]!,
        ]),
      ),
    ),
  );
  List<Widget> _errorWidgets() => [
    if (_error != null) ...[
      const SizedBox(height: 16),
      _panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_error!, style: TextStyle(color: context.palette.danger, height: 1.5)),
            TextButton(onPressed: _busy ? null : _reload, child: Text(context.l10n.staffRetry)),
          ],
        ),
      ),
    ],
  ];
  List<Widget> _accessWidgets() => [
    if (_loading)
      const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      )
    else
      _panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, color: context.palette.accent, size: 36),
            const SizedBox(height: 16),
            Text(
              _inboxConnectionError
                  ? context.l10n.staffInboxError
                  : context.l10n.staffAccessRequired,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            Text(context.l10n.staffAccessHint),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _busy ? null : _reload,
              child: Text(context.l10n.staffRecheckApproval),
            ),
          ],
        ),
      ),
  ];
  Widget _queueList({
    required List<StaffInquiry> visible,
    required List<Widget> lead,
    required List<Widget> tail,
    required bool split,
    String? selectedId,
  }) => RefreshIndicator(
    onRefresh: _reload,
    child: ListView.builder(
      key: PageStorageKey(split ? 'staff-inquiry-queue-wide' : 'staff-inquiry-queue-compact'),
      primary: split ? false : null,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 24),
      itemCount: visible.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: lead);
        }
        if (index == visible.length + 1) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: tail);
        }
        final inquiry = visible[index - 1];
        if (!split) return _inquiryCard(inquiry);
        final selected = inquiry.record.id == selectedId;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            color: selected ? context.palette.mintSoft : context.palette.surface,
            child: ListTile(
              key: ValueKey('staff-list-${inquiry.record.id}'),
              selected: selected,
              title: Text(
                inquiry.medicineNames.isEmpty
                    ? context.l10n.staffNoMedicine
                    : inquiry.medicineNames.join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(switch (inquiry.record.phaseAt(DateTime.now())) {
                DemoInquiryPhase.waitingReceipt => context.l10n.staffNewUnreceived,
                DemoInquiryPhase.waitingResponse => context.l10n.staffReceivedWaiting,
                DemoInquiryPhase.responseReady => context.l10n.staffCompleted,
                DemoInquiryPhase.responseStale => context.l10n.staffResponseStale,
                DemoInquiryPhase.responseUnverified => context.l10n.staffResponseUnverified,
                DemoInquiryPhase.expired => context.l10n.staffInquiryExpired,
                DemoInquiryPhase.cancelled => context.l10n.staffCancelled,
                DemoInquiryPhase.unavailable => context.l10n.staffStatusUnknown,
              }),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => setState(() => _selectedInquiry = inquiry.record.id),
            ),
          ),
        );
      },
    ),
  );

  Widget _panel({required Widget child}) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.palette.surface,
      borderRadius: YakriRadius.lgAll,
      border: Border.all(color: context.palette.border),
    ),
    child: child,
  );
  Widget _metric(String label, int count) => _panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: context.palette.textSecondary)),
        const SizedBox(height: 8),
        Text(
          context.l10n.staffCount(count),
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: context.palette.accent, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}
