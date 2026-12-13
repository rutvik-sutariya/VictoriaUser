// upi_payment_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_utils/src/extensions/internacionalization.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../utils/app_colors.dart';
import '../../utils/text_styles.dart';

class UpiPaymentScreen extends StatefulWidget {
  final String amount;
  final String month;
  final String year;

  const UpiPaymentScreen({
    super.key,
    required this.amount,
    required this.month,
    required this.year,
  });

  @override
  State<UpiPaymentScreen> createState() => _UpiPaymentScreenState();
}

class _UpiPaymentScreenState extends State<UpiPaymentScreen> {
  static const MethodChannel _upiChannel = MethodChannel('upi_apps_channel');

  final String upiId = "ID: 8866708866@icici";
  final String payeeName = "Milk Vendor";

  List<UpiApp> availableUpiApps = [];
  bool isLoadingApps = true;
  bool isLaunching = false;

  final List<UpiApp> allUpiApps = [
    UpiApp(
      name: "PhonePe",
      package: "com.phonepe.app",
      icon: Icons.phone_android,
    ),
    UpiApp(
      name: "Google Pay",
      package: "com.google.android.apps.nbu.paisa.user",
      icon: Icons.account_balance_wallet,
    ),
    UpiApp(
      name: "Paytm",
      package: "net.one97.paytm",
      icon: Icons.payment,
    ),
    UpiApp(
      name: "BHIM UPI",
      package: "in.org.npci.upiapp",
      icon: Icons.mobile_friendly,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadInstalledUpiApps();
  }

  Future<void> _loadInstalledUpiApps() async {
    final candidatePackages = allUpiApps.map((app) => app.package).toList();

    try {
      final result = await _upiChannel.invokeMethod<List<dynamic>>(
        'getInstalledUpiPackages',
        {'packages': candidatePackages},
      );

      final installedSet = result?.whereType<String>().toSet() ?? <String>{};

      if (!mounted) return;
      setState(() {
        availableUpiApps = allUpiApps
            .where((app) => installedSet.contains(app.package))
            .toList();
        isLoadingApps = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        availableUpiApps = [];
        isLoadingApps = false;
      });
    }
  }

  Uri _buildUpiUri({String? txnRef}) {
    final note = "Payment for ${_getMonthName(widget.month)} ${widget.year}";
    return Uri(
      scheme: "upi",
      host: "pay",
      queryParameters: {
        "pa": upiId,
        "pn": payeeName,
        "am": widget.amount,
        "cu": "INR",
        "tn": note,
        if (txnRef != null) "tr": txnRef,
      },
    );
  }

  String get upiUrl => _buildUpiUri().toString();

  Future<void> _launchUpi({UpiApp? upiApp}) async {
    if (isLaunching) return;
    setState(() => isLaunching = true);

    final txnRef = "TXN${DateTime.now().millisecondsSinceEpoch}";
    final uri = _buildUpiUri(txnRef: txnRef);

    try {
      bool launched = false;

      if (upiApp != null) {
        final nativeLaunched = await _upiChannel.invokeMethod<bool>(
          'launchUpiWithPackage',
          {
            'url': uri.toString(),
            'package': upiApp.package,
          },
        );
        launched = nativeLaunched ?? false;
      }

      if (!launched) {
        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      }

      if (!mounted) return;

      if (launched) {
        _showPaymentLaunchedSnackbar(upiApp?.name ?? "UPI App");
      } else {
        _showErrorSnackbar(
          "UPI app open nahi ho paya. Kripya QR code scan karke payment karein.",
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showErrorSnackbar(
        "Payment launch karne mein dikkat aayi. QR code se pay karein.",
      );
    } finally {
      if (mounted) {
        setState(() => isLaunching = false);
      }
    }
  }

  void _copyUpiId() {
    Clipboard.setData(ClipboardData(text: upiId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("UPI ID copy ho gayi"),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showPaymentLaunchedSnackbar(String appName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("$appName khul gaya hai. Payment poora karke wapas aayein."),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBgColor,
      appBar: AppBar(
        title: Text(
          "upiPaymentTitle".tr,
          style: AppTextStyle.medium18.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.appPrimaryDarkColor,
          ),
        ),
        backgroundColor: AppColors.appWhiteColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.appPrimaryDarkColor),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildAmountCard(),
            const SizedBox(height: 24),
            _buildQrCodeSection(),
            const SizedBox(height: 24),
            _buildOrDivider(),
            const SizedBox(height: 24),
            _buildUpiAppsSection(),
            const SizedBox(height: 20),
            _buildDirectUpiButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.appPrimaryDarkColor.withValues(alpha: 0.9),
            AppColors.appPrimaryDarkColor,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.appPrimaryDarkColor.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            "payableAmount".tr,
            style: AppTextStyle.small16.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "₹ ${widget.amount}",
            style: AppTextStyle.extraLarge32.copyWith(
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "For ${_getMonthName(widget.month)} ${widget.year}",
            style: AppTextStyle.small14.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrCodeSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.appWhiteColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            "scanQrToPay".tr,
            style: AppTextStyle.medium18.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.appPrimaryDarkColor,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: QrImageView(
              data: upiUrl,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                upiId,
                style: AppTextStyle.small14.copyWith(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.copy,
                  size: 18,
                  color: AppColors.appPrimaryDarkColor,
                ),
                onPressed: _copyUpiId,
                tooltip: "upiIdCopied".tr,
              ),
            ],
          ),
          Text(
            "scanQrHint".tr,
            style: AppTextStyle.small14.copyWith(color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildOrDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey.shade400, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            "or".tr,
            style: AppTextStyle.small14.copyWith(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(child: Divider(color: Colors.grey.shade400, thickness: 1)),
      ],
    );
  }

  Widget _buildUpiAppsSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.appWhiteColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "installedUpiApps".tr,
            style: AppTextStyle.medium18.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.appPrimaryDarkColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "installedUpiAppsSubtitle".tr,
            style: AppTextStyle.small14.copyWith(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 20),
          if (isLoadingApps)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (availableUpiApps.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.qr_code_2,
                    size: 36,
                    color: AppColors.appPrimaryDarkColor,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "noUpiAppFound".tr,
                    style: AppTextStyle.small14.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "noUpiAppHint".tr,
                    style: AppTextStyle.small12.copyWith(
                      color: Colors.grey.shade600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.9,
              ),
              itemCount: availableUpiApps.length,
              itemBuilder: (context, index) =>
                  _buildUpiAppCard(availableUpiApps[index]),
            ),
        ],
      ),
    );
  }

  Widget _buildUpiAppCard(UpiApp upiApp) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: isLaunching ? null : () => _launchUpi(upiApp: upiApp),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.appPrimaryDarkColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                upiApp.icon,
                size: 28,
                color: AppColors.appPrimaryDarkColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              upiApp.name,
              style: AppTextStyle.small12.copyWith(
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade800,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.appPrimaryDarkColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "pay".tr,
                style: AppTextStyle.small12.copyWith(
                  color: AppColors.appPrimaryDarkColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDirectUpiButton() {
    if (availableUpiApps.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLaunching ? null : () => _launchUpi(),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.appPrimaryDarkColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLaunching
            ? const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        )
            : Text(
          "payWithAnyUpiApp".tr,
          style: AppTextStyle.small16.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  String _getMonthName(String monthNumber) {
    const months = {
      "1": "January",
      "2": "February",
      "3": "March",
      "4": "April",
      "5": "May",
      "6": "June",
      "7": "July",
      "8": "August",
      "9": "September",
      "10": "October",
      "11": "November",
      "12": "December",
    };
    return months[monthNumber] ?? "Month";
  }
}

class UpiApp {
  final String name;
  final String package;
  final IconData icon;

  const UpiApp({
    required this.name,
    required this.package,
    required this.icon,
  });
}