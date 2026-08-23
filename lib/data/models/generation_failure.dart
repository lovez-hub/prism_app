import 'package:equatable/equatable.dart';

/// Why a generation did not produce an image.
///
/// The distinction matters for the UI: a capacity blip deserves a Retry
/// button, a rejected prompt deserves "edit your prompt" instead.
enum FailureKind { capacity, timeout, contentPolicy }

class GenerationFailure extends Equatable implements Exception {
  const GenerationFailure(this.kind, this.title, this.message);

  const GenerationFailure.capacity()
    : kind = FailureKind.capacity,
      title = 'The renderer is busy',
      message =
          'Too many images are being generated right now. '
          'Your prompt and options are still here — try again in a moment.';

  const GenerationFailure.timeout()
    : kind = FailureKind.timeout,
      title = 'Render timed out',
      message =
          'The job took too long and was dropped. This usually clears up on '
          'a second attempt.';

  const GenerationFailure.contentPolicy()
    : kind = FailureKind.contentPolicy,
      title = 'Prompt was rejected',
      message =
          'This prompt asks for something the model will not draw. '
          'Edit the wording and try again.';

  final FailureKind kind;
  final String title;
  final String message;

  /// Content-policy rejections will fail again with the same input, so we do
  /// not offer a pointless retry.
  bool get isRetryable => kind != FailureKind.contentPolicy;

  @override
  List<Object?> get props => [kind, title, message];
}
