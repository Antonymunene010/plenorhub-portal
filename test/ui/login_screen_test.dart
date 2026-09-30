import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kcoin_merchant/services/localization_service.dart';
import 'package:kcoin_merchant/ui/screens/login_screen.dart';

class _LoadedAppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _LoadedAppLocalizationsDelegate(this.localizations);

  final AppLocalizations localizations;

  @override
  bool isSupported(Locale locale) => locale == localizations.locale;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(localizations);

  @override
  bool shouldReload(_LoadedAppLocalizationsDelegate old) => false;
}

void main() {
  TextField input(WidgetTester tester, Finder field) =>
      tester.widget<TextField>(
        find.descendant(of: field, matching: find.byType(TextField)),
      );

  Future<void> pumpLogin(WidgetTester tester) async {
    // Compact typography fits the fixed-width Ahem font used by widget tests.
    tester.view.physicalSize = const Size(560, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const locale = Locale('en');
    // Asset I/O must finish outside the fake clock before building the form.
    final localizations = await tester.runAsync(() async {
      final app = await AppLocalizations.delegate.load(locale);
      await GlobalMaterialLocalizations.delegate.load(locale);
      await GlobalCupertinoLocalizations.delegate.load(locale);
      return app;
    });
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const [locale],
        localizationsDelegates: [
          _LoadedAppLocalizationsDelegate(localizations!),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: MerchantLoginScreen(onLoginSuccess: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MerchantLoginScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('login-username')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);
  }

  testWidgets('login uses a symbol-only asset beside the brand name', (
    tester,
  ) async {
    await pumpLogin(tester);
    final image = tester.widget<Image>(find.byType(Image).first);
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/plenorhub_symbol.png',
    );
    expect(find.text('PlenorHub'), findsOneWidget);
  });

  testWidgets(
    'credentials stay paired with stable hints across focus changes',
    (tester) async {
      await pumpLogin(tester);
      final username = find.byKey(const ValueKey('login-username'));
      final password = find.byKey(const ValueKey('login-password'));
      final group = find.byType(AutofillGroup);
      expect(group, findsOneWidget);
      expect(find.descendant(of: group, matching: username), findsOneWidget);
      expect(find.descendant(of: group, matching: password), findsOneWidget);
      expect(
        tester.widget<AutofillGroup>(group).onDisposeAction,
        AutofillContextAction.cancel,
      );
      final usernameController = input(tester, username).controller;
      final passwordController = input(tester, password).controller;
      final usernameFocus = input(tester, username).focusNode;
      final passwordFocus = input(tester, password).focusNode;
      final groupState = tester.state<AutofillGroupState>(group);
      expect(input(tester, password).obscureText, isTrue);
      for (final field in [password, username, password]) {
        await tester.tap(field);
        await tester.pump();
        final emailField = input(tester, username);
        final passwordField = input(tester, password);
        expect(emailField.autofillHints, [AutofillHints.username]);
        expect(passwordField.autofillHints, [AutofillHints.password]);
        expect(emailField.controller, same(usernameController));
        expect(passwordField.controller, same(passwordController));
        expect(emailField.focusNode, same(usernameFocus));
        expect(passwordField.focusNode, same(passwordFocus));
        expect(emailField.focusNode!.hasFocus, field == username);
        expect(passwordField.focusNode!.hasFocus, field == password);
        expect(tester.state<AutofillGroupState>(group), same(groupState));
        expect(emailField.controller!.text, isEmpty);
        expect(passwordField.controller!.text, isEmpty);
      }
      for (final obscure in [false, true]) {
        await tester.tap(
          find.byIcon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          ),
        );
        await tester.pump();
        expect(input(tester, username).autofillHints, [AutofillHints.username]);
        expect(input(tester, password).autofillHints, [AutofillHints.password]);
        expect(input(tester, password).obscureText, obscure);
        expect(input(tester, username).controller, same(usernameController));
        expect(input(tester, password).controller, same(passwordController));
        expect(input(tester, password).focusNode, same(passwordFocus));
        expect(input(tester, password).focusNode!.hasFocus, isTrue);
        expect(input(tester, username).controller!.text, isEmpty);
        expect(input(tester, password).controller!.text, isEmpty);
        expect(tester.state<AutofillGroupState>(group), same(groupState));
      }
    },
  );

  testWidgets('next from username focuses the paired password field', (
    tester,
  ) async {
    await pumpLogin(tester);
    final username = find.byKey(const ValueKey('login-username'));
    final password = find.byKey(const ValueKey('login-password'));
    await tester.enterText(username, 'merchant@example.com');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(input(tester, username).focusNode!.hasFocus, isFalse);
    expect(input(tester, password).focusNode!.hasFocus, isTrue);
    expect(input(tester, username).controller!.text, 'merchant@example.com');
    expect(input(tester, password).controller!.text, isEmpty);
    expect(input(tester, username).autofillHints, [AutofillHints.username]);
    expect(input(tester, password).autofillHints, [AutofillHints.password]);
  });
}
