import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/viewer.dart';
import 'package:flutter_zoom_meeting_sdk/flutter_zoom_meeting_sdk.dart';
import 'package:flutter_zoom_meeting_sdk/models/zoom_meeting_sdk_request.dart';
import 'package:flutter_zoom_meeting_sdk/enums/status_zoom_error.dart';

/// Embeds a Zoom meeting inside the app using the official Zoom Meeting SDK.
///
/// Before joining, the widget asks a Cloud Function (``generateZoomSignature``)
/// for a Zoom JWT signature so the native SDK can authenticate. Set the Zoom
/// SDK credentials as function env vars:
///   firebase functions:config:set zoom.sdk_key="..."
///   firebase functions:config:set zoom.sdk_secret="..."
///
/// [authEndpoint] is the HTTPS URL of the generateZoomSignature function.
class ZoomMeetingView extends StatefulWidget {
  const ZoomMeetingView({
    super.key,
    required this.meetingNumber,
    this.password = '',
    required this.authEndpoint,
    this.role = 0, // 0 = participant, 1 = host/co-host
  });

  final String meetingNumber;
  final String password;
  final String authEndpoint;
  final int role;

  @override
  State<ZoomMeetingView> createState() => _ZoomMeetingViewState();
}

class _ZoomMeetingViewState extends State<ZoomMeetingView> {
  final FlutterZoomMeetingSdk _zoomSdk = FlutterZoomMeetingSdk();
  StreamSubscription? _authSub;
  String? _error;
  bool _connecting = true;
  bool _joined = false;

  @override
  void initState() {
    super.initState();
    _connectAndJoin();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    try {
      _zoomSdk.unInitZoom();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _connectAndJoin() async {
    try {
      // 1. Ask the backend for a Zoom JWT signature.
      final uri = Uri.parse(widget.authEndpoint);
      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'meetingNumber': widget.meetingNumber,
          'role': widget.role,
        }),
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) {
        if (mounted) setState(() => _error = 'Could not get Zoom signature.');
        return;
      }

      final signature = jsonDecode(res.body)['signature'] as String?;
      if (signature == null || signature.isEmpty) {
        if (mounted) setState(() => _error = 'Empty Zoom signature.');
        return;
      }

      // 2. Initialize + authenticate the Zoom SDK.
      await _zoomSdk.initZoom();
      await _zoomSdk.authZoom(jwtToken: signature);

      // 3. Wait for auth result, then join the meeting.
      _authSub = _zoomSdk.onAuthenticationReturn.listen((event) async {
        final status = event.params?.statusEnum;
        if (status == StatusZoomError.success && mounted) {
          try {
            await _zoomSdk.joinMeeting(
              ZoomMeetingSdkRequest(
                meetingNumber: widget.meetingNumber,
                password: widget.password,
                displayName: context.read<ViewerData>().me.fullName,
              ),
            );
            if (mounted) setState(() => _joined = true);
          } catch (e) {
            if (mounted) setState(() => _error = 'Failed to join meeting: $e');
          }
        } else if (mounted) {
          setState(() => _error = 'Zoom authentication failed ($status).');
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Zoom error: $e');
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    if (_connecting) {
      return Scaffold(
        backgroundColor: p.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text('Connecting to Zoom…', style: Txt.body(context)),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: p.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: p.danger),
              const SizedBox(height: 12),
              Text(_error!, style: Txt.body(context), textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      );
    }

    // The Zoom SDK renders its own native meeting UI. We keep a lightweight
    // scaffold so the app stays responsive while the native view is active.
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Text(
          _joined ? 'In Zoom meeting ${widget.meetingNumber}' : 'Joining Zoom meeting…',
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}