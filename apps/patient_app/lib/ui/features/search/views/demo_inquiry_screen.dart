import 'package:yakri_patient/data/services/staff_push/firebase_staff_push_source.dart';
import 'package:yakri_patient/data/repositories/inquiry_stock_advisory_repository.dart';
import 'package:yakri_patient/ui/features/search/widgets/inquiry_stock_advisory_card.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:yakri_patient/data/repositories/project_pharmacy_repository.dart';
import 'package:yakri_patient/data/services/patient_inquiry_live_activity.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/ui/features/search/widgets/inquiry_waiting_actions.dart';
import 'package:yakri_patient/ui/features/search/widgets/inquiry_receipt_hero.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';

class DemoInquiryScreen extends StatefulWidget {
  const DemoInquiryScreen({
    super.key,
    required this.repository,
    required this.draft,
    required this.pharmacies,
    this.initialPharmacyId,
    this.initialRecord,
    this.projectPharmacy = false,
    this.onChooseAnotherPharmacy,
    this.openPhone = _openPhoneApp,
    this.liveActivityService = const PatientInquiryLiveActivity(),
    this.liveOwnerForTesting,
  });
  final DemoInquiryRepository repository;
  final InquiryDraft draft;
  final List<InquiryPharmacy> pharmacies;
  final String? initialPharmacyId;
  final DemoInquiry? initialRecord;
  final bool projectPharmacy;
  final VoidCallback? onChooseAnotherPharmacy;
  final Future<bool> Function(Uri) openPhone;
  final PatientInquiryLiveActivity liveActivityService;
  @visibleForTesting
  final String? Function()? liveOwnerForTesting;
  @override
  State<DemoInquiryScreen> createState() => _DemoInquiryScreenState();
}

class _DemoInquiryScreenState extends State<DemoInquiryScreen> with WidgetsBindingObserver {
  Timer? _poll;
  final _scrollController = ScrollController();
  bool _active = true;
  int _pollTicks = 0;
  String? _advisoryInquiry;
  InquiryStockAdvisory? _advisory;
  String? _advisoryOwner;
  static const _pushSource = FirebaseStaffPushSource();
  static const _replyBuildEnabled = bool.fromEnvironment(
    'YAKRI_ENABLE_PATIENT_REPLY_PUSH',
  );
  bool _replyEnabled = false;
  bool _replyBusy = false;
  bool _remoteActivityAllowed = false;
  String? _replyError;

  PatientReplySubscriptionRepository? get _replyRepository {
    final source = widget.repository;
    final status = source is ProjectInquiryAdapter ? source.status : source;
    return _replyBuildEnabled &&
            _pushSource.configured &&
            status is PatientReplySubscriptionRepository
        ? status as PatientReplySubscriptionRepository
        : null;
  }

  Future<void> _restoreReplyAlerts(DemoInquiry record) async {
    final repository = _replyRepository;
    if (repository == null || (record.status != 'queued' && record.status != 'received')) return;
    final owner = _liveActivityOwner();
    try {
      final enabled = await repository.hasReplySubscription(record.id);
      if (enabled && mounted && _liveActivityOwner() == owner && _record?.id == record.id) {
        await _setReplyAlerts(true, restore: true);
      }
    } catch (_) {
      // An unavailable optional notification configuration must not hide the inquiry.
    }
  }

  Future<void> _setReplyAlerts(bool enabled, {bool restore = false}) async {
    final repository = _replyRepository;
    final record = _record;
    final owner = _liveActivityOwner();
    if (_replyBusy || repository == null || record == null || owner == null) return;
    final previous = _replyEnabled;
    bool stillCurrent() => mounted && _record?.id == record.id && _liveActivityOwner() == owner;
    setState(() {
      _replyBusy = true;
      _replyError = null;
    });
    final en = context.l10n.localeName.startsWith('en');
    try {
      if (!enabled) {
        await repository.setReplySubscription(record.id).timeout(const Duration(seconds: 8));
        if (!stillCurrent()) return;
        _replyEnabled = false;
        _remoteActivityAllowed = false;
        await _queueLiveUpdate(record);
        return;
      }
      final permitted = restore
          ? await _pushSource.hasPermission()
          : await _pushSource.requestPermission();
      if (!stillCurrent()) return;
      if (!permitted) {
        if (restore) await repository.setReplySubscription(record.id);
        _replyEnabled = false;
        _remoteActivityAllowed = false;
        _replyError = en ? 'Allow notifications in system settings.' : '기기 설정에서 알림을 허용해 주세요.';
        return;
      }
      final fid = await _pushSource.token();
      if (!stillCurrent()) return;
      if (fid == null) throw StateError('notification_token_unavailable');
      _remoteActivityAllowed = true;
      final native = await _queueLiveUpdate(record);
      if (!stillCurrent()) return;
      final activityToken = native ? await widget.liveActivityService.remoteToken() : null;
      if (!stillCurrent()) return;
      await repository
          .setReplySubscription(
            record.id,
            fid: fid,
            activityToken: activityToken,
          )
          .timeout(const Duration(seconds: 8));
      if (stillCurrent()) _replyEnabled = true;
    } catch (_) {
      if (stillCurrent()) {
        _replyEnabled = previous;
        _remoteActivityAllowed = previous;
        _replyError = en ? 'Could not change reply notifications.' : '답변 알림을 설정하지 못했어요.';
        unawaited(_queueLiveUpdate(record));
      }
    } finally {
      if (mounted) setState(() => _replyBusy = false);
    }
  }

  Future<void> _loadAdvisory(DemoInquiry record) async {
    if (_advisoryInquiry == record.id ||
        widget.projectPharmacy ||
        (record.status != 'queued' && record.status != 'received'))
      return;
    final repository = widget.repository;
    if (repository is! InquiryStockAdvisoryRepository) return;
    final owner = _liveActivityOwner();
    if (owner == null) return;
    _advisoryInquiry = record.id;
    try {
      final advisory = await (repository as InquiryStockAdvisoryRepository)
          .fetchStockAdvisory(record.id)
          .timeout(const Duration(seconds: 5));
      if (mounted && _record?.id == record.id && _liveActivityOwner() == owner) {
        setState(() {
          _advisory = advisory;
          _advisoryOwner = owner;
        });
      }
    } catch (_) {
      // Inquiry status remains accessible when the optional guide is unavailable.
    }
  }

  @override
  void initState() {
    super.initState();
    _record = widget.initialRecord;
    _liveBoundOwner = _liveActivityOwner();
    // New inquiry screens begin with names hidden; remove any prior activity first.
    _liveTail = widget.liveActivityService.stop().then((stopped) {
      if (!stopped && mounted && !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        setState(() => _error = context.l10n.liveOldActivityError);
      }
    });
    final initial = widget.initialRecord;
    if (initial != null) {
      unawaited(_loadAdvisory(initial));
      unawaited(_restoreReplyAlerts(initial));
    }
    if (initial != null && widget.repository is DurableDemoReceipt) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_acknowledgeReceipt(initial.id));
        }
      });
    }
    if (widget.pharmacies.any((p) => p.id == widget.initialPharmacyId)) {
      _selected = widget.initialPharmacyId;
    }
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(const Duration(seconds: 1), (_) {
      _pollTicks++;
      final record = _record;
      final waiting = record?.status == 'queued' || record?.status == 'received';
      if (_active &&
          record != null &&
          record.status != 'cancelled' &&
          (waiting || _pollTicks % 5 == 0)) {
        _run(() => widget.repository.fetchDemo(record.id), silent: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    final record = _record;
    if (_active && record != null) _run(() => widget.repository.fetchDemo(record.id), silent: true);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _scrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String? _selected;
  DemoInquiry? _record;
  bool _busy = false;
  bool _fetching = false;
  int _requestGeneration = 0;
  String? _error;
  bool _openingPhone = false;
  String? _liveBoundOwner;
  bool _showLiveMedicine = false;
  bool _livePrivacyBusy = false;
  Future<void> _liveTail = Future<void>.value();

  Future<bool> _queueLiveUpdate(DemoInquiry record) {
    final result = Completer<bool>();
    _liveTail = _liveTail
        .then((_) async {
          if (!mounted ||
              _record?.id != record.id ||
              _liveBoundOwner == null ||
              _liveActivityOwner() != _liveBoundOwner) {
            result.complete(false);
            return;
          }
          final updated = await widget.liveActivityService.update(
            _record!,
            medicineNames: [
              for (final item in widget.draft.medicineItems) item.displayName,
            ],
            showMedicine: _showLiveMedicine,
            remoteUpdates: _remoteActivityAllowed,
          );
          result.complete(updated);
        })
        .catchError((Object _) {
          if (!result.isCompleted) result.complete(false);
        });
    return result.future;
  }

  Future<void> _toggleLiveMedicine(bool value) async {
    final record = _record;
    if (_livePrivacyBusy || record == null) return;
    final previous = _showLiveMedicine;
    setState(() {
      _showLiveMedicine = value;
      _livePrivacyBusy = true;
    });
    final applied = await _queueLiveUpdate(record);
    if (!mounted) return;
    if (!applied && !value) {
      final stopped = await widget.liveActivityService.stop();
      if (!mounted) return;
      setState(() {
        _showLiveMedicine = !stopped;
        _error = stopped ? context.l10n.liveHideStopped : context.l10n.liveHideFailed;
      });
    } else if (!applied) {
      setState(() {
        _showLiveMedicine = previous;
        _error = context.l10n.liveShowFailed;
      });
    }
    if (mounted) setState(() => _livePrivacyBusy = false);
  }

  Future<void> _acknowledgeReceipt(String inquiryId) async {
    final repository = widget.repository;
    if (repository is! DurableDemoReceipt) return;
    try {
      await (repository as DurableDemoReceipt).acknowledgeDemoReceipt(
        inquiryId,
      );
    } on Object {
      if (mounted && _record?.id == inquiryId) {
        setState(() => _error = context.l10n.inqCleanupError);
      }
    }
  }

  Future<void> _callPharmacy(Uri uri) async {
    if (_openingPhone) return;
    _openingPhone = true;
    try {
      final opened = await widget.openPhone(uri);
      if (!opened && mounted) setState(() => _error = context.l10n.inqPhoneError);
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.inqPhoneError);
    } finally {
      _openingPhone = false;
    }
  }

  String? _liveActivityOwner() {
    if (widget.liveOwnerForTesting case final override?) return override();
    final source = widget.repository;
    final status = source is ProjectInquiryAdapter ? source.status : source;
    return status is SupabaseDemoInquiryRepository ? status.client.auth.currentUser?.id : null;
  }

  Future<void> _run(
    Future<DemoInquiry> Function() action, {
    bool silent = false,
  }) async {
    final ownerAtStart = _liveActivityOwner();
    if (_busy || (silent && _fetching)) return;
    final generation = ++_requestGeneration;
    if (silent) {
      _fetching = true;
    } else {
      _busy = true;
    }
    if (!silent) {
      setState(() => _error = null);
    }
    try {
      final result = await action().timeout(const Duration(seconds: 12));
      if (mounted && generation == _requestGeneration) {
        final firstReceipt = _record == null;
        setState(() {
          _record = result;
          if (!silent) _error = null;
        });
        if (ownerAtStart != null &&
            ownerAtStart == _liveBoundOwner &&
            ownerAtStart == _liveActivityOwner()) {
          unawaited(_queueLiveUpdate(result));
        }
        if (firstReceipt) {
          unawaited(_loadAdvisory(result));
          unawaited(HapticFeedback.mediumImpact());
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (_scrollController.hasClients) _scrollController.jumpTo(0);
            if (widget.repository is DurableDemoReceipt) {
              unawaited(_acknowledgeReceipt(result.id));
            }
          });
        }
      }
    } on InquiryRepositoryException catch (e) {
      if (mounted && generation == _requestGeneration) setState(() => _error = e.message);
    } catch (_) {
      if (mounted && generation == _requestGeneration) {
        setState(() => _error = context.l10n.inqNetworkError);
      }
    } finally {
      if (silent) {
        _fetching = false;
      } else if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = _record;
    final now = DateTime.now();
    final phase = record?.phaseAt(now);
    final expired = phase == DemoInquiryPhase.expired;
    final target = widget.pharmacies.where((p) => p.id == _selected).firstOrNull;
    final number = target?.phoneNumber?.replaceAll(RegExp(r'[^0-9+]'), '');
    final phone = number != null && RegExp(r'^\+?[0-9]{8,15}$').hasMatch(number)
        ? Uri(scheme: 'tel', path: number)
        : null;
    final waited = record?.createdAt == null || record!.createdAt!.isAfter(now)
        ? null
        : now.difference(record.createdAt!).inMinutes;
    return PopScope(
      canPop: record == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && record != null) Navigator.of(context).popUntil((route) => route.isFirst);
      },
      child: Scaffold(
        appBar: YakriAppBar(
          context: context,
          title: Text(context.l10n.inqTitle),
        ),
        bottomNavigationBar: record == null
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: _busy || _selected == null
                        ? null
                        : () => _run(
                            () => widget.repository.sendDemo(
                              widget.draft,
                              _selected!,
                            ),
                          ),
                    child: Text(
                      _busy ? context.l10n.inqSaving : context.l10n.inqSend,
                    ),
                  ),
                ),
              )
            : null,
        body: SafeArea(
          child: AdaptiveBody(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 24),
              children: [
                if (record == null) ...[
                  Text(
                    _selected == null ? context.l10n.inqChoosePharmacy : context.l10n.inqReview,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(context.l10n.inqReviewHint),
                ] else
                  InquiryReceiptHero(
                    key: ValueKey('receipt-${record.id}'),
                    completed:
                        phase == DemoInquiryPhase.responseReady ||
                        phase == DemoInquiryPhase.waitingReceipt ||
                        phase == DemoInquiryPhase.waitingResponse,
                    title: switch (record.status) {
                      'cancelled' => context.l10n.inqCancelledTitle,
                      'responded' => context.l10n.inqResponseTitle,
                      _ => expired ? context.l10n.inqExpiredTitle : context.l10n.inqReceivedTitle,
                    },
                    subtitle: record.status == 'queued' && !expired
                        ? context.l10n.inqQueuedHint
                        : context.l10n.inqStatusHint,
                  ),
                const SizedBox(height: 24),
                if (record == null) ...[
                  for (final item in widget.draft.medicineItems) Text(item.displayName),
                  const SizedBox(height: 20),
                  Text(
                    widget.initialPharmacyId == null
                        ? context.l10n.inqNearby
                        : context.l10n.inqSelectedPharmacy,
                  ),
                  for (final pharmacy in widget.pharmacies.where(
                    (p) => widget.initialPharmacyId == null || p.id == widget.initialPharmacyId,
                  ))
                    ListTile(
                      selected: _selected == pharmacy.id,
                      leading: Icon(
                        _selected == pharmacy.id ? Icons.check_circle : Icons.circle_outlined,
                      ),
                      onTap: _busy ? null : () => setState(() => _selected = pharmacy.id),
                      title: Text(pharmacy.displayName),
                      subtitle: widget.projectPharmacy
                          ? Text(context.l10n.inqLinkedStaff)
                          : Text(
                              '${pharmacy.address}\n${context.l10n.inqDistanceApprox(pharmacy.distanceMeters)}',
                            ),
                    ),
                ] else ...[
                  if ((phase == DemoInquiryPhase.waitingReceipt ||
                          phase == DemoInquiryPhase.waitingResponse) &&
                      _advisory != null &&
                      _advisoryOwner == _liveActivityOwner())
                    InquiryStockAdvisoryCard(advisory: _advisory!),
                  if (_replyRepository != null &&
                      (phase == DemoInquiryPhase.waitingReceipt ||
                          phase == DemoInquiryPhase.waitingResponse))
                    SwitchListTile(
                      value: _replyEnabled,
                      onChanged: _replyBusy ? null : _setReplyAlerts,
                      title: Text(
                        context.l10n.localeName.startsWith('en')
                            ? 'Reply notifications'
                            : '답변 도착 알림',
                      ),
                      subtitle: _replyError == null ? null : Text(_replyError!),
                    ),
                  if (!kIsWeb &&
                      defaultTargetPlatform == TargetPlatform.iOS &&
                      widget.draft.medicineItems.isNotEmpty) ...[
                    Card(
                      child: SwitchListTile(
                        key: const Key('live-activity-medicine-toggle'),
                        value: _showLiveMedicine,
                        onChanged: _livePrivacyBusy ? null : _toggleLiveMedicine,
                        title: Text(context.l10n.liveMedicineTitle),
                        subtitle: Text(context.l10n.liveMedicineHint),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.local_pharmacy_outlined),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  record.pharmacyName,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.pharmacies
                                    .where((p) => p.id == _selected)
                                    .firstOrNull
                                    ?.address ??
                                '',
                          ),
                          const Divider(height: 28),
                          Text(
                            context.l10n.inqMedicines,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          for (final item in widget.draft.medicineItems)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(item.displayName),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        expired
                            ? context.l10n.inqExpiredTitle
                            : switch (record.status) {
                                'responded' => context.l10n.inqResponseArrived,
                                'received' => context.l10n.inqReceiptConfirmed,
                                'cancelled' => context.l10n.inqCancelled,
                                _ => context.l10n.inqAwaitingReceipt,
                              },
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  if (record.responses.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    if (record.respondedAt != null)
                      Text(
                        '${context.l10n.inqResponseTime}: ${record.respondedAt!.toLocal().toString().split('.').first}',
                      ),
                    if (record.responseExpiresAt != null)
                      Text(
                        '${context.l10n.inqValidTime}: ${record.responseExpiresAt!.toLocal().toString().split('.').first}',
                      ),
                    for (final item in record.responses)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.name),
                        subtitle: Text(
                          phase == DemoInquiryPhase.responseUnverified
                              ? context.l10n.inqUnverified
                              : phase == DemoInquiryPhase.responseStale
                              ? context.l10n.inqStale
                              : switch (item.status) {
                                  'available' => context.l10n.inqResponseAvailable,
                                  'consultation_possible' => context.l10n.inqResponseConsult,
                                  'unavailable' => context.l10n.inqResponseUnavailable,
                                  _ => context.l10n.inqResponseUnknown,
                                },
                        ),
                      ),
                    Text(
                      record.responseOrigin == 'demo_auto'
                          ? context.l10n.inqDemoReply
                          : context.l10n.inqProjectReply,
                    ),
                  ],
                  const SizedBox(height: 12),
                  InquiryWaitingActions(
                    phase: phase!,
                    pharmacyName: target?.displayName ?? record.pharmacyName,
                    phoneNumber: target?.phoneNumber,
                    waitedMinutes: waited,
                    onCall: phone == null ? null : () => _callPharmacy(phone),
                    onChooseAnother: Navigator.of(context).canPop()
                        ? () {
                            widget.onChooseAnotherPharmacy?.call();
                            Navigator.of(context).pop();
                          }
                        : null,
                  ),
                  const SizedBox(height: 12),

                  ExpansionTile(
                    title: Text(context.l10n.inqDetails),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: SelectableText(
                          '${context.l10n.inqNumber}\n${record.id}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                    child: Text(context.l10n.inqHome),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => widget.repository.fetchDemo(record.id),
                          ),
                    label: Text(context.l10n.inqRefresh),
                  ),
                  if (record.status == 'queued' && !expired)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => widget.repository.cancelDemo(record.id),
                            ),
                      child: Text(context.l10n.inqCancel),
                    ),
                  const SizedBox(height: 16),
                  Text(context.l10n.inqProjectDisclaimer),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(_error!, semanticsLabel: _error),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> _openPhoneApp(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
