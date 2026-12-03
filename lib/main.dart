import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'features/auth/login_page.dart';
import 'features/garagem/view/garagem_home_page.dart';
import 'features/garagem/viewmodel/garagem_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Em ambientes de teste sem google-services inicializado previamente,
    // os widgets com dependencias injetadas ainda podem ser testados.
  }
  runApp(const GaragemHubApp());
}

class GaragemHubApp extends StatefulWidget {
  final FirebaseAuth? auth;
  final GaragemViewModel? viewModel;

  const GaragemHubApp({
    super.key,
    this.auth,
    this.viewModel,
  });

  @override
  State<GaragemHubApp> createState() => _GaragemHubAppState();
}

class _GaragemHubAppState extends State<GaragemHubApp> {
  late final GaragemViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? GaragemViewModel();
  }

  @override
  void dispose() {
    if (widget.viewModel == null) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.auth ?? FirebaseAuth.instance;

    return MaterialApp(
      title: 'GaragemHub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      home: StreamBuilder<User?>(
        stream: auth.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final user = snapshot.data;
          if (user == null) {
            return LoginPage(auth: auth);
          }

          return GaragemHomePage(
            user: user,
            viewModel: _viewModel,
            auth: auth,
          );
        },
      ),
    );
  }
}
