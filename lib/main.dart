import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'screens/camera_screen.dart';
import 'screens/history_screen.dart';
import 'services/tflite_service.dart';
import 'theme/one_ui_theme.dart';

/// Application entry point.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI to dark/immersive style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: OneUITheme.surface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // Initialize camera list
  List<CameraDescription> cameras = [];
  try {
    cameras = await availableCameras();
  } catch (e) {
    debugPrint('Error fetching cameras: $e');
  }

  // Initialize TFLite service
  final tfliteService = TFLiteService();
  try {
    await tfliteService.loadModel();
    debugPrint('✅ TFLite model loaded successfully');
  } catch (e) {
    debugPrint('❌ Failed to load TFLite model: $e');
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
      child: DocumentClassifierApp(
        cameras: cameras,
        tfliteService: tfliteService,
      ),
    ),
  );
}

/// Root application widget.
class DocumentClassifierApp extends StatelessWidget {
  final List<CameraDescription> cameras;
  final TFLiteService tfliteService;

  const DocumentClassifierApp({
    super.key,
    required this.cameras,
    required this.tfliteService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PRISM Document Classifier',
      debugShowCheckedModeBanner: false,
      theme: OneUITheme.darkTheme,
      home: MainNavigationShell(
        cameras: cameras,
        tfliteService: tfliteService,
      ),
    );
  }
}

/// Main shell with bottom navigation between Camera and History tabs.
class MainNavigationShell extends StatefulWidget {
  final List<CameraDescription> cameras;
  final TFLiteService tfliteService;

  const MainNavigationShell({
    super.key,
    required this.cameras,
    required this.tfliteService,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OneUITheme.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CameraScreen(
            cameras: widget.cameras,
            tfliteService: widget.tfliteService,
          ),
          const HistoryScreen(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: OneUITheme.surface,
        border: Border(top: BorderSide(color: OneUITheme.divider, width: 0.5)),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: OneUITheme.primaryBlue,
        unselectedItemColor: OneUITheme.textTertiary,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Icon(Icons.camera_alt_outlined),
            ),
            activeIcon: Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Icon(Icons.camera_alt),
            ),
            label: 'Camera',
          ),
          BottomNavigationBarItem(
            icon: Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Icon(Icons.history_outlined),
            ),
            activeIcon: Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Icon(Icons.history),
            ),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
