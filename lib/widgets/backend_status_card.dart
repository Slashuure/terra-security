import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/api_config.dart';
import '../api/api_exception.dart';
import '../theme.dart';
import 'common.dart';

import '../i18n.dart';
/// Live, opt-in health check for the prepared FastAPI backend.
///
/// The demo UI never blocks on this: it only runs when the user asks. That
/// keeps the app usable offline while still proving the API layer works.
class BackendStatusCard extends StatefulWidget {
  const BackendStatusCard({super.key});

  @override
  State<BackendStatusCard> createState() => _BackendStatusCardState();
}

class _BackendStatusCardState extends State<BackendStatusCard> {
  bool _checking = false;
  bool? _online;
  String _detail = tr('Not checked yet. The app works with demo data until you connect a backend.');

  Future<void> _check() async {
    setState(() {
      _checking = true;
    });
    try {
      final Map<String, dynamic> health = await ApiClient().health();
      if (!mounted) {
        return;
      }
      final String service = health['service']?.toString() ?? tr('FastAPI');
      final String version = health['version']?.toString() ?? '';
      final String database = health['database']?.toString() ?? tr('unknown');
      setState(() {
        _online = true;
        _detail = tr('$service ${version.isEmpty ? '' : 'v$version'} \u2022 '
            'database: $database');
      });
      showToast(context, tr('Backend is reachable.'), tone: ToastTone.success);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _online = false;
        _detail = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _checking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color tone = _online == null
        ? AppColors.textMuted
        : (_online! ? AppColors.online : AppColors.danger);

    return TerraCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconTile(
                Icons.dns_outlined,
                color: AppColors.lime,
                size: 32,
                iconSize: 16,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      tr('FastAPI backend'),
                      style: AppText.bodyBright.copyWith(fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    MonoText(
                      ApiConfig.baseUrl,
                      size: 8,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              TerraPill(
                label: _online == null
                    ? tr('NOT CHECKED')
                    : (_online! ? tr('REACHABLE') : tr('OFFLINE')),
                color: tone,
                background: tone.withAlpha(24),
                size: 8,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            _detail,
            style: AppText.micro.copyWith(
              fontSize: 9.5,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: tr('Check connection'),
            icon: Icons.wifi_tethering,
            expanded: false,
            height: 34,
            fontSize: 10.5,
            loading: _checking,
            onTap: _check,
          ),
        ],
      ),
    );
  }
}