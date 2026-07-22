class CategoryImages {
  CategoryImages._();

  static const _base = 'assets/images/categories';

  static const Map<String, String> _map = {
    'apparel':             '$_base/cat-apparel.jfif',
    'art supplies':        '$_base/cat-art-supplies.jfif',
    'beauty & health':     '$_base/cat-beauty-health.jfif',
    'beauty and health':   '$_base/cat-beauty-health.jfif',
    'beverages':           '$_base/cat-beverages.jfif',
    'books & media':       '$_base/cat-books-media.jfif',
    'books and media':     '$_base/cat-books-media.jfif',
    'business books':      '$_base/cat-business-books.jfif',
    'electronics':         '$_base/cat-electronics.jfif',
    'fiction':             '$_base/cat-fiction.jfif',
    'fitness equipment':   '$_base/cat-fitness-equipment.jfif',
    'food & beverages':    '$_base/cat-food-beverages.jfif',
    'food and beverages':  '$_base/cat-food-beverages.jfif',
    'furniture':           '$_base/cat-furniture.jfif',
    'garden tools':        '$_base/cat-garden-tools.jfif',
    'general':             '$_base/cat-general.jfif',
    'hair care':           '$_base/cat-hair-care.jfif',
    'home & garden':       '$_base/cat-home-garden.jfif',
    'home and garden':     '$_base/cat-home-garden.jfif',
    'kitchen appliances':  '$_base/cat-kitchen-appliances.jfif',
    'lighting':            '$_base/cat-lighting.jfif',
    'organic food':        '$_base/cat-organic-food.jfif',
    'outdoor gear':        '$_base/cat-outdoor-gear.jfif',
    'programming':         '$_base/cat-programming.jfif',
    'skincare':            '$_base/cat-skincare.jfif',
    'smartphones':         '$_base/cat-smartphones.webp',
    'snacks':              '$_base/cat-snacks.jfif',
    'sports & outdoors':   '$_base/cat-sports-outdoors.jfif',
    'sports and outdoors': '$_base/cat-sports-outdoors.jfif',
    'sports':              '$_base/cat-sports.jfif',
    'supplements':         '$_base/cat-supplements.jfif',
    't-shirt':             '$_base/cat-t-shirt.jfif',
    'team sports':         '$_base/cat-team-sports.jfif',
  };

  /// Kategori adından asset path döner. Bulunamazsa null.
  static String? forName(String? name) {
    if (name == null || name.isEmpty) return null;
    return _map[name.toLowerCase().trim()];
  }
}
