part of 'preview_provider.dart';

sealed class PreviewState {
  const PreviewState();
}

class PreviewLoading extends PreviewState {
  const PreviewLoading();
}

class PreviewReady extends PreviewState {
  const PreviewReady(this.content);

  final DocumentContent content;
}

class PreviewFailed extends PreviewState {
  const PreviewFailed(this.message);

  final String message;
}
