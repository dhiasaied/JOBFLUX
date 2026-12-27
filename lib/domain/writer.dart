import 'models.dart';

enum MailGoal {
  intro('Introduce myself'), role('Ask about a role'), followUp('Follow up'), advice('Ask for advice'), thanks('Say thank you');
  const MailGoal(this.label);
  final String label;
}

enum Tone {
  warm('Warm'), direct('Direct');
  const Tone(this.label);
  final String label;
}

/// Fills {first}, {company}, {title}, {me}, {field} and {role} in a template.
String fill(String s, {required Person person, required String company, required String me, required Goal goal, String? role}) => s
    .replaceAll('{first}', person.first)
    .replaceAll('{company}', company)
    .replaceAll('{title}', person.title)
    .replaceAll('{me}', me.isEmpty ? '[your name]' : me)
    .replaceAll('{field}', goal.dept.label.toLowerCase())
    .replaceAll('{role}', role ?? '${goal.dept.label.toLowerCase()} role');

/// Builds a draft from written sentences. There is no language model here:
/// the parts that only the sender knows stay in square brackets.
(String, String) draft({required MailGoal goal, required Tone tone, required bool short, String skills = ''}) {
  final warm = tone == Tone.warm;
  final can = skills.isEmpty ? '[your main skills]' : skills;
  final (subject, lines) = switch (goal) {
    MailGoal.intro => (
        warm ? 'Hello from someone who follows {company}' : '{field} at {company}',
        [
          warm ? 'I have been following the work at {company} and wanted to say hello.' : 'I am looking for my next {field} role and {company} is on my short list.',
          if (!short) 'I work mostly with $can. A recent example: [one result you are proud of].',
          warm ? 'Would you be open to a short chat in the coming days?' : 'Who is the right person to talk to about openings on your team?',
        ]
      ),
    MailGoal.role => (
        'About the {role}',
        [
          warm ? 'The {role} at {company} caught my eye, and I would love to know more about the team behind it.' : 'I am interested in the {role} at {company}.',
          if (!short) 'I bring $can. The closest thing I have done: [a matching project].',
          warm ? 'Could we find fifteen minutes to talk about what matters most in this role?' : 'Is the role still open, and what would you want to see from a strong candidate?',
        ]
      ),
    MailGoal.followUp => (
        'Following up',
        [
          warm ? 'I know weeks fill up fast, so I am bringing my last note back to the top.' : 'I am following up on my last email.',
          if (!short) 'Since then: [something new, such as a finished project].',
          warm ? 'If now is a bad time, tell me when to come back and I will.' : 'Is there a next step I can take on my side?',
        ]
      ),
    MailGoal.advice => (
        'One question about working at {company}',
        [
          warm ? 'Your path to {title} is close to the one I hope to take.' : 'I am weighing up a move into {field} at a company like {company}.',
          if (!short) 'Today I work with $can, and I am unsure about [your question].',
          'What would you focus on first if you were in my place?',
        ]
      ),
    MailGoal.thanks => (
        'Thank you',
        [
          warm ? 'Thank you for your time today. I enjoyed our conversation.' : 'Thank you for speaking with me today.',
          if (!short) 'What you said about [a detail from the talk] stayed with me.',
          warm ? 'I am looking forward to what comes next.' : 'Please tell me if you need anything else from me.',
        ]
      ),
  };
  final close = warm ? 'All the best,' : 'Regards,';
  final who = subject.startsWith('{field}') ? 'My next role in $subject' : subject;
  return (who, 'Hi {first},\n\n${lines.join('\n\n')}\n\n$close\n{me}');
}

/// Parts the sender still has to write.
List<String> gaps(String body) => [for (final m in RegExp(r'\[[^\]]+\]').allMatches(body)) m.group(0)!];
