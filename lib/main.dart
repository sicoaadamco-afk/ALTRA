import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/cloud_sync.dart';
import 'data/local_store.dart';
import 'state/app_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LocalStore.open();
  final sync = CloudSync(store);
  // Sign-in sync is optional; the app never waits long for it.
  await sync.init().timeout(const Duration(seconds: 6), onTimeout: () {});
  runApp(
    RepositoryProvider.value(
      value: sync,
      child: BlocProvider(create: (_) => AppCubit(store), child: const StrongerApp()),
    ),
  );
}
