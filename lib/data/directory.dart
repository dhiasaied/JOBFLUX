import '../domain/models.dart';

/// The sample directory. Every company, person and job here is invented.
/// Addresses use the reserved `.example` domain and phone numbers come from
/// the range Ofcom keeps for drama, so none of them can reach a real person.
///
/// A real data source replaces this class: see "Configuration" in the README.
class Directory {
  Directory._(this.companies, this.people, this.jobs);
  final List<Company> companies;
  final List<Person> people;
  final List<Job> jobs;

  static final sample = _build();

  static Directory _build() {
    final companies = [
      for (final r in _companies)
        Company(id: r.$1, name: r.$2, industry: r.$3, city: r.$4, size: r.$5, founded: r.$6, growth: r.$7, about: r.$8,
            stack: r.$9.split(', '), signals: r.$10),
    ];
    final people = <Person>[];
    for (final (i, r) in _people.indexed) {
      final p = r.split('|');
      final mail = p[1].toLowerCase().replaceAll('é', 'e').replaceAll('ø', 'o').replaceAll('ü', 'u').replaceAll('ã', 'a').replaceAll("'", '');
      people.add(Person(
        id: 'p$i', companyId: p[0], name: p[1], title: p[2], dept: Dept.values.byName(p[3]), rank: Rank.values.byName(p[4]), city: p[5],
        email: '${mail.replaceAll(' ', '.')}@${p[0]}.example', phone: '+44 7700 900${(i * 17 % 1000).toString().padLeft(3, '0')}',
      ));
    }
    final jobs = <Job>[];
    for (final (i, r) in _jobs.indexed) {
      final p = r.split('|');
      jobs.add(Job(
        id: 'j$i', companyId: p[0], title: p[1], dept: Dept.values.byName(p[2]), level: JobLevel.values.byName(p[3]),
        mode: WorkMode.values.byName(p[4]), city: p[5], min: int.parse(p[6]), max: int.parse(p[7]), skills: p[8].split(', '),
        age: int.parse(p[9]), contactId: people.firstWhere((x) => x.name == p[10]).id, about: p[11],
      ));
    }
    return Directory._(companies, people, jobs);
  }

  List<String> get cities => ({for (final c in companies) c.city, for (final j in jobs) j.city}.toList()..sort());
  List<String> get industries => ({for (final c in companies) c.industry}.toList()..sort());
  List<String> get skills => ({for (final j in jobs) ...j.skills}.toList()..sort());
}

const _companies = [
  ('northpier', 'Northpier Health', 'Healthcare', 'London', 420, 2014, 18, 'Scheduling and records software for community clinics.',
      'Flutter, Kotlin, PostgreSQL, AWS', ['Opened a second product team this quarter', 'Three design roles posted in one month']),
  ('tidelock', 'Tidelock', 'Security', 'Berlin', 160, 2018, 31, 'Access control for companies that share buildings.',
      'Go, React, Kubernetes, Terraform', ['Headcount up by a third in a year', 'New office in Lisbon']),
  ('cobblepay', 'Cobble Pay', 'Finance', 'Paris', 780, 2012, 9, 'Card terminals and payouts for market traders.',
      'Java, Flutter, Kafka, PostgreSQL', ['Rebuilding its merchant app', 'Hiring across mobile and data']),
  ('fernway', 'Fernway Energy', 'Energy', 'Amsterdam', 1350, 2006, 6, 'Heat networks for housing associations.',
      'Python, Azure, React, Spark', ['Won a city contract in Utrecht', 'Building an in-house data team']),
  ('larkfield', 'Larkfield Robotics', 'Robotics', 'Berlin', 95, 2019, 27, 'Pruning robots for orchards and vineyards.',
      'C++, Rust, Python, ROS', ['First machines shipped to growers', 'Looking for its first product designer']),
  ('oatlight', 'Oatlight Studio', 'Design', 'Lisbon', 38, 2017, 12, 'Brand and product design for public services.',
      'Figma, Framer, React', ['Took on two public transport clients']),
  ('marrow', 'Marrow Maps', 'Travel', 'Barcelona', 210, 2015, 15, 'Offline walking maps, drawn by local guides.',
      'Flutter, Rust, PostgreSQL, Mapbox', ['Map editor moving to the web', 'Mobile team doubled in size']),
  ('quillbank', 'Quillbank', 'Finance', 'Dublin', 2400, 1998, -3, 'Business accounts for small firms.',
      'Java, Angular, Oracle, Azure', ['Moving old systems to the cloud']),
  ('halden', 'Halden Learning', 'Education', 'Tunis', 130, 2016, 24, 'Practice lessons for vocational schools.',
      'Symfony, React, MySQL, Docker', ['Launching in three new countries', 'Full-stack team growing']),
  ('kestrel', 'Kestrel Freight', 'Logistics', 'Rotterdam', 3100, 1991, 2, 'Rail and road freight with one booking desk.',
      'Java, React, Kafka, AWS', ['New control tower project in Rotterdam']),
  ('sorrel', 'Sorrel Games', 'Games', 'Paris', 74, 2020, 35, 'Slow puzzle games for phones.',
      'Flutter, Unity, C#, Firebase', ['Second game in testing', 'Hiring its first marketer']),
  ('brindle', 'Brindle Foods', 'Retail', 'London', 960, 2009, 4, 'Weekly boxes from farms within fifty miles.',
      'Python, React, Snowflake, GCP', ['New chief product officer since spring']),
];

const _people = [
  'northpier|Amara Osei|Head of Talent|talent|director|London', 'northpier|Tom Whitlock|Mobile Engineering Manager|engineering|manager|London',
  'northpier|Priya Raman|Design Director|design|director|London', 'northpier|Ellen Marsh|Technical Recruiter|talent|member|London',
  'tidelock|Jonas Weidner|VP Engineering|engineering|vp|Berlin', 'tidelock|Lea Brandt|Talent Partner|talent|member|Berlin',
  'tidelock|Mateus Rocha|Platform Lead|engineering|lead|Lisbon', 'tidelock|Hanne Vogel|Product Manager|product|manager|Berlin',
  'cobblepay|Camille Renaud|Head of People|talent|director|Paris', 'cobblepay|Yanis Belkacem|Mobile Lead|engineering|lead|Paris',
  'cobblepay|Ines Carpentier|Data Director|data|director|Paris', 'cobblepay|Hugo Lemaire|Recruiter|talent|member|Paris',
  'fernway|Sanne de Wit|Recruitment Manager|talent|manager|Amsterdam', 'fernway|Ruben Bakker|Head of Data|data|director|Amsterdam',
  'fernway|Noor Haddad|Frontend Lead|engineering|lead|Amsterdam', 'larkfield|Felix Arndt|Co-founder and CTO|engineering|chief|Berlin',
  'larkfield|Mina Kaya|Operations and Hiring|talent|manager|Berlin', 'larkfield|Oskar Lindt|Robotics Lead|engineering|lead|Berlin',
  'oatlight|Beatriz Moura|Design Partner|design|chief|Lisbon', 'oatlight|Rui Tavares|Studio Manager|talent|manager|Lisbon',
  'marrow|Laia Ferrer|Engineering Manager|engineering|manager|Barcelona', 'marrow|Pau Soler|Talent Lead|talent|lead|Barcelona',
  'marrow|Greta Nilsen|Product Design Lead|design|lead|Barcelona', 'quillbank|Aoife Brennan|Senior Recruiter|talent|member|Dublin',
  'quillbank|Declan Hughes|Director of Engineering|engineering|director|Dublin', 'quillbank|Niamh Doyle|Marketing Director|marketing|director|Dublin',
  'halden|Salma Trabelsi|HR Manager|talent|manager|Tunis', 'halden|Karim Jaziri|CTO|engineering|chief|Tunis',
  'halden|Meriem Ayari|Full-stack Lead|engineering|lead|Tunis', 'halden|Nour Gharbi|Product Lead|product|lead|Tunis',
  'kestrel|Willem Kuiper|Head of Digital|product|director|Rotterdam', 'kestrel|Fleur Janssen|Talent Partner|talent|member|Rotterdam',
  'kestrel|Bram Visser|Backend Manager|engineering|manager|Rotterdam', 'sorrel|Chloe Marchand|Studio Director|product|chief|Paris',
  'sorrel|Theo Blanc|Game Tech Lead|engineering|lead|Paris', 'sorrel|Lina Farouk|People and Culture|talent|manager|Paris',
  'brindle|Grace Adeyemi|Chief Product Officer|product|chief|London', 'brindle|Owen Pritchard|Data Lead|data|lead|London',
  'brindle|Kate Sheldon|Talent Manager|talent|manager|London', 'brindle|Dev Malhotra|Web Engineering Manager|engineering|manager|London',
];

const _jobs = [
  'northpier|Flutter Engineer|engineering|mid|hybrid|London|58|72|Flutter, Dart, REST APIs, Testing|2|Tom Whitlock|Own the clinic app nurses open first thing each morning. You will ship every two weeks with two other mobile engineers.',
  'northpier|Senior Product Designer|design|senior|hybrid|London|64|80|Figma, Research, Design systems|5|Priya Raman|Lead design for appointments, from clinic visits to finished screens.',
  'northpier|UX Researcher|design|mid|remote|London|48|60|Research, Interviews, Accessibility|11|Priya Raman|Plan and run studies with clinic staff and patients.',
  'tidelock|Backend Engineer|engineering|mid|hybrid|Berlin|62|78|Go, Kubernetes, PostgreSQL|3|Jonas Weidner|Build the service that decides, in milliseconds, whether a door opens.',
  'tidelock|Frontend Engineer|engineering|mid|remote|Lisbon|50|64|React, TypeScript, Accessibility|6|Mateus Rocha|Take over the console that building managers use all day.',
  'tidelock|Technical Product Manager|product|senior|hybrid|Berlin|70|88|Discovery, APIs, Roadmaps|14|Hanne Vogel|Shape the developer side of the product with partners.',
  'cobblepay|Senior Flutter Developer|engineering|senior|hybrid|Paris|65|82|Flutter, Dart, Kotlin, CI/CD|1|Yanis Belkacem|Rebuild the merchant app that thousands of stalls use on market day.',
  'cobblepay|Data Analyst|data|mid|office|Paris|46|56|SQL, Python, Dashboards|8|Ines Carpentier|Turn payout data into weekly answers for the operations team.',
  'cobblepay|Mobile QA Engineer|engineering|junior|hybrid|Paris|38|46|Testing, Flutter, Automation|9|Yanis Belkacem|Set up device testing for the new merchant app.',
  'fernway|Data Engineer|data|senior|hybrid|Amsterdam|68|85|Python, Spark, Azure|4|Ruben Bakker|Bring heat meter readings from 40 districts into one place.',
  'fernway|React Developer|engineering|mid|hybrid|Amsterdam|55|68|React, TypeScript, Charts|7|Noor Haddad|Build the tenant portal, with charts people can read at a glance.',
  'larkfield|Embedded Software Engineer|engineering|senior|office|Berlin|66|84|C++, Rust, ROS|12|Oskar Lindt|Write the code that keeps a robot arm steady on a slope.',
  'larkfield|Founding Product Designer|design|lead|hybrid|Berlin|62|76|Figma, Prototyping, Hardware|2|Mina Kaya|First designer on the team: grower app, machine screen and everything between.',
  'oatlight|UI Designer|design|mid|hybrid|Lisbon|36|46|Figma, Motion, Design systems|10|Beatriz Moura|Design ticket machines and timetables people understand without help.',
  'oatlight|Creative Developer|engineering|mid|remote|Lisbon|40|52|React, Three.js, Motion|3|Rui Tavares|Bring the studio’s prototypes to life on the web.',
  'marrow|Mobile Engineer|engineering|mid|remote|Barcelona|48|62|Flutter, Dart, Maps, Offline storage|1|Laia Ferrer|Make maps that still work at the bottom of a gorge.',
  'marrow|Senior Rust Engineer|engineering|senior|remote|Barcelona|64|80|Rust, Maps, Performance|13|Laia Ferrer|Speed up the engine that draws every contour line.',
  'marrow|Product Designer|design|mid|hybrid|Barcelona|44|56|Figma, Maps, Research|6|Greta Nilsen|Design the editor local guides use to draw their routes.',
  'quillbank|Java Developer|engineering|mid|hybrid|Dublin|58|70|Java, Spring, Oracle|15|Declan Hughes|Help move the accounts platform to the cloud, one service at a time.',
  'quillbank|Marketing Manager|marketing|senior|office|Dublin|56|68|Campaigns, Writing, Analytics|9|Niamh Doyle|Run the launch of business accounts for sole traders.',
  'halden|Full-stack Developer|engineering|mid|hybrid|Tunis|24|34|Symfony, React, MySQL, Docker|2|Meriem Ayari|Build lessons that run well on school computers and slow connections.',
  'halden|Product Designer|design|junior|hybrid|Tunis|18|26|Figma, Research, Writing|5|Nour Gharbi|Design exercises with teachers in the room.',
  'halden|Senior Full-stack Engineer|engineering|senior|remote|Tunis|34|48|Symfony, React, Docker, REST APIs|7|Karim Jaziri|Lead the move to a shared platform for three new countries.',
  'kestrel|Backend Developer|engineering|mid|office|Rotterdam|56|68|Java, Kafka, AWS|4|Bram Visser|Keep 900 daily bookings flowing between rail and road.',
  'kestrel|Digital Product Owner|product|mid|hybrid|Rotterdam|60|74|Discovery, Roadmaps, Logistics|10|Willem Kuiper|Own the booking desk used by planners in six ports.',
  'sorrel|Flutter Game Developer|engineering|mid|remote|Paris|46|60|Flutter, Dart, Animation, Firebase|3|Theo Blanc|Build puzzles in Flutter, with animation that never hurries the player.',
  'sorrel|Growth Marketer|marketing|mid|remote|Paris|42|54|Campaigns, Analytics, Writing|8|Lina Farouk|First marketing hire: stores, press and players.',
  'brindle|Analytics Engineer|data|mid|remote|London|58|72|SQL, Python, Snowflake|5|Owen Pritchard|Model orders, farms and routes so every team trusts the numbers.',
  'brindle|Senior Web Engineer|engineering|senior|hybrid|London|72|90|React, TypeScript, Testing|6|Dev Malhotra|Lead the rebuild of the box builder, the page every customer meets.',
  'brindle|Product Manager|product|mid|hybrid|London|60|75|Discovery, Analytics, Roadmaps|1|Grace Adeyemi|Own the weekly box, from what is ripe to what arrives.',
];
