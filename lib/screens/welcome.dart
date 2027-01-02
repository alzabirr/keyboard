import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../style.dart';
import 'spoken.dart';
import 'step.dart';

/// The very first page: the app's name and what it is good for, over a dark photo.
/// The opening's wave lands on the logo, and the words calm down out of the same wave.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, required this.onPressed});
  final VoidCallback onPressed;

  /// The top of the photo. The opening has the same colour, so the one becomes the other.
  static const dark = Color(0xFF121212);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Padding(
          padding: const EdgeInsets.only(top: 32, bottom: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          const Logo(width: 50, color: Colors.white),
                          const SizedBox(width: 13),
                          WaveIn(
                            'Wave Text',
                            delay: .6,
                            style: heading.copyWith(fontSize: 32, height: 1.1, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      header: true,
                      child: const WaveIn(
                        '3x faster than typing',
                        delay: .85,
                        style: TextStyle(
                          fontSize: 23,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFE6E6E6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // From edge to edge, in the middle between the words and the button.
              const Appear(order: 3, child: SpokenWave()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SetupButton('Get started', onPressed: onPressed),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The photo behind [WelcomePage], up to the edges of the screen and darker under the button.
class WelcomePhoto extends StatelessWidget {
  const WelcomePhoto({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: WelcomePage.dark,
      image: DecorationImage(
        image: AssetImage('assets/welcome.jpg'),
        fit: BoxFit.cover,
        // The words stand on the dark top, also on a wide screen.
        alignment: Alignment.topCenter,
      ),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [.68, .9, 1],
          colors: [Color(0x000A0A0A), Color(0xD00A0A0A), Color(0xFF0A0A0A)],
        ),
      ),
    ),
  );
}
