part of '../r.dart';

/// this class is used to handle icon and graphic data
class Assets {
  final IconsData _icons;
  final Graphics _graphics;

  Assets._() : _icons = const IconsData._(), _graphics = Graphics._();

  IconsData get icons => _icons;

  Graphics get graphics => _graphics;
}

class IconsData {
  const IconsData._();

  Icon get allTales => const Icon(Icons.add);
}

/// this class is used to save handle directory path for the svg and png
class Graphics {
  final SvgAssets _svgIcons;
  final PngAssets _pngIcon;

  Graphics._() : _svgIcons = const SvgAssets._(), _pngIcon = const PngAssets._();

  SvgAssets get svgIcons => _svgIcons;

  PngAssets get pngIcons => _pngIcon;
}

class SvgAssets {
  const SvgAssets._();
}

class PngAssets {
  const PngAssets._();

  String get logo => 'assets/png/logo.png';
}
