import 'package:flutter/material.dart';
import 'package:lcs_new_age/creature/creature.dart';
import 'package:lcs_new_age/creature/creature_type.dart';
import 'package:lcs_new_age/location/location_type.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/monthly/sleeper_update.dart';

/// Read-only guidance traced to trial.dart, siege.dart, shopsnstuff.dart,
/// map_specials.dart and sleeper_update.dart. Never assigns a workplace, runs an
/// activity, or rolls a prospective outcome.
List<String> sleeperProfessionPerks(Creature person) {
  final id = person.type.id;
  return [
    ...switch (id) {
      CreatureTypeIds.liberalJudge || CreatureTypeIds.conservativeJudge => [
        'Courtroom protection: may handle an LCS trial in the same city; higher infiltration improves the chance. Blocks former-member testimony, halves prosecution strength and makes the jury easier to persuade. Conviction or a guilty plea receives lenient sentencing, not automatic acquittal.',
      ],
      CreatureTypeIds.lawyer => [
        'Free defence: offers pro bono representation at LCS trials in the same city. Uses Law and Persuasion; no acquittal guarantee.',
      ],
      CreatureTypeIds.carSalesman => [
        'Vehicle discount: unlocks sleeper prices when buying vehicles in the same city.',
      ],
      CreatureTypeIds.corporateCEO => [
        'Raid warning: gives advance warning when corporations arrange a mercenary raid.',
      ],
      CreatureTypeIds.insuranceCEO => [
        'Raid warning: gives advance warning of medical-industry raids over unpaid hospital bills.',
      ],
      CreatureTypeIds.agent => [
        'Raid warning: gives advance warning when the CIA plans an attack.',
      ],
      CreatureTypeIds.policeChief => [
        'Slower police pursuit: while stationed at the city police station, slows police hunting before National Guard escalation.',
      ],
      CreatureTypeIds.bankManager => [
        'Bank vault access: a sleeper based at the bank can open its biometric lock after the other locks are cracked. They then leave their job, join the active LCS and receive a bank-robbery charge.',
      ],
      _ => [],
    },
    if (person.workSite?.type == SiteType.policeStation) 'Police raid warning: a sleeper stationed at the city police station can warn of an approaching government raid.',
    if (person.type.ccsMember)
      'CCS raid warning: can give advance warning of CCS attacks.',
  ];
}

/// Describes the issue groups in sleeperInfluence, without sampling its random
/// targets. This is potential influence, never a prediction of opinion gains.
String sleeperInfluenceScope(String id) => switch (id) {
  CreatureTypeIds.childLaborer ||
  CreatureTypeIds.genetic ||
  CreatureTypeIds.guardDog ||
  CreatureTypeIds.bum ||
  CreatureTypeIds.crackhead ||
  CreatureTypeIds.tank ||
  CreatureTypeIds.punk ||
  CreatureTypeIds.goth ||
  CreatureTypeIds.emo ||
  CreatureTypeIds.hippie ||
  CreatureTypeIds.unionWorker =>
    'No political influence from this profession under the influence order.',
  CreatureTypeIds.radioPersonality => 'Undermines conservative AM radio and influences issues across the board; strength depends on the remaining audience.',
  CreatureTypeIds.newsAnchor => 'Undermines conservative cable news and influences issues across the board; strength depends on the remaining audience.',
  CreatureTypeIds.liberalJudge ||
  CreatureTypeIds.conservativeJudge ||
  CreatureTypeIds.lawyer => 'Influences legal and social issues, including civil rights, the death penalty, police conduct, courts, gun control and privacy.',
  CreatureTypeIds.eminentScientist || CreatureTypeIds.labTech =>
    'Influences animal research, genetics, pollution and nuclear power.',
  CreatureTypeIds.corporateCEO || CreatureTypeIds.corporateManager => 'Influences CEO pay, taxes, corporate culture, sweatshops, pollution and civil rights.',
  CreatureTypeIds.bankManager ||
  CreatureTypeIds.auditor ||
  CreatureTypeIds.landlord =>
    'Influences taxes, civil rights, CEO pay, housing and retirement.',
  CreatureTypeIds.deathSquad ||
  CreatureTypeIds.swat ||
  CreatureTypeIds.cop ||
  CreatureTypeIds.policeChief ||
  CreatureTypeIds.gangUnit ||
  CreatureTypeIds.educator ||
  CreatureTypeIds.prisonGuard ||
  CreatureTypeIds.prisoner => 'Influences police conduct, the death penalty, drugs, torture, gun control and prisons.',
  CreatureTypeIds.secretService || CreatureTypeIds.agent =>
    'Influences intelligence, torture, prisons and free speech.',
  CreatureTypeIds.merc => 'Influences gun control.',
  CreatureTypeIds.soldier ||
  CreatureTypeIds.veteran ||
  CreatureTypeIds.militaryPolice ||
  CreatureTypeIds.seal => 'Influences military policy, torture, gun control, women\'s rights and LGBT rights.',
  CreatureTypeIds.sweatshopWorker => 'Influences sweatshops and immigration.',
  CreatureTypeIds.doctor ||
  CreatureTypeIds.nurse ||
  CreatureTypeIds.socialWorker ||
  CreatureTypeIds.nursingHomeAdmin ||
  CreatureTypeIds.nursingHomeAttendant ||
  CreatureTypeIds.dietician ||
  CreatureTypeIds.physicalTherapist =>
    'Influences healthcare, retirement and genetics.',
  CreatureTypeIds.televangelist ||
  CreatureTypeIds.priest ||
  CreatureTypeIds.nun ||
  CreatureTypeIds.painter ||
  CreatureTypeIds.sculptor ||
  CreatureTypeIds.author ||
  CreatureTypeIds.journalist ||
  CreatureTypeIds.psychologist ||
  CreatureTypeIds.musician ||
  CreatureTypeIds.musicCritic ||
  CreatureTypeIds.artCritic ||
  CreatureTypeIds.actor ||
  CreatureTypeIds.teacher ||
  CreatureTypeIds.fashionDesigner ||
  CreatureTypeIds.hairstylist => 'Influences women\'s rights, civil rights, LGBT rights, free speech, drugs and immigration.',
  CreatureTypeIds.president =>
    'Influences three randomly selected issues each month.',
  CreatureTypeIds.ccsArchConservative ||
  CreatureTypeIds.ccsVigilante ||
  CreatureTypeIds.neoNazi ||
  CreatureTypeIds.naziPunk =>
    'Influences opinion against the CCS and one randomly selected issue.',
  _ => 'Influences one randomly selected issue each month.',
};

int _embezzlementBase(String id) => switch (id) {
  CreatureTypeIds.corporateCEO ||
  CreatureTypeIds.president ||
  CreatureTypeIds.insuranceCEO => 50000,
  CreatureTypeIds.eminentScientist ||
  CreatureTypeIds.corporateManager ||
  CreatureTypeIds.bankManager ||
  CreatureTypeIds.auditor ||
  CreatureTypeIds.actuary ||
  CreatureTypeIds.nursingHomeAdmin => 5000,
  _ => 500,
};

String _influenceBonus(String id) => switch (id) {
  CreatureTypeIds.corporateCEO ||
  CreatureTypeIds.president ||
  CreatureTypeIds.eminentScientist ||
  CreatureTypeIds.ccsArchConservative ||
  CreatureTypeIds.policeChief => ' Exceptional profession influence (10 times the usual profession multiplier).',
  CreatureTypeIds.deathSquad ||
  CreatureTypeIds.educator ||
  CreatureTypeIds.televangelist =>
    ' Strong profession influence (3 times the usual profession multiplier).',
  CreatureTypeIds.actor ||
  CreatureTypeIds.gangUnit ||
  CreatureTypeIds.militaryPolice ||
  CreatureTypeIds.seal ||
  CreatureTypeIds.conservativeJudge =>
    ' Strong profession influence (2 times the usual profession multiplier).',
  _ => '',
};

class SleeperProfessionPanel extends StatelessWidget {
  const SleeperProfessionPanel({super.key, required this.person});
  final Creature person;
  static const accent = Color(0xFF245A78);
  static const background = Color(0xFFE2EDF0);

  @override
  Widget build(BuildContext context) {
    final perks = sleeperProfessionPerks(person);
    return Container(
      key: const ValueKey('sleeper-profession-benefits'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: accent),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DefaultTextStyle.merge(
        style: JournalPalette.small.copyWith(color: JournalPalette.ink),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.badge_outlined, color: accent, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sleeper profession benefits',
                    style: TextStyle(
                      color: accent,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${person.type.name} · ${person.sleeperAgent ? 'Sleeper agent' : 'Potential sleeper role'}',
              style: const TextStyle(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Requires staying in their job as a sleeper agent. Joining the active crew does not grant these job benefits.',
            ),
            const SizedBox(height: 10),
            _label('While in the job'),
            if (perks.isEmpty)
              const Text(
                'No special automatic profession benefit. Compare monthly orders and skills below.',
              )
            else
              for (final perk in perks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(perk),
                ),
            const SizedBox(height: 8),
            _label('Monthly orders · choose in Network'),
            Text(
              'Influence: ${sleeperInfluenceScope(person.type.id)}${_influenceBonus(person.type.id)}',
            ),
            const SizedBox(height: 6),
            Text(
              'Uncover secrets: ${sleeperHasDocumentSource(person) ? 'has a profession or workplace document source. Leaks are conditional and can expose the sleeper.' : 'no document source for this profession or recorded workplace; this order cannot produce a leak here.'}',
            ),
            const SizedBox(height: 6),
            Text(
              'Embezzle: \$${_embezzlementBase(person.type.id)} × infiltration per month. Exposure can reduce infiltration or lead to arrest.',
            ),
            const SizedBox(height: 6),
            const Text(
              'Influence uses Charisma, Heart, Intelligence, Persuasion, profession skills and infiltration. Lay Low rebuilds infiltration; theft depends on workplace equipment, and recruitment needs command capacity.',
            ),
            if (person.sleeperAgent) ...[
              const SizedBox(height: 6),
              Text(
                'Current infiltration: ${(person.infiltration * 100).round()}%.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: const TextStyle(color: accent, fontWeight: FontWeight.w700),
    ),
  );
}
