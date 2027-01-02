import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../keyboard.dart';
import '../motion.dart';
import '../style.dart';
import 'how.dart';
import 'step.dart';

/// The page of setup where one of the two ways to talk is chosen, and a phone shows how it looks.
class WayPage extends StatelessWidget {
  const WayPage({
    super.key,
    required this.way,
    required this.progress,
    required this.onChanged,
    required this.onNext,
    this.onClose,
  });
  final Way way;
  final double progress;
  final ValueChanged<Way> onChanged;
  final VoidCallback onNext;
  final VoidCallback? onClose;

  /// What the page needs besides the phone, without and with the line for Close.
  static const _rest = (424.0, 462.0);

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context);
    final room = screen.size.height - screen.viewPadding.vertical - (onClose == null ? _rest.$1 : _rest.$2);
    final phone = room.clamp(220.0, (screen.size.width - 48).clamp(220.0, 440.0));
    // A high screen has more room than the phone can use.
    final spare = ((room - phone) / 4).clamp(0.0, 14.0);
    return SetupFrame(
      progress: progress,
      onClose: onClose,
      title: 'How do you want to talk?',
      buttons: [SetupButton('Next', onPressed: onNext)],
      children: [
        // As large as the page allows, so that both ways stay in sight below it.
        Container(
          height: phone,
          decoration: BoxDecoration(color: phoneCard, borderRadius: BorderRadius.circular(26)),
          clipBehavior: Clip.antiAlias,
          child: AnimatedSwitcher(
            duration: still(context) ? Duration.zero : const Duration(milliseconds: 300),
            // Starts from the beginning for the other way.
            child: TalkingPhone(key: ValueKey(way), way: way),
          ),
        ),
        const SizedBox(height: 12),
        _Option(
          name: 'Floating bubble',
          text: 'Next to your own keyboard',
          spare: spare,
          chosen: way == Way.bubble,
          onTap: () => onChanged(Way.bubble),
        ),
        const SizedBox(height: 10),
        _Option(
          name: 'Voice keyboard',
          text: 'A microphone instead of letters',
          spare: spare,
          chosen: way == Way.keyboard,
          onTap: () => onChanged(Way.keyboard),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.name,
    required this.text,
    required this.spare,
    required this.chosen,
    required this.onTap,
  });
  final String name;
  final String text;

  /// Added above and below the words.
  final double spare;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: chosen,
    child: SetupBox(
      color: chosen ? const Color(0xFFDAD0F8) : Colors.white,
      faint: !chosen,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 7 + spare, 14, 8 + spare),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: strong.copyWith(height: 1.25)),
                  Text(text, style: body.copyWith(fontSize: 14, height: 1.35, color: const Color(0xFF444444))),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: chosen ? ink : Colors.white,
                border: Border.all(color: chosen ? ink : const Color(0xFF8A8A8A), width: 2.5),
                shape: BoxShape.circle,
              ),
              child: chosen ? const SignIcon(Sign.check, size: 17, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    ),
  );
}
