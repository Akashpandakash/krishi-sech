enum ChatAuthor { user, assistant }

/// Identifies how an assistant message was produced.
///
/// This is frontend-owned metadata. It does not alter the AI API contract.
enum AiMessageProvenance { remote, local, fallback, unknown }

enum AiResponseType {
  greeting,
  languageSupport,
  cropProblemWheat,
  cropProblemRice,
  cropProblemGeneral,
  irrigationDelayForRain,
  irrigationNormal,
  rainExpected,
  weatherNormal,
  fertilizer,
  pests,
  yellowLeaves,
  cropDisease,
  marketPrice,
  sowingTime,
  governmentSchemes,
  agriculturalExpert,
  general,
}

class ChatMessage {
  const ChatMessage({
    required this.author,
    required this.createdAt,
    this.text,
    this.responseType,
    this.provenance = AiMessageProvenance.unknown,
  });

  final ChatAuthor author;
  final DateTime createdAt;
  final String? text;
  final AiResponseType? responseType;
  final AiMessageProvenance provenance;
}
