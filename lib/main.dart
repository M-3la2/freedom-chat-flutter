import 'models/app_state.dart';
import 'screens/signinOrSignUp/signin_or_signup_screen.dart';
import 'services/storage_service.dart';
import 'theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  StorageService.loadAll();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'Freedom Chat',
          debugShowCheckedModeBanner: false,
          theme: lightThemeData(context),
          darkTheme: darkThemeData(context),
          themeMode: appState.themeMode,
          home: const SigninOrSignupScreen(),
        );
      },
    );
  }
}
