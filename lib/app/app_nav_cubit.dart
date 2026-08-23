import 'package:flutter_bloc/flutter_bloc.dart';

/// Which root tab is showing. A cubit rather than local state so deep screens
/// (like "use these settings" on a saved image) can send the user to the
/// composer without passing callbacks down the tree.
class AppNavCubit extends Cubit<int> {
  AppNavCubit() : super(0);

  static const composer = 0;
  static const library = 1;
  static const settings = 2;

  void select(int index) => emit(index);
}
