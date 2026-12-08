import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

// Internal Imports
import 'firebase_options.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/ride/parent_notifications_screen.dart';
import 'services/notification_service.dart';

// ── MAIN APP ──────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // Initialize notifications asynchronously so it NEVER blocks app launch!
  NotificationService().initialize().then((_) {
    NotificationService().requestPermissions();
  }).catchError((e) {
    debugPrint("Failed to initialize notifications: $e");
  });

  // Start the global notifications listener automatically on Auth state change!
  FirebaseAuth.instance.authStateChanges().listen((User? user) {
    if (user != null) {
      debugPrint("NotificationService: Auth login state detected for ${user.uid}. Starting global listener.");
      NotificationService().startListening(user.uid);
    } else {
      debugPrint("NotificationService: Auth logout state detected. Stopping global listener.");
      NotificationService().stopListening();
    }
  });
  
  runApp(const TeenCabsApp());
}

final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class TeenCabsApp extends StatelessWidget {
  const TeenCabsApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      title: 'TeenCabs',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF024425)),
        useMaterial3: true,
      ),
      home: const _AuthRouter(),
    );
  }
}

class _AuthRouter extends StatelessWidget {
  const _AuthRouter();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF003019),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFE1B878)),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Loading Teen Cabs...',
                    style: TextStyle(
                      color: Color(0xFFE1B878),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // If not logged in -> Display AuthScreen as the front screen
        if (!authSnap.hasData || authSnap.data == null) {
          return const AuthScreen();
        }

        // If logged in -> Fetch user document from Firestore to decide role
        final uid = authSnap.data!.uid;
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
          builder: (context, userSnap) {
            if (userSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: Color(0xFF003019),
                body: Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFE1B878)),
                  ),
                ),
              );
            }

            if (userSnap.hasData && userSnap.data!.exists) {
              final data = userSnap.data!.data() as Map<String, dynamic>?;
              final role = data?['role'] ?? 'teen';
              if (role == 'parent') {
                return FcmTokenRegistrar(
                  uid: uid,
                  isParent: true,
                  child: ParentNotificationsScreen(parentId: uid),
                );
              }
            }

            // Default to Teen Home Screen
            return FcmTokenRegistrar(
              uid: uid,
              isParent: false,
              child: const HomeScreen(),
            );
          },
        );
      },
    );
  }
}

class FcmTokenRegistrar extends StatefulWidget {
  final String uid;
  final Widget child;
  final bool isParent;

  const FcmTokenRegistrar({
    super.key,
    required this.uid,
    required this.child,
    this.isParent = false,
  });

  @override
  State<FcmTokenRegistrar> createState() => _FcmTokenRegistrarState();
}

class _FcmTokenRegistrarState extends State<FcmTokenRegistrar> {
  @override
  void initState() {
    super.initState();
    _registerToken();
  }

  @override
  void didUpdateWidget(FcmTokenRegistrar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _registerToken();
    }
  }

  Future<void> _registerToken() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint("Notification permission status: ${settings.authorizationStatus}");
      final token = await messaging.getToken();
      if (token != null) {
        await FirebaseFirestore.instance.collection('users').doc(widget.uid).update({
          'fcmToken': token,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        debugPrint("FCM Device Token registered for ${widget.uid}: $token");
      }
    } catch (e) {
      debugPrint("Failed to register FCM Device Token: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isParent) {
      return widget.child;
    }

    final topPadding = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        widget.child,
        // Floating sign-out pill for Parent view
        Positioned(
          top: topPadding + 8,
          right: 60,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    title: const Row(
                      children: [
                        Icon(Icons.logout_rounded, color: Color(0xFF024425), size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Sign Out',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF024425),
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    content: const Text(
                      'Are you sure you want to sign out from Teen Cabs?',
                      style: TextStyle(fontSize: 13.5, color: Colors.black87),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF024425),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text(
                          'Sign Out',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await FirebaseAuth.instance.signOut();
                }
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF024425),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE1B878), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.logout_rounded, size: 12, color: Color(0xFFE1B878)),
                    SizedBox(width: 4),
                    Text(
                      'Sign Out',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
