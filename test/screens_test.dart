import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stronger/app.dart';
import 'package:stronger/data/cloud_sync.dart';
import 'package:stronger/data/local_store.dart';
import 'package:stronger/data/models.dart';
import 'package:stronger/state/app_cubit.dart';

Future<AppCubit> _pumpApp(WidgetTester tester, {required bool onboarded, Size size = const Size(400, 860)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final store = await LocalStore.open();
  final cubit = AppCubit(store);
  if (onboarded) {
    await cubit.completeOnboarding(const Profile(onboarded: true, disclaimerAccepted: true, age: 28), WeekTemplate.standard);
  }
  await tester.pumpWidget(
    RepositoryProvider.value(
      value: CloudSync(store),
      child: BlocProvider.value(value: cubit, child: const StrongerApp()),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  return cubit;
}

Future<void> _loadFonts() async {
  for (final (family, files) in [
    ('Lora', ['Lora-SemiBold.ttf', 'Lora-Italic.ttf']),
    ('NunitoSans', ['NunitoSans-Regular.ttf', 'NunitoSans-SemiBold.ttf', 'NunitoSans-Bold.ttf']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);
  testWidgets('new user lands on onboarding', (tester) async {
    await _pumpApp(tester, onboarded: false);
    expect(find.textContaining('STRONGER'), findsWidgets);
  });

  for (final size in const [Size(360, 740), Size(400, 860), Size(1280, 900)]) {
    testWidgets('every main screen renders at ${size.width.toInt()}px', (tester) async {
      await _pumpApp(tester, onboarded: true, size: size);
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      for (final route in [
        '/',
        '/plan',
        '/library',
        '/muay-thai',
        '/prepare',
        '/fuel',
        '/progress',
        '/settings',
        '/exercise/band_row',
        '/exercise/mt_jab',
        '/routine/recovery',
        '/routine/warmup-normal?focus=upper',
        '/workout',
      ]) {
        // ignore: avoid_print
        print('ROUTE $route');
        router.go(route);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: route);
      }
    });
  }
}
