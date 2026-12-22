/// Demo students and the books already on campus. They are
/// written to Firestore once, by the first account created (see
/// `AppState._ensureSeeded`). Demo students have no login: when someone asks
/// for one of their books, the request is accepted at once.
///
/// Only *other* students are seeded: a brand-new account starts with an empty
/// shelf, no quotes, no requests and no loans.
const seedStudents = [
  ('mehdi', 'Mehdi Trabelsi', 'Final year', 'Engineering', '98 112 340'),
  ('salma', 'Salma Ben Youssef', '2nd year', 'Engineering', '22 431 908'),
  ('ines', 'Ines Gharbi', '3rd year', 'Engineering', '55 210 774'),
  ('aziz', 'Aziz Mansouri', '1st year', 'Engineering', '29 880 163'),
  ('yasmine', 'Yasmine Khelifi', '3rd year', 'Telecom', '50 317 422'),
  ('rania', 'Rania Bouzid', '2nd year', 'Data science', '24 096 551'),
  ('omar', 'Omar Kefi', 'Final year', 'Telecom', '23 655 790'),
  ('ahmed', 'Ahmed Ben Ali', '1st year', 'Engineering', '97 540 218'),
];

// (id, title, author, owner, category, condition, pages, spine, description)
const seedBooks = [
  ('vertueux', 'Les vertueux', 'Yasmina Khadra', 'mehdi', 'Novels', 'Good', 528, 0xFFC6AE90,
      'Algeria, 1914. Yacine Chéraga is sent to fight in France in place of another man, and spends a lifetime trying to come home.'),
  ('digital', 'Digital Minimalism', 'Cal Newport', 'mehdi', 'Self-help', 'Good', 304, 0xFFD4E6F0,
      'Penguin paperback. Choosing a focused life in a noisy world, with a 30-day method to win your attention back.'),
  ('5am', 'The 5 AM Club', 'Robin Sharma', 'salma', 'Self-help', 'Like new', 336, 0xFFE5822F,
      'A fable about a billionaire mentor and two strangers who learn to own their mornings. Highlighted lightly in pencil.'),
  ('cheese', 'Who Moved My Cheese?', 'Spencer Johnson', 'ines', 'Self-help', 'Good', 96, 0xFFF0EDE6,
      'A short parable about change: two mice, two little people and a maze. Reads in one evening.'),
  ('worry', 'Stop Worrying and Start Living', 'Dale Carnegie', 'aziz', 'Self-help', 'Worn', 352, 0xFFD93A2C,
      'Arabic edition (دع القلق وابدأ الحياة). Practical techniques for breaking the worry habit. Cover slightly creased.'),
  ('etranger', 'L’Étranger', 'Albert Camus', 'aziz', 'Novels', 'Worn', 184, 0xFFEDE6CF,
      'Folio edition. Meursault, the sun, and a trial in Algiers.'),
  ('sapiens', 'Sapiens', 'Yuval Noah Harari', 'salma', 'History', 'Good', 512, 0xFFE9DFCB,
      'A brief history of humankind, from foragers to algorithms.'),
  ('thinking', 'Thinking, Fast and Slow', 'Daniel Kahneman', 'ines', 'Psychology', 'Like new', 512, 0xFFF1EEE4,
      'Two systems that drive the way we think. Course reading for HCI.'),
  ('atomic', 'Atomic Habits', 'James Clear', 'omar', 'Self-help', 'Like new', 320, 0xFFEFE7D6,
      'Tiny changes, remarkable results. An easy and proven way to build good habits and break bad ones.'),
  ('attention', 'Votre attention est votre superpouvoir', 'Fabien Olicard', 'rania', 'Self-help', 'Good', 240, 0xFF1C4C55,
      'Exercises to train focus, from the mentalist Fabien Olicard.'),
  ('dormir', 'Bien dormir, c’est possible', 'Fabien Olicard', 'ahmed', 'Health', 'Good', 208, 0xFF1B2B4E,
      'Understand your nights and fix your sleep, one habit at a time.'),
  ('republique', 'La République', 'Platon', 'yasmine', 'Philosophy', 'Good', 512, 0xFFF4F1EA,
      'Folio essais edition. Justice, the ideal city and the allegory of the cave.'),
  ('lovelanguages', 'The Five Love Languages', 'Gary Chapman', 'rania', 'Relationships', 'Like new', 208, 0xFFF7F3EE,
      'Why people give and receive care differently, and how to speak each other\'s language.'),
  ('apology', 'The Five Languages of Apology', 'Gary Chapman & Jennifer Thomas', 'rania', 'Relationships', 'Good', 256,
      0xFFF3EFE8, 'Hardcover. What makes an apology land, with a short self-test at the end.'),
  ('artofwar', 'The Art of War', 'Sun Tzu', 'omar', 'Philosophy', 'Good', 384, 0xFFD3123F,
      'Ralph D. Sawyer translation with a long historical introduction.'),
  ('marsvenus', 'Men Are from Mars, Women Are from Venus', 'John Gray', 'ines', 'Relationships', 'Worn', 304, 0xFFF5F5F7,
      'The classic on communication in couples. Spine is a little cracked.'),
  ('clearthinking', 'Clear Thinking', 'Shane Parrish', 'mehdi', 'Self-help', 'Like new', 288, 0xFFF7F7F5,
      'Penguin paperback. Spotting the moments where good decisions are actually made.'),
  ('harrypotter', 'Harry Potter and the Deathly Hallows', 'J.K. Rowling', 'yasmine', 'Novels', 'Good', 608, 0xFFE59A3B,
      'The final book of the series. English edition, hardcover.'),
  ('profsheureux', 'Imaginons des profs heureux !', 'Jomaa Souissi', 'aziz', 'Academic', 'Good', 160, 0xFFF2C63A,
      'Nirvana editions. A Tunisian teacher\'s essay on well-being at school.'),
  ('pistachio', 'نظرية الفستق', 'فهد عامر الأحمدي', 'ahmed', 'Arabic literature', 'Good', 240, 0xFFF1F3EE,
      'The Pistachio Theory. Short essays that change how you look at everyday things.'),
  ('finish', 'Finish', 'Jon Acuff', 'salma', 'Self-help', 'Like new', 208, 0xFF9FD3EF,
      'Give yourself the gift of done: why we quit on day two, and how not to.'),
  ('feelgood', 'Feel Good Productivity', 'Ali Abdaal', 'mehdi', 'Self-help', 'Like new', 288, 0xFFF3C94E,
      'Doing more of what matters by making the work feel good first.'),
  ('voleuse', 'La voleuse de livres', 'Markus Zusak', 'ines', 'Novels', 'Good', 640, 0xFF1C1C1C,
      'PKJ pocket edition. Germany, 1939, told by Death, about a girl who steals books.'),
  ('dopamine', 'Dopamine Nation', 'Anna Lembke', 'rania', 'Psychology', 'Good', 304, 0xFFF8F6F2,
      'Finding balance in the age of indulgence, from a Stanford addiction psychiatrist.'),
  ('nestressez', 'Ne stressez plus au travail !', 'Michel Cymes', 'omar', 'Health', 'Good', 224, 0xFFF4F4F4,
      'Pocket edition. Routines from experts to stay healthy and calm at work.'),
  ('riennest', 'Rien n’est impossible', 'Michel Cymes', 'yasmine', 'Biography', 'Like new', 256, 0xFFF4F4F4,
      'Le Livre de Poche. The doctor\'s own story, from Paris suburbs to television.'),
  ('naval', 'The Almanack of Naval Ravikant', 'Eric Jorgenson', 'aziz', 'Self-help', 'Like new', 244, 0xFFFFFFFF,
      'A guide to wealth and happiness, collected from Naval\'s talks and posts.'),
  ('zikola', 'أرض زيكولا', 'عمرو عبد الحميد', 'ahmed', 'Arabic literature', 'Like new', 256, 0xFF8A4B12,
      'The Land of Zikola. Khaled wakes up in a land where people pay with units of their own intelligence.'),
  ('chickensoup', 'Chicken Soup for the Teenage Soul', 'Jack Canfield, Mark Victor Hansen & Kimberly Kirberger', 'ines',
      'Self-help', 'Good', 368, 0xFFF4F1EC, '101 short true stories about friendship, family, love and learning.'),
];

// Books currently out between seeded students: (book, borrower, days ago, length in days).
const seedLoans = [
  ('marsvenus', 'omar', 9, 21),
  ('harrypotter', 'rania', 4, 14),
  ('attention', 'mehdi', 12, 21),
];
