import 'package:equatable/equatable.dart';

/// A Word document the user selected, available at a local [path].
class PickedDocument extends Equatable {
  const PickedDocument({required this.name, required this.path});

  final String name;
  final String path;

  @override
  List<Object?> get props => [name, path];
}