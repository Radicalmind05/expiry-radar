/// name, emoji, fridge h, warm room h, cool room h, freezer h
const _raw = '''
Milk (opened),🥛,72,8,18,720
Milk (unopened),🥛,120,12,24,720
Curd / Yogurt,🥣,96,12,24,480
Paneer,🧀,72,6,12,720
Butter,🧈,720,48,168,2160
Eggs (raw),🥚,504,120,240,720
Boiled eggs,🥚,96,6,12,168
Raw chicken / meat,🍗,36,3,4,1440
Raw fish / seafood,🐟,24,2,3,1080
Cooked rice / leftovers,🍚,48,6,12,720
Bread / Buns,🍞,168,72,120,1440
Chapati / Tortillas,🫓,96,24,36,720
Spinach / Greens,🥬,72,12,24,720
Tomatoes,🍅,168,72,120,1440
Bananas,🍌,120,72,96,1440
Apples / Oranges,🍎,504,168,240,1440
Berries / Grapes,🍇,96,24,36,1440
Onions / Potatoes,🧅,336,336,504,720
Cut fruit / Salad,🥗,36,4,8,720
Biscuits / Chips (opened),🍪,240,72,120,720
Cucumber,🥒,120,48,72,720
Carrots,🥕,336,72,120,1440
Bell peppers,🫑,168,48,96,1440
Coriander / Herbs,🌿,96,12,24,720
Mushrooms,🍄,72,8,18,720
Ginger-garlic paste,🧄,336,12,24,1440
Tofu,⬜,72,4,8,720
Hummus,🥙,96,3,6,720
Fruit juice (opened),🧃,72,6,12,720
Sauce / Condiment (opened),🥫,720,72,168,1440
Cauliflower,🥦,120,48,72,1440
Cabbage,🥬,336,72,120,1440
Beans,🫛,120,36,60,1440
Brinjal,🍆,120,48,72,720
Okra,🌱,96,36,60,1440
Lemons,🍋,504,168,240,1440
Mangoes,🥭,120,72,120,1440
Papaya (cut),🍈,48,4,8,720
Coconut (grated),🥥,72,4,8,1440
Idli / Dosa batter,🥞,96,8,18,720
Sambar / Curry,🍲,72,6,12,720
Dal (cooked),🍛,48,6,12,720
Cream (opened),🥛,72,4,8,720
Cheese (slices),🧀,336,8,24,2160
Cake / Pastry,🍰,96,24,48,720
Sandwich,🥪,48,4,8,720
''';

class Food {
  final String name, emoji;
  final int fridge, warm, cool, freezer;
  const Food(this.name, this.emoji, this.fridge, this.warm, this.cool, this.freezer);
  int hours(String where) =>
      {'fridge': fridge, 'room_warm': warm, 'room_cool': cool, 'freezer': freezer}[where]!;
}

final List<Food> foods = _raw.trim().split('\n').map((l) {
  final p = l.split(',');
  return Food(p[0], p[1], int.parse(p[2]), int.parse(p[3]), int.parse(p[4]), int.parse(p[5]));
}).toList();
