/// Public-domain lines about reading. One is picked per calendar day, so every
/// student sees the same quote and it changes at midnight.
const dailyQuotes = [
  ('A room without books is like a body without a soul.', 'Cicero', 'attributed', '1st c. BC'),
  ('I declare after all there is no enjoyment like reading!', 'Jane Austen', 'Pride and Prejudice', '1813'),
  ('Reading maketh a full man; conference a ready man; and writing an exact man.', 'Francis Bacon', 'Essays', '1625'),
  ('La lecture de tous les bons livres est comme une conversation avec les plus honnêtes gens des siècles passés.',
      'René Descartes', 'Discours de la méthode', '1637'),
  ('Books are the quietest and most constant of friends.', 'Charles W. Eliot', 'The Happy Life', '1896'),
  ('Wherever you go, go with all your heart.', 'Confucius', 'attributed', '5th c. BC'),
  ('It is not that we have a short time to live, but that we waste a lot of it.', 'Seneca', 'On the Shortness of Life', '49 AD'),
  ('You have power over your mind, not outside events. Realize this, and you will find strength.', 'Marcus Aurelius',
      'Meditations', '2nd c.'),
  ('Il faut cultiver notre jardin.', 'Voltaire', 'Candide', '1759'),
  ('Lire, c’est boire et manger. L’esprit qui ne lit pas maigrit comme le corps qui ne mange pas.', 'Victor Hugo',
      'Carnets', '19th c.'),
  ('Chaque lecteur est, quand il lit, le propre lecteur de soi-même.', 'Marcel Proust', 'Le Temps retrouvé', '1927'),
  ('Many a man has dated a new era in his life from the reading of a book.', 'Henry David Thoreau', 'Walden', '1854'),
  ('There is no Frigate like a Book to take us Lands away.', 'Emily Dickinson', 'Poems', '19th c.'),
  ('Tell me and I forget. Teach me and I remember. Involve me and I learn.', 'Benjamin Franklin', 'attributed', '18th c.'),
  ('A journey of a thousand miles begins with a single step.', 'Lao Tzu', 'Tao Te Ching', '4th c. BC'),
  ('Reading is to the mind what exercise is to the body.', 'Richard Steele', 'The Tatler', '1710'),
  ('Some books are to be tasted, others to be swallowed, and some few to be chewed and digested.', 'Francis Bacon',
      'Of Studies', '1625'),
  ('Que sais-je ?', 'Michel de Montaigne', 'Essais', '1580'),
  ('Le cœur a ses raisons que la raison ne connaît point.', 'Blaise Pascal', 'Pensées', '1670'),
  ('أعز مكان في الدنى سرج سابح، وخير جليس في الزمان كتاب', 'Al-Mutanabbi', 'Diwan', '10th c.'),
  ('The man who does not read has no advantage over the man who cannot read.', 'Mark Twain', 'attributed', '19th c.'),
  ('To read without reflecting is like eating without digesting.', 'Edmund Burke', 'attributed', '18th c.'),
  ('Books are the treasured wealth of the world and the fit inheritance of generations and nations.',
      'Henry David Thoreau', 'Walden', '1854'),
  ('It was the best of times, it was the worst of times.', 'Charles Dickens', 'A Tale of Two Cities', '1859'),
  ('Be yourself; everyone else is already taken.', 'Oscar Wilde', 'attributed', '19th c.'),
  ('Knowing yourself is the beginning of all wisdom.', 'Aristotle', 'attributed', '4th c. BC'),
  ('The unexamined life is not worth living.', 'Socrates', 'Plato, Apology', '399 BC'),
  ('Do not go where the path may lead, go instead where there is no path and leave a trail.', 'Ralph Waldo Emerson',
      'attributed', '19th c.'),
  ('Learning never exhausts the mind.', 'Leonardo da Vinci', 'Notebooks', '16th c.'),
  ('The roots of education are bitter, but the fruit is sweet.', 'Aristotle', 'attributed', '4th c. BC'),
  ('Beware of the man of one book.', 'Thomas Aquinas', 'attributed', '13th c.'),
  ('Une lecture amusante est aussi utile à la santé que l’exercice du corps.', 'Emmanuel Kant', 'attributed', '18th c.'),
  ('Read, in the name of your Lord who created.', 'The Qur’an', 'Surah Al-‘Alaq 96:1', '7th c.'),
  ('L’homme est un roseau, le plus faible de la nature ; mais c’est un roseau pensant.', 'Blaise Pascal', 'Pensées',
      '1670'),
];

/// The quote for a local calendar date (yyyy-mm-dd). Deterministic: the same
/// day always gives the same quote, and consecutive days never repeat.
(String, String, String, String) quoteForDate(DateTime day) {
  final days = DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  return dailyQuotes[days % dailyQuotes.length];
}
