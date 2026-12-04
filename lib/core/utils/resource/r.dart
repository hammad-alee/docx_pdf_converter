import 'package:material_ui/material_ui.dart';

part 'asset/assets.dart';
part 'palette/palette.dart';
part 'theme/theme_data.dart';

class R {
  const R._();

  static late Assets _assets;
  static late Palette _palette;

  /// will be called first
  static void setData() {
    _assets = Assets._();
    _palette = Palette._();
  }

  static Assets get assets => _assets;

  static Palette get palette => _palette;
}
