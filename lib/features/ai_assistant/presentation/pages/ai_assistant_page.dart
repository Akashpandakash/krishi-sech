import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:flutter/services.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/features/ai_assistant/domain/entities/chat_message.dart';
import 'package:krishi_sech/features/ai_assistant/presentation/ai_chat_scope.dart';
import 'package:krishi_sech/features/ai_assistant/presentation/ai_response_content.dart';
import 'package:krishi_sech/features/ai_assistant/presentation/controllers/ai_chat_controller.dart';
import 'package:krishi_sech/features/disease_scan/data/repositories/image_picker_repository.dart';
import 'package:krishi_sech/features/disease_scan/presentation/pages/disease_scan_page.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/weather/presentation/weather_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/features/profile/presentation/profile_scope.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key});

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  AiChatController? _chatController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextController = AiChatScope.of(context);
    if (!identical(nextController, _chatController)) {
      _chatController?.removeListener(_scheduleScrollToBottom);
      _chatController = nextController;
      _chatController!.addListener(_scheduleScrollToBottom);
    }
  }

  @override
  void dispose() {
    _chatController?.removeListener(_scheduleScrollToBottom);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submit([String? suggestedQuestion]) async {
    final question = suggestedQuestion ?? _messageController.text;
    final submitted = await AiChatScope.of(context).submit(question);
    if (submitted && suggestedQuestion == null) _messageController.clear();
  }

  void _scheduleScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _showVoiceMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.voiceFeatureComingNext)),
    );
  }

  Future<void> _openDiseaseScan() async {
    final source = await AppMotion.showBottomSheet<_CropImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.scanCrop,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              _ImageSourceTile(
                key: const Key('disease_take_photo'),
                icon: Icons.camera_alt_outlined,
                label: context.l10n.takePhoto,
                onTap: () =>
                    Navigator.pop(sheetContext, _CropImageSource.camera),
              ),
              const SizedBox(height: 10),
              _ImageSourceTile(
                key: const Key('disease_choose_gallery'),
                icon: Icons.photo_library_outlined,
                label: context.l10n.chooseFromGallery,
                onTap: () =>
                    Navigator.pop(sheetContext, _CropImageSource.gallery),
              ),
              const SizedBox(height: 6),
              TextButton(
                key: const Key('disease_cancel'),
                onPressed: () => Navigator.pop(sheetContext),
                child: Text(context.l10n.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final repository = ImagePickerRepository();
      final path = source == _CropImageSource.camera
          ? await repository.takePhoto()
          : await repository.chooseFromGallery();
      if (path != null && mounted) {
        await Navigator.of(context).pushNamed(
          AppRoutes.diseasePreview,
          arguments: DiseaseScanImageArguments(imagePath: path),
        );
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      final denied =
          error.code.toLowerCase().contains('denied') ||
          error.code.toLowerCase().contains('permission');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            denied
                ? context.l10n.imagePermissionDenied
                : context.l10n.imageCouldNotBeOpened,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.imageCouldNotBeOpened)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AiChatScope.of(context);
    final location = LocationScope.of(context).location;
    final weather = WeatherScope.of(context).weather;
    final hasMessages = controller.messages.isNotEmpty;
    final locationText =
        location?.displayName ?? context.l10n.locationNotSelected;
    final weatherText = weather == null
        ? context.l10n.weatherUnavailable
        : context.l10n.aiWeatherContext(
            weather.temperatureCelsius.round(),
            weather.humidityPercent,
            weather.rainProbabilityPercent ?? 0,
          );

    return ColoredBox(
      color: AppColors.lightBackground,
      child: SafeArea(
        child: Column(
          children: [
            ResponsiveContent(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: _AssistantHeader(
                canPop: Navigator.of(context).canPop(),
                onBack: Navigator.of(context).pop,
                onNewChat: controller.newChat,
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE3ECE5)),
            Expanded(
              child: ListView(
                key: const Key('ai_chat_list'),
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
                children: [
                  ResponsiveContent(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!hasMessages)
                          _AssistantWelcome(
                            key: const Key('ai_welcome_state'),
                            greeting: context.l10n.aiGreetingUser(
                              ProfileScope.maybeOf(context)?.greetingName ??
                                  context.l10n.farmer,
                            ),
                            location: locationText,
                            weather: weatherText,
                            onScan: _openDiseaseScan,
                          ),
                        if (!hasMessages) ...[
                          const SizedBox(height: 18),
                          Text(
                            context.l10n.suggestedQuestions,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          const SizedBox(height: 10),
                          _QuickPrompts(
                            questions: _suggestions(context),
                            enabled: !controller.isTyping,
                            onSelected: _submit,
                          ),
                        ],
                        for (final message in controller.messages) ...[
                          const SizedBox(height: 11),
                          _MessageBubble(message: message),
                        ],
                        if (controller.isTyping) ...[
                          const SizedBox(height: 12),
                          const _TypingIndicator(
                            key: Key('ai_typing_indicator'),
                          ),
                        ],
                        if (controller.canRetry) ...[
                          const SizedBox(height: 10),
                          _RetryCard(onRetry: controller.retry),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Material(
              color: Colors.white,
              elevation: 7,
              shadowColor: const Color(0x1A174E2C),
              child: ResponsiveContent(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                child: _MessageComposer(
                  controller: _messageController,
                  isTyping: controller.isTyping,
                  onCamera: _openDiseaseScan,
                  onVoice: _showVoiceMessage,
                  onSubmit: _submit,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _suggestions(BuildContext context) => [
    context.l10n.suggestIrrigation,
    context.l10n.suggestYellowLeaves,
    context.l10n.suggestFertilizer,
    context.l10n.suggestRain,
    context.l10n.suggestPests,
  ];
}

class _AssistantHeader extends StatelessWidget {
  const _AssistantHeader({
    required this.canPop,
    required this.onBack,
    required this.onNewChat,
  });

  final bool canPop;
  final VoidCallback onBack;
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (canPop)
        IconButton(
          key: const Key('ai_assistant_back'),
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        )
      else
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
        ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.krishiAiAssistant,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              context.l10n.smartFarmingCompanion,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      IconButton.filledTonal(
        key: const Key('ai_new_chat'),
        tooltip: context.l10n.newChat,
        onPressed: onNewChat,
        icon: const Icon(Icons.add_comment_outlined),
      ),
    ],
  );
}

class _AssistantWelcome extends StatelessWidget {
  const _AssistantWelcome({
    super.key,
    required this.greeting,
    required this.location,
    required this.weather,
    required this.onScan,
  });

  final String greeting;
  final String location;
  final String weather;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, Color(0xFFEAF6EC)],
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D174E2C),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Icon(
                Icons.agriculture_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.aiWelcomeMessage,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        _ContextCard(location: location, weather: weather),
        const SizedBox(height: 11),
        _DiseaseScanEntry(onTap: onScan),
      ],
    ),
  );
}

class _QuickPrompts extends StatelessWidget {
  const _QuickPrompts({
    required this.questions,
    required this.enabled,
    required this.onSelected,
  });

  final List<String> questions;
  final bool enabled;
  final ValueChanged<String> onSelected;

  static const _icons = [
    Icons.water_drop_outlined,
    Icons.eco_outlined,
    Icons.science_outlined,
    Icons.cloud_outlined,
    Icons.bug_report_outlined,
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 8.0;
      final singleColumn = constraints.maxWidth < 330;
      final width = singleColumn
          ? constraints.maxWidth
          : (constraints.maxWidth - gap) / 2;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: List.generate(questions.length, (index) {
          final question = questions[index];
          return SizedBox(
            width: width,
            child: AppPressable(
              key: ValueKey('ai_suggestion_$index'),
              enabled: enabled,
              haptic: AppPressableHaptic.selection,
              onTap: () => onSelected(question),
              child: Container(
                constraints: const BoxConstraints(minHeight: 66),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDDE9DF)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F5EA),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _icons[index],
                        size: 19,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        question,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      );
    },
  );
}

class _RetryCard extends StatelessWidget {
  const _RetryCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(left: 37),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8F7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDCE4DD)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.aiServiceUnavailable,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.primaryDark,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 7),
            AppPressable(
              onTap: onRetry,
              child: Container(
                key: const Key('ai_retry_button'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4EC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        context.l10n.retryResponse,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.isTyping,
    required this.onCamera,
    required this.onVoice,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool isTyping;
  final VoidCallback onCamera;
  final VoidCallback onVoice;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      _ComposerAction(
        key: const Key('ai_photo_button'),
        icon: Icons.camera_alt_outlined,
        semanticLabel: context.l10n.scanCrop,
        onTap: onCamera,
      ),
      const SizedBox(width: 5),
      _ComposerAction(
        key: const Key('ai_voice_button'),
        icon: Icons.mic_none_rounded,
        semanticLabel: context.l10n.voiceFeatureComingNext,
        onTap: onVoice,
      ),
      const SizedBox(width: 5),
      Expanded(
        child: TextField(
          key: const Key('ai_question_field'),
          controller: controller,
          minLines: 1,
          maxLines: 4,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => onSubmit(),
          decoration: InputDecoration(
            hintText: context.l10n.askAboutFarm,
            filled: true,
            fillColor: const Color(0xFFF3F8F4),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0xFFDCE8DE)),
            ),
          ),
        ),
      ),
      const SizedBox(width: 5),
      _ComposerAction(
        key: const Key('ai_send_button'),
        icon: Icons.send_rounded,
        semanticLabel: context.l10n.askAboutFarm,
        emphasized: true,
        enabled: !isTyping,
        onTap: onSubmit,
      ),
    ],
  );
}

class _ComposerAction extends StatelessWidget {
  const _ComposerAction({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.emphasized = false,
    this.enabled = true,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool emphasized;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppPressable(
    enabled: enabled,
    onTap: onTap,
    semanticLabel: semanticLabel,
    child: Container(
      width: 44,
      height: 48,
      decoration: BoxDecoration(
        color: emphasized ? AppColors.primaryDark : const Color(0xFFE9F4EB),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        icon,
        size: 22,
        color: enabled
            ? (emphasized ? Colors.white : AppColors.primary)
            : Theme.of(context).disabledColor,
      ),
    ),
  );
}

class _ImageSourceTile extends StatelessWidget {
  const _ImageSourceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F8F2),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFDDE9DF)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFFE0F1E3),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
        ],
      ),
    ),
  );
}

enum _CropImageSource { camera, gallery }

class _DiseaseScanEntry extends StatelessWidget {
  const _DiseaseScanEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: Material(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          key: const Key('scan_crop_disease_entry'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(
                Icons.document_scanner_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.l10n.scanCrop,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContextCard extends StatelessWidget {
  const _ContextCard({required this.location, required this.weather});

  final String location;
  final String weather;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text('$location\n$weather')),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.author == ChatAuthor.user;
    final text = isUser
        ? message.text!
        : message.text ?? localizedAiResponse(context, message.responseType!);
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(message.createdAt));
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = isUser ? screenWidth * 0.82 : screenWidth * 0.82 - 37;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: AppColors.primaryDark,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 7),
          ],
          Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 8),
            decoration: BoxDecoration(
              color: isUser ? AppColors.primaryDark : const Color(0xFFEAF5EC),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(19),
                topRight: const Radius.circular(19),
                bottomLeft: Radius.circular(isUser ? 19 : 5),
                bottomRight: Radius.circular(isUser ? 5 : 19),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  text,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isUser ? Colors.white : AppColors.primaryDark,
                    height: 1.38,
                  ),
                ),
                if (!isUser &&
                    message.provenance != AiMessageProvenance.remote) ...[
                  const SizedBox(height: 7),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _ProvenanceLabel(provenance: message.provenance),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 11,
                    color: isUser ? Colors.white70 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProvenanceLabel extends StatelessWidget {
  const _ProvenanceLabel({required this.provenance});

  final AiMessageProvenance provenance;

  @override
  Widget build(BuildContext context) {
    final isUnknown = provenance == AiMessageProvenance.unknown;
    return Container(
      key: ValueKey('ai_message_provenance_${provenance.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            isUnknown ? Icons.info_outline_rounded : Icons.offline_bolt_rounded,
            size: 13,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              isUnknown
                  ? context.l10n.aiUnknownSourceLabel
                  : context.l10n.aiOfflineGuidanceLabel,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator({super.key});

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.primaryDark,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 7),
          Semantics(
            label: context.l10n.aiTyping,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5EC),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(5),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    final phase = (_controller.value * 3 - index).clamp(
                      0.0,
                      1.0,
                    );
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Opacity(
                        opacity: 0.35 + (phase * 0.65),
                        child: const CircleAvatar(
                          radius: 3.5,
                          backgroundColor: AppColors.primary,
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
