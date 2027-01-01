import '../models/book.dart';

/// Livres d'exemple, à importer une fois depuis l'espace bibliothécaire.
const List<Book> sampleBooks = [
  Book(
    title: 'Le Petit Prince',
    author: 'Antoine de Saint-Exupéry',
    category: 'Romans',
    isbn: '9782070612758',
    coverUrl:
        'https://covers.openlibrary.org/b/isbn/9782070612758-L.jpg?default=false',
    summary: 'Un aviateur perdu dans le désert rencontre un jeune prince venu '
        'd’une autre planète.',
    tags: ['conte', 'amitié'],
    totalCopies: 2,
  ),
  Book(
    title: 'Les Misérables',
    author: 'Victor Hugo',
    category: 'Classiques',
    isbn: '9782253096344',
    coverUrl:
        'https://covers.openlibrary.org/b/isbn/9782253096344-L.jpg?default=false',
    summary: 'Le parcours de Jean Valjean, ancien forçat, dans la France du '
        'XIXe siècle.',
    tags: ['société', 'histoire'],
  ),
  Book(
    title: 'L’Étranger',
    author: 'Albert Camus',
    category: 'Romans',
    isbn: '9782070360024',
    coverUrl:
        'https://covers.openlibrary.org/b/isbn/9782070360024-L.jpg?default=false',
    summary: 'Meursault raconte, avec détachement, les événements qui le '
        'mènent à son procès.',
    tags: ['philosophie'],
  ),
  Book(
    title: 'Harry Potter à l’école des sorciers',
    author: 'J. K. Rowling',
    category: 'Jeunesse',
    summary: 'Un orphelin découvre qu’il est sorcier et entre dans une école '
        'de magie.',
    tags: ['magie', 'aventure'],
    totalCopies: 3,
  ),
  Book(
    title: 'Une brève histoire du temps',
    author: 'Stephen Hawking',
    category: 'Science',
    summary: 'Une introduction aux grandes questions de la cosmologie, du Big '
        'Bang aux trous noirs.',
    tags: ['physique', 'univers'],
  ),
  Book(
    title: 'Le Comte de Monte-Cristo',
    author: 'Alexandre Dumas',
    category: 'Classiques',
    summary: 'Injustement emprisonné, Edmond Dantès prépare sa vengeance.',
    tags: ['aventure', 'vengeance'],
  ),
  Book(
    title: 'Les Fleurs du mal',
    author: 'Charles Baudelaire',
    category: 'Poésie',
    summary: 'Le grand recueil de Baudelaire, entre spleen et idéal.',
    tags: ['poésie'],
  ),
  Book(
    title: 'L’Alchimiste',
    author: 'Paulo Coelho',
    category: 'Romans',
    summary: 'Un jeune berger andalou part vers les pyramides à la recherche '
        'd’un trésor.',
    tags: ['voyage', 'conte'],
  ),
  Book(
    title: 'Sapiens',
    author: 'Yuval Noah Harari',
    category: 'Histoire',
    summary: 'Une histoire de l’humanité, de la préhistoire à nos jours.',
    tags: ['humanité'],
  ),
  Book(
    title: 'Vingt mille lieues sous les mers',
    author: 'Jules Verne',
    category: 'Jeunesse',
    summary: 'Le professeur Aronnax embarque malgré lui à bord du sous-marin '
        'du capitaine Nemo.',
    tags: ['mer', 'aventure'],
  ),
];
