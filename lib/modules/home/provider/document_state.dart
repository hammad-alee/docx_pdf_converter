part of 'document_provider.dart';

sealed class DocumentState {
  const DocumentState();
}

class DocumentInitial extends DocumentState {
  const DocumentInitial();
}

class DocumentPicking extends DocumentState {
  const DocumentPicking();
}

class DocumentPicked extends DocumentState {
  const DocumentPicked(this.document);

  final PickedDocument document;
}

class DocumentPickFailed extends DocumentState {
  const DocumentPickFailed(this.message);

  final String message;
}
