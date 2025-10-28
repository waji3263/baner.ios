// //flutter version 3.19.6
// // ignore_for_file: avoid_print, deprecated_member_use
// import 'dart:io';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:hive_flutter/hive_flutter.dart';
// import 'package:whoxachat/controller/launguage_controller.dart';
// import 'package:whoxachat/native_controller/audio_native_controller.dart';
// import 'package:whoxachat/src/global/api_helper.dart';
// import 'package:whoxachat/src/global/global.dart';
// import 'package:whoxachat/src/global/socket_initiallize.dart';
// import 'package:whoxachat/src/global/strings.dart';
// import 'package:whoxachat/src/screens/splash_screen.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:timezone/data/latest.dart' as tz;
// import 'package:whoxachat/src/screens/user/api_config_screen.dart';

// @pragma('vm:entry-point')
// Future<void> _firebasebackgroundmessagehendler(RemoteMessage message) async {
//   print("BackgroundDATA:${message.data.toString()}");
//   print("BackgroundTITLE:${message.notification!.title}");
//   await Firebase.initializeApp();
// }

// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();

//   await Firebase.initializeApp();
//   if (Platform.isIOS) {
//     AudioManager.listenToLogs();
//   }

//   FirebaseMessaging.onBackgroundMessage(_firebasebackgroundmessagehendler);
//   WidgetsBinding.instance.renderView.automaticSystemUiAdjustment = false;

//   Directory directory = await getApplicationDocumentsDirectory();

//   tz.initializeTimeZones();

//   Hive.init(directory.path);

//   if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
//     await Hive.initFlutter(appName);
//   } else {
//     await Hive.initFlutter();
//   }
//   await openHiveBox(userdata);

//   await Get.put(LanguageController())
//       .getLanguageTranslation(lnId: Hive.box(userdata).get(lnId) ?? "");

//   runApp(GestureDetector(
//     onTap: () => FocusScope.of(Get.context!).unfocus(),
//     child: GetMaterialApp(
//       onInit: () {
//         if (Hive.box(userdata).get(userId) == "" ||
//             Hive.box(userdata).get(userId) == null) {
//           if (kDebugMode) {
//             print("NO USER ID AVAILABLE");
//           }
//         } else {
//           initSocket();
//         }
//       },
//       debugShowCheckedModeBanner: false,
//       title: appName,
//       color: Colors.white,
//       theme: ThemeData(primarySwatch: Colors.blue, fontFamily: 'Poppins'),
//       home: Obx(
//         () => Directionality(
//           textDirection: Get.find<LanguageController>().textDirection(),
//           child: ApiHelper.baseUrl == ApiHelper.staticBaseUrl
//               ? const SplashScreen()
//               : const ApiConfigScreen(),
//         ),
//       ),
//     ),
//   ));
// }

// Future<void> openHiveBox(String boxName) async {
//   final box = await Hive.openBox(boxName).onError((error, stackTrace) async {
//     final Directory dir = await getApplicationDocumentsDirectory();
//     final String dirPath = dir.path;

//     File dbFile = File('$dirPath/$boxName.hive');
//     File lockFile = File('$dirPath/$boxName.lock');
//     if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
//       dbFile = File('$dirPath/$appName/$boxName.hive');
//       lockFile = File('$dirPath/$appName/$boxName.lock');
//     }
//     await dbFile.delete();
//     await lockFile.delete();
//     await Hive.openBox(boxName);
//     throw 'Failed to open $boxName Box\nError: $error';
//   });

//   if (box.length > 500) {
//     box.clear();
//   }
// }

// SocketIntilized socketIntilized = SocketIntilized();

// Future<void> initSocket() async {
//   if (Hive.box(userdata).get(authToken) != '' &&
//       Hive.box(userdata).get(authToken) != null) {
//     await socketIntilized.initlizedsocket();
//   }
// }

// variat-2

import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:whoxachat/controller/launguage_controller.dart';
import 'package:whoxachat/native_controller/audio_native_controller.dart';
import 'package:whoxachat/src/global/api_helper.dart';
import 'package:whoxachat/src/global/global.dart';
import 'package:whoxachat/src/global/socket_initiallize.dart';
import 'package:whoxachat/src/global/strings.dart';
import 'package:whoxachat/src/screens/splash_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:whoxachat/src/screens/user/api_config_screen.dart';

@pragma('vm:entry-point')
Future<void> _firebasebackgroundmessagehendler(RemoteMessage message) async {
  print("BackgroundDATA:${message.data.toString()}");
  print("BackgroundTITLE:${message.notification!.title}");
  // Firebase is already initialized in main, no need to initialize again
}

// Global variables for caching
late Directory _appDirectory;
bool _isInitialized = false;
final SocketIntilized socketIntilized = SocketIntilized();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Only critical initialization that must happen before UI
  await _initializeCriticalServices();

  // Start the app immediately
  runApp(MyApp());

  // Initialize heavy operations after the first frame
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _initializeHeavyOperations();
  });
}

/// Initialize only critical services needed before UI renders
Future<void> _initializeCriticalServices() async {
  try {
    // Firebase initialization (only once)
    await Firebase.initializeApp();

    // Set up background message handler
    FirebaseMessaging.onBackgroundMessage(_firebasebackgroundmessagehendler);

    // Cache app directory for later use
    _appDirectory = await getApplicationDocumentsDirectory();

    // Initialize timezone data (lightweight)
    tz.initializeTimeZones();

    // iOS specific audio setup (if needed immediately)
    if (Platform.isIOS) {
      AudioManager.listenToLogs();
    }

    // Disable automatic system UI adjustment
    WidgetsBinding.instance.renderView.automaticSystemUiAdjustment = false;
  } catch (e) {
    if (kDebugMode) {
      print('Critical initialization error: $e');
    }
  }
}

/// Initialize heavy operations after UI is rendered
Future<void> _initializeHeavyOperations() async {
  if (_isInitialized) return;

  try {
    // Initialize Hive
    await _initializeHive();

    // Initialize language controller and translations
    await _initializeLanguage();

    // Initialize socket connection
    await _initializeSocket();

    _isInitialized = true;
  } catch (e) {
    if (kDebugMode) {
      print('Heavy initialization error: $e');
    }
    // You might want to show an error dialog or retry mechanism here
  }
}

/// Initialize Hive database
Future<void> _initializeHive() async {
  try {
    Hive.init(_appDirectory.path);

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      await Hive.initFlutter(appName);
    } else {
      await Hive.initFlutter();
    }

    // Open essential boxes
    await openHiveBox(userdata);
  } catch (e) {
    if (kDebugMode) {
      print('Hive initialization error: $e');
    }
    rethrow;
  }
}

/// Initialize language controller and load translations
Future<void> _initializeLanguage() async {
  try {
    final languageController = Get.put(LanguageController());

    // Get saved language ID, default to empty string
    final savedLanguageId = await _getSavedLanguageId();

    // Load translations asynchronously
    await languageController.getLanguageTranslation(lnId: savedLanguageId);
  } catch (e) {
    if (kDebugMode) {
      print('Language initialization error: $e');
    }
    // Continue without translations rather than blocking the app
  }
}

/// Get saved language ID safely
Future<String> _getSavedLanguageId() async {
  try {
    final box = Hive.box(userdata);
    return box.get(lnId) ?? "";
  } catch (e) {
    if (kDebugMode) {
      print('Error getting language ID: $e');
    }
    return "";
  }
}

/// Initialize socket connection
Future<void> _initializeSocket() async {
  try {
    final box = Hive.box(userdata);
    final userIdValue = box.get(userId);
    final authTokenValue = box.get(authToken);

    if (userIdValue == null ||
        userIdValue == "" ||
        authTokenValue == null ||
        authTokenValue == "") {
      if (kDebugMode) {
        print("NO USER ID OR AUTH TOKEN AVAILABLE");
      }
      return;
    }

    // Initialize socket connection
    await socketIntilized.initlizedsocket();
  } catch (e) {
    if (kDebugMode) {
      print('Socket initialization error: $e');
    }
    // Continue without socket rather than crashing
  }
}

/// Optimized Hive box opening with better error handling
Future<void> openHiveBox(String boxName) async {
  try {
    final box = await Hive.openBox(boxName);

    // Clear box if it gets too large (performance optimization)
    if (box.length > 500) {
      await box.clear();
    }
  } catch (error) {
    if (kDebugMode) {
      print('Error opening Hive box $boxName: $error');
    }

    // Try to recover by deleting corrupted files
    await _recoverHiveBox(boxName);
  }
}

/// Recover corrupted Hive box
Future<void> _recoverHiveBox(String boxName) async {
  try {
    final String dirPath = _appDirectory.path;

    File dbFile = File('$dirPath/$boxName.hive');
    File lockFile = File('$dirPath/$boxName.lock');

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      dbFile = File('$dirPath/$appName/$boxName.hive');
      lockFile = File('$dirPath/$appName/$boxName.lock');
    }

    // Delete corrupted files
    if (await dbFile.exists()) await dbFile.delete();
    if (await lockFile.exists()) await lockFile.delete();

    // Try to open the box again
    await Hive.openBox(boxName);

    if (kDebugMode) {
      print('Successfully recovered Hive box: $boxName');
    }
  } catch (e) {
    if (kDebugMode) {
      print('Failed to recover Hive box $boxName: $e');
    }
    rethrow;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: appName,
        color: Colors.white,
        theme: ThemeData(primarySwatch: Colors.blue, fontFamily: 'Poppins'),
        home: _buildHome(),
      ),
    );
  }

  Widget _buildHome() {
    return GetBuilder<LanguageController>(
      init: LanguageController(),
      builder: (controller) {
        return Directionality(
          textDirection: controller.textDirection(),
          child: ApiHelper.baseUrl == ApiHelper.staticBaseUrl
              ? const OptimizedSplashScreen()
              : const ApiConfigScreen(),
        );
      },
    );
  }
}

/// Enhanced splash screen that handles loading states
class OptimizedSplashScreen extends StatefulWidget {
  const OptimizedSplashScreen({Key? key}) : super(key: key);

  @override
  State<OptimizedSplashScreen> createState() => _OptimizedSplashScreenState();
}

class _OptimizedSplashScreenState extends State<OptimizedSplashScreen> {
  bool _isLoading = true;
  String _loadingMessage = "Initializing...";

  @override
  void initState() {
    super.initState();
    _waitForInitialization();
  }

  Future<void> _waitForInitialization() async {
    // Show loading for a minimum time for better UX
    final minimumLoadTime = Future.delayed(const Duration(milliseconds: 1500));

    // Wait for heavy operations to complete
    while (!_isInitialized) {
      setState(() {
        _loadingMessage = "Loading data...";
      });
      await Future.delayed(const Duration(milliseconds: 100));
    }

    // Ensure minimum loading time
    await minimumLoadTime;

    setState(() {
      _isLoading = false;
    });

    // Navigate to the actual splash screen or next screen
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const SplashScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Your app logo here
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                _loadingMessage,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return const SplashScreen();
  }
}
