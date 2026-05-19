import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';

class SupportPage extends StatefulWidget {
  const SupportPage({super.key});

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  String _phoneFollowup = '';
  String _phoneAffairs = '';
  String _email = '';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadContactSettings();
  }

  Future<void> _loadContactSettings() async {
    try {
      final response = await ApiClient().get(ApiEndpoints.contactSettings);
      if (response.data != null && response.data['success'] == true) {
        final data = response.data['data'] as Map<String, dynamic>? ?? {};
        if (mounted) {
          setState(() {
            _phoneFollowup = data['phone_followup']?.toString() ?? '';
            _phoneAffairs  = data['phone_affairs']?.toString() ?? '';
            _email         = data['email']?.toString() ?? '';
            _loaded = true;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  void _openEmail(String email) {
    if (email.isEmpty) return;
    launchUrl(
      Uri.parse('mailto:$email'),
      mode: LaunchMode.externalApplication,
    );
  }

  void _openWhatsApp(String phone) {
    if (phone.isEmpty) return;
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    launchUrl(
      Uri.parse('https://wa.me/$digits'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المساعدة والدعم')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _SupportOption(
              icon: Icons.email_outlined,
              title: 'الدعم عبر البريد',
              subtitle: _loaded ? (_email.isNotEmpty ? _email : '—') : '...',
              onTap: () => _openEmail(_email),
            ),
            // متابعة - shown while loading or when number is set
            if (!_loaded || _phoneFollowup.isNotEmpty)
              _SupportOption(
                icon: FontAwesomeIcons.whatsapp,
                title: 'اتصل بنا : متابعة',
                subtitle: _loaded ? _phoneFollowup : '...',
                onTap: () => _openWhatsApp(_phoneFollowup),
                iconColor: const Color(0xFF25D366),
              ),
            // شؤون - shown while loading or when number is set
            if (!_loaded || _phoneAffairs.isNotEmpty)
              _SupportOption(
                icon: FontAwesomeIcons.whatsapp,
                title: 'اتصل بنا : شؤون',
                subtitle: _loaded ? _phoneAffairs : '...',
                onTap: () => _openWhatsApp(_phoneAffairs),
                iconColor: const Color(0xFF25D366),
              ),
          ],
        ),
      ),
    );
  }
}

class _SupportOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;

  const _SupportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppTheme.primaryColor;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
