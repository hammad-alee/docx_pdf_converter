// coverage: false
// coverage:ignore-file

import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'di.config.dart';

// Service Locator for  project
final sl = GetIt.I;

// initialization of Service locator
@InjectableInit()
void configureDependencies() => sl.init();
