part of '../r.dart';

/// this class is used to handle icon and graphic data
class Assets {
  final Graphics _graphics;

  Assets._() : _graphics = Graphics._();

  Graphics get graphics => _graphics;
}

class IconsData {
  const IconsData._();
}

/// this class is used to save handle directory path for the svg and png
class Graphics {
  final PngAssets _pngIcon;

  Graphics._() : _pngIcon = const PngAssets._();

  PngAssets get pngIcons => _pngIcon;
}

class SvgAssets {
  const SvgAssets._();
}

class PngAssets {
  const PngAssets._();

  String get logo => 'assets/png/logo.png';
}
