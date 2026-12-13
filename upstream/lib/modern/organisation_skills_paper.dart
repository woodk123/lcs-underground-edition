import 'package:flutter/material.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/modern/skill_help.dart';

/// Read-only skill display facts, ordered and calculated by the journal.
@immutable
class OrganisationSkillData {
  const OrganisationSkillData({
    required this.id,
    required this.label,
    required this.level,
    required this.help,
  });

  final String id;
  final String label;
  final int level;
  final String help;
}

/// The passive skill paper has no actor, reader or gameplay authority.
class OrganisationSkillsPaperView extends StatelessWidget {
  const OrganisationSkillsPaperView({
    super.key,
    required this.title,
    required this.skills,
  });

  final String title;
  final List<OrganisationSkillData> skills;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        title,
        style: JournalPalette.title.copyWith(fontSize: 17),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      const Divider(height: 7, thickness: 2, color: JournalPalette.ink),
      Expanded(
        child: ListView(
          children: [
            for (final skill in skills)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: JournalPalette.rule),
                  ),
                ),
                child: MechanicsTooltip(
                  key: ValueKey('journal-skill:${skill.id}'),
                  message: skill.help,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(skill.label, style: JournalPalette.body),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${skill.level}',
                        style: JournalPalette.body.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
