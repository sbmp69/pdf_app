import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:local_auth/local_auth.dart';
import '../../../../core/widgets/banner_ad_widget.dart';
import '../../../../core/services/purchase_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _appLockEnabled = false;
  bool _autoSaveGallery = true;
  String _scanQuality = 'High';

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _appLockEnabled = prefs.getBool('app_lock_enabled') ?? false;
      _autoSaveGallery = prefs.getBool('auto_save_gallery') ?? true;
      _scanQuality = prefs.getString('scan_quality') ?? 'High';
    });
  }

  Future<void> _toggleAppLock(bool value) async {
    final LocalAuthentication auth = LocalAuthentication();
    final bool canAuthenticateWithBiometrics = await auth.canCheckBiometrics;
    final bool canAuthenticate = canAuthenticateWithBiometrics || await auth.isDeviceSupported();

    if (!canAuthenticate) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Device does not support authentication')));
      }
      return;
    }

    try {
      final bool didAuthenticate = await auth.authenticate(
        localizedReason: value ? 'Authenticate to enable App Lock' : 'Authenticate to disable App Lock',
      );

      if (didAuthenticate) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('app_lock_enabled', value);
        setState(() {
          _appLockEnabled = value;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Authentication failed or canceled')));
      }
    }
  }

  Future<void> _toggleAutoSave(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_save_gallery', value);
    setState(() {
      _autoSaveGallery = value;
    });
  }
  
  Future<void> _setScanQuality(String quality) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('scan_quality', quality);
    setState(() {
      _scanQuality = quality;
    });
  }

  Future<void> _launchEmail() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'hi@conneural.ai',
      query: 'subject=PDF Master App Support Request',
    );
    if (!await launchUrl(emailLaunchUri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open email client')));
      }
    }
  }

  Future<void> _launchStore() async {
    final Uri url = Uri.parse('https://play.google.com/store/apps/details?id=com.sbmp69.pdfmaster');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open app store')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        children: [
          _buildPremiumCard(),
          const SizedBox(height: 24),
          _buildSectionHeader('GENERAL'),
          _buildCard([
            _buildListTile(
              icon: Icons.cloud_sync,
              iconColor: Colors.blue,
              title: 'Cloud Backup',
              subtitle: 'Not connected',
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cloud Sync requires Pro account')),
                );
              },
            ),
            const Divider(height: 1, indent: 56),
            _buildSwitchTile(
              icon: Icons.security,
              iconColor: Colors.green,
              title: 'App Lock (Biometric)',
              subtitle: 'Require auth on open',
              value: _appLockEnabled,
              onChanged: _toggleAppLock,
            ),
          ]),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: BannerAdWidget(),
          ),
          const SizedBox(height: 24),
          _buildSectionHeader('SCANNER'),
          _buildCard([
            _buildListTile(
              icon: Icons.document_scanner,
              iconColor: Colors.purple,
              title: 'Default Scan Quality',
              subtitle: _scanQuality,
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final result = await showDialog<String>(
                  context: context,
                  builder: (context) => SimpleDialog(
                    title: const Text('Scan Quality'),
                    children: ['Low', 'Medium', 'High', 'Maximum'].map((e) => SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, e),
                      child: Text(e, style: const TextStyle(fontSize: 16)),
                    )).toList(),
                  )
                );
                if (result != null) _setScanQuality(result);
              },
            ),
            const Divider(height: 1, indent: 56),
            _buildSwitchTile(
              icon: Icons.image,
              iconColor: Colors.orange,
              title: 'Auto-save to Gallery',
              subtitle: 'Save scans as images',
              value: _autoSaveGallery,
              onChanged: _toggleAutoSave,
            ),
          ]),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: BannerAdWidget(),
          ),
          const SizedBox(height: 24),
          _buildSectionHeader('ABOUT & SUPPORT'),
          _buildCard([
            _buildListTile(
              icon: Icons.mail_outline,
              iconColor: Colors.redAccent,
              title: 'Contact Support',
              subtitle: 'hi@conneural.ai',
              trailing: const Icon(Icons.chevron_right),
              onTap: _launchEmail,
            ),
            const Divider(height: 1, indent: 56),
            _buildListTile(
              icon: Icons.star_border,
              iconColor: Colors.amber,
              title: 'Rate Us',
              subtitle: 'Love the app? Let us know!',
              trailing: const Icon(Icons.chevron_right),
              onTap: _launchStore,
            ),
            const Divider(height: 1, indent: 56),
            _buildListTile(
              icon: Icons.info_outline,
              iconColor: Colors.grey,
              title: 'Version',
              trailing: const Text('1.0.2+3', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            ),
          ]),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: BannerAdWidget(),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildPremiumCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFFE0C3FC), Color(0xFF8EC5FC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ]
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _showProSheet,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.diamond, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'ScanPro Premium',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Unlock all features & remove ads',
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, bottom: 8.0),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.grey.shade600,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)) : null,
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: iconColor,
      ),
    );
  }

  void _showProSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: ValueListenableBuilder<bool>(
          valueListenable: PurchaseService.instance.isProNotifier,
          builder: (context, isPro, _) {
            if (isPro) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified, color: Colors.green, size: 48),
                  const SizedBox(height: 12),
                  const Text('PDF Master Pro is Active', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('You have an ad-free experience and 50 AI chats/day.'),
                  const SizedBox(height: 20),
                  ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
                ],
              );
            }
            return ValueListenableBuilder(
              valueListenable: PurchaseService.instance.productsNotifier,
              builder: (context, products, _) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Upgrade to PDF Master Pro', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    const ListTile(dense: true, leading: Icon(Icons.block, color: Colors.green), title: Text('100% Ad-Free Experience')),
                    const ListTile(dense: true, leading: Icon(Icons.chat_bubble_outline, color: Colors.blue), title: Text('50 AI PDF Chats per Day (vs 5 free)')),
                    const SizedBox(height: 12),
                    if (products.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('Subscription plans will appear once configured in Google Play Console.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                      )
                    else
                      ...products.map((product) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ElevatedButton(
                          onPressed: () async {
                            await PurchaseService.instance.buyProduct(product);
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: Text('${product.title} — ${product.price}'),
                        ),
                      )),
                    TextButton(
                      onPressed: () async {
                        await PurchaseService.instance.restorePurchases();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Restoring purchases...')));
                        }
                      },
                      child: const Text('Restore Purchases'),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
