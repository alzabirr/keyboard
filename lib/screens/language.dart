import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../keyboard.dart';
import '../style.dart';
import 'step.dart';

const _chosen = Color(0xFFDAD0F8);

/// The page of setup with the language that is listened for.
class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key, required this.model, required this.progress, required this.onNext, this.onClose});
  final KeyboardModel model;
  final double progress;
  final VoidCallback onNext;
  final VoidCallback? onClose;

  void _change(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Theme(
        data: lightTheme,
        child: _PickPage(model: model, progress: progress),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SetupFrame(
    progress: progress,
    onClose: onClose,
    title: 'Select your language',
    text: 'You can change it at any time.',
    buttons: [
      SetupButton('Change language', onPressed: () => _change(context), quiet: true),
      SetupButton('Next', onPressed: onNext),
    ],
    children: [_Row(name: model.status!.language.name, chosen: true)],
  );
}

/// All languages, to choose one from.
class _PickPage extends StatefulWidget {
  const _PickPage({required this.model, required this.progress});
  final KeyboardModel model;
  final double progress;

  @override
  State<_PickPage> createState() => _PickPageState();
}

class _PickPageState extends State<_PickPage> {
  String _query = '';

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder edge(Color color) => OutlineInputBorder(
      borderSide: BorderSide(color: color, width: 2.5),
      borderRadius: BorderRadius.circular(14),
    );
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: widget.model,
            builder: (context, _) {
              final status = widget.model.status!;
              final query = _query.trim().toLowerCase();
              final found = status.languages.where(
                (l) => l.name.toLowerCase().contains(query) || l.ownName.toLowerCase().contains(query),
              );
              return SetupFrame(
                progress: widget.progress,
                title: 'Select a language',
                buttons: [SetupButton('Done', onPressed: _close)],
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: TextField(
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      style: strong,
                      decoration: InputDecoration(
                        hintText: 'Search languages',
                        hintStyle: strong.copyWith(color: const Color(0xFF767676), fontWeight: FontWeight.w500),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(left: 18, right: 12),
                          child: SignIcon(Sign.find, size: 24, color: Color(0xFF767676)),
                        ),
                        prefixIconConstraints: const BoxConstraints(),
                        contentPadding: const EdgeInsets.symmetric(vertical: 17),
                        enabledBorder: edge(const Color(0xFFBDBDBD)),
                        focusedBorder: edge(ink),
                      ),
                    ),
                  ),
                  for (final language in found)
                    _Row(
                      name: language.name,
                      chosen: language.code == status.language.code,
                      onTap: () => widget.model.setLanguage(language),
                    ),
                  if (found.isEmpty) const Text('No language with that name.', style: body),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.name, required this.chosen, this.onTap});
  final String name;
  final bool chosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      button: onTap != null,
      selected: chosen,
      child: SetupBox(
        color: chosen ? _chosen : Colors.white,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Expanded(child: Text(name, style: strong)),
              // Keeps the height the same with and without the mark.
              SizedBox.square(dimension: 26, child: chosen ? const SignIcon(Sign.check, size: 26, color: ink) : null),
            ],
          ),
        ),
      ),
    ),
  );
}
