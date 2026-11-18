import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/services/staff_live_activity/staff_live_activity_service.dart';

/// Local activity stays honest when no authorized foreground poll is available.
class StaffLiveActivityControls extends StatefulWidget {
  const StaffLiveActivityControls({
    super.key,
    required this.service,
    required this.lastConfirmedAt,
    required this.recentUnreceivedCount,
  });
  final StaffLiveActivityService service;
  final DateTime? lastConfirmedAt;
  final int recentUnreceivedCount;
  @override
  State<StaffLiveActivityControls> createState() => _StaffLiveActivityControlsState();
}

class _StaffLiveActivityControlsState extends State<StaffLiveActivityControls>
    with WidgetsBindingObserver {
  bool _supported = false, _active = false, _checking = true, _busy = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    final version = ++_generation;
    final state = await widget.service.status();
    if (!mounted || version != _generation) return;
    setState(() {
      _supported = state.supported;
      _active = state.active;
      _checking = false;
    });
    if (state.active && widget.lastConfirmedAt != null) {
      await widget.service.confirmed(widget.lastConfirmedAt!, widget.recentUnreceivedCount);
    }
  }

  @override
  void didUpdateWidget(covariant StaffLiveActivityControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      _generation++;
      _load();
      return;
    }
    if (oldWidget.lastConfirmedAt != widget.lastConfirmedAt) {
      final date = widget.lastConfirmedAt;
      if (date == null) {
        unawaited(widget.service.invalidate());
      } else if (_active) {
        unawaited(widget.service.confirmed(date, widget.recentUnreceivedCount));
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(widget.service.invalidate());
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(widget.service.invalidate());
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final version = _generation;
    if (_active) {
      final stopped = await widget.service.stop();
      if (mounted && version == _generation) {
        setState(() {
          if (stopped) {
            _active = false;
          } else {
            _error = context.l10n.staffLiveStopError;
          }
        });
      }
    } else {
      final started = await widget.service.start();
      if (!mounted || version != _generation) {
        if (started) await widget.service.stop();
        return;
      }
      if (started) {
        setState(() => _active = true);
        final date = widget.lastConfirmedAt;
        if (date != null) await widget.service.confirmed(date, widget.recentUnreceivedCount);
      } else {
        setState(() => _error = context.l10n.staffLiveStartError);
      }
    }
    if (mounted && version == _generation) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.service.canUsePlatform) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(context.l10n.staffLiveTitle, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        Text(context.l10n.staffLiveHint),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('staff-live-activity-toggle'),
          onPressed: _checking || (_active == false && !_supported) || _busy ? null : _toggle,
          icon: const Icon(Icons.lock_outline),
          label: Text(
            _checking
                ? context.l10n.staffLiveChecking
                : _active
                ? context.l10n.staffLiveTurnOff
                : !_supported
                ? context.l10n.staffLiveUnavailable
                : context.l10n.staffLiveTurnOn,
          ),
        ),
        if (_error != null) Text(_error!, key: const Key('staff-live-activity-error')),
        const SizedBox(height: 8),
      ],
    );
  }
}
