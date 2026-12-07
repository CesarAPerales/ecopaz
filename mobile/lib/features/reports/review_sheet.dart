import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/stars.dart';

/// Resultado de la hoja de calificación.
class ReviewResult {
  const ReviewResult({
    required this.stars,
    required this.tags,
    required this.comment,
    this.resolved,
  });

  /// `null` cuando no se pregunta si quedó resuelto (recolecciones).
  final bool? resolved;
  final int stars;
  final List<String> tags;
  final String comment;
}

/// Hoja inferior para confirmar un trabajo y calificar el servicio.
/// Con [askResolved] separa las dos preguntas: "¿quedó resuelto?" (dato
/// objetivo) y "¿cómo fue el servicio?" (opinión en estrellas).
Future<ReviewResult?> showReviewSheet(
  BuildContext context, {
  required String title,
  required bool askResolved,
}) {
  return showModalBottomSheet<ReviewResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF063D24),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _ReviewSheet(title: title, askResolved: askResolved),
  );
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.title, required this.askResolved});

  final String title;
  final bool askResolved;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  final TextEditingController _comment = TextEditingController();
  final Set<String> _tags = <String>{};
  bool? _resolved;
  int _stars = 0;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  List<String> get _visibleTags => _stars >= 4 ? positiveTags : negativeTags;

  void _setStars(int value) {
    setState(() {
      _stars = value;
      _tags.removeWhere((t) => !_visibleTags.contains(t));
      _error = null;
    });
  }

  void _submit() {
    if (widget.askResolved && _resolved == null) {
      setState(() => _error = 'Indica si el problema quedó resuelto.');
      return;
    }
    if (_stars == 0) {
      setState(() => _error = 'Elige de 1 a 5 estrellas.');
      return;
    }
    final comment = _comment.text.trim();
    if (_stars <= 2 && comment.length < 5 && _tags.isEmpty) {
      setState(() => _error = 'Con 1 o 2 estrellas cuéntanos el motivo.');
      return;
    }
    Navigator.of(context).pop(
      ReviewResult(
        resolved: widget.askResolved ? _resolved : null,
        stars: _stars,
        tags: _tags.toList(),
        comment: comment,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title, style: AppText.arvo(size: 20, weight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (widget.askResolved) ...[
                Text('¿Quedó resuelto el problema?', style: AppText.arvo(size: 15, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    AppChoiceChip(
                      label: 'Sí, quedó limpio',
                      icon: Icons.check_circle_outline_rounded,
                      selected: _resolved == true,
                      onSelected: (_) => setState(() {
                        _resolved = true;
                        _error = null;
                      }),
                    ),
                    const SizedBox(width: 8),
                    AppChoiceChip(
                      label: 'No',
                      icon: Icons.highlight_off_rounded,
                      selected: _resolved == false,
                      onSelected: (_) => setState(() {
                        _resolved = false;
                        _error = null;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
              Text('¿Cómo fue el servicio?', style: AppText.arvo(size: 15, weight: FontWeight.w700)),
              const SizedBox(height: 6),
              StarPicker(value: _stars, onChanged: _setStars),
              if (_stars > 0) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in _visibleTags)
                      AppChoiceChip(
                        label: ratingTagLabels[tag] ?? tag,
                        selected: _tags.contains(tag),
                        onSelected: (on) => setState(() {
                          if (on) {
                            _tags.add(tag);
                          } else {
                            _tags.remove(tag);
                          }
                          _error = null;
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _comment,
                maxLength: 300,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                style: AppText.arvo(size: 15),
                decoration: AppInputs.decoration(
                  _stars > 0 && _stars <= 2 ? 'Cuéntanos qué pasó' : 'Comentario (opcional)',
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: Text(_error!, style: AppText.arvo(size: 13, color: AppColors.error)),
                ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'Enviar',
                icon: Icons.send_rounded,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
