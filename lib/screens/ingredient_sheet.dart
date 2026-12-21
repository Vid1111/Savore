import 'package:flutter/material.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../widgets.dart';

/// Bottom sheet explaining one ingredient / INS code (loaded from the server).
void showIngredientSheet(BuildContext context, IngredientRef ref) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (ctx) => SafeArea(
      child: AnimatedSize(
        duration: motionFast,
        curve: easeOut,
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 240),
        child: AsyncView<IngredientInfo>(
          loadingHeightFactor: 1,
          load: () => Api.ingredient(ref.id!),
          builder: (context, ing) {
            final t = Theme.of(context).textTheme;
            Widget block(String title, String body) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: t.labelLarge?.copyWith(color: muted)),
                    const SizedBox(height: 2),
                    Text(body, style: t.bodyLarge),
                  ]),
                );

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ing.name, style: t.headlineSmall),
                  Wrap(spacing: 8, children: [
                    if (ing.insCode != null) Chip(label: Text(ing.insCode!)),
                    if (ing.functionalClass != null) Chip(label: Text(ing.functionalClass!)),
                  ]),
                  const SizedBox(height: 12),
                  block('What it is', ing.whatItIs),
                  block('Why it’s used', ing.whyUsed),
                  block('Source', ing.source),
                ],
              ),
            );
          },
        ),
      ),
      ),
    ),
  );
}
