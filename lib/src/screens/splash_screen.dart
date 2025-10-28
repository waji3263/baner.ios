// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:whoxachat/app.dart';
// import 'package:whoxachat/src/global/global.dart';
// import 'package:whoxachat/src/Notification/one_signal_service.dart';

// class SplashScreen extends StatefulWidget {
//   const SplashScreen({super.key});

//   @override
//   State<SplashScreen> createState() => _SplashScreenState();
// }

// class _SplashScreenState extends State<SplashScreen> {
//   @override
//   void initState() {
//     navigatToScreen();
//     super.initState();
//   }

//   navigatToScreen() async {
//     Future.delayed(
//       const Duration(seconds: 3),
//       () {
//         Get.offAll(
//           const AppScreen(),
//           transition: Transition.downToUp,
//         );
//         OnesignalService().initialize();
//       },
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: appColorWhite,
//       body: Center(
//         child: Obx(
//           () => languageController.isAppSettingsLoading.value == true
//               ? const SizedBox()
//               : Image.network(
//                   languageController.appSettingsData[0].appLogo!,
//                   height: 150,
//                   width: 300,
//                   fit: BoxFit.contain,
//                 ),
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:whoxachat/app.dart';
import 'package:whoxachat/src/global/global.dart';
import 'package:whoxachat/src/Notification/one_signal_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToScreen();
  }

  void _navigateToScreen() {
    Future.delayed(
      const Duration(seconds: 3),
      () async {
        // Initialize OneSignal before moving to home
        await OnesignalService().initialize();
        Get.offAll(
          const AppScreen(),
          transition: Transition.downToUp,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColorWhite,
      body: Center(
        child: Obx(
          () {
            // Ensure settings have loaded and list is not empty
            if (languageController.isAppSettingsLoading.value ||
                languageController.appSettingsData.isEmpty) {
              return const CircularProgressIndicator();
            }
            final logoUrl = languageController.appSettingsData.first.appLogo;
            return Image.network(
              logoUrl ?? '',
              height: Get.height,
              width: Get.width,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.error),
            );
          },
        ),
      ),
    );
  }
}
