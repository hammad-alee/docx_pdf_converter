// coverage: false
// coverage:ignore-file

import 'package:injectable/injectable.dart';
import 'package:logger/logger.dart';

// Injectable is a convenient code generator for get_it.
// All you have to do now is annotate your injectable classes with @injectable and let the generator do the work.
// This class is use to generate code to register objects on app start
@module
abstract class RegisterModule {
  @LazySingleton()
  Logger get logger => Logger(level: Level.all, filter: ProductionFilter());
}
