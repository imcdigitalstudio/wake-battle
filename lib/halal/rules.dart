/// The ingredient knowledge LabelLight checks a label against.
///
/// Each rule has the words that find it on a label (lower case), what it
/// means for a halal diet and a vegetarian or vegan diet, and a short,
/// plain reason. Scholars differ on some items, so those are "doubtful",
/// never "halal" or "not halal".
library;

enum Halal { ok, doubtful, haram }

enum Veg { vegan, vegetarian, notVegetarian, unsure }

class Rule {
  const Rule({
    required this.id,
    required this.name,
    required this.words,
    this.halal = Halal.ok,
    this.veg = Veg.vegan,
    required this.why,
    this.codes = const [],
  });

  final String id;

  /// Name shown to the user.
  final String name;

  /// Phrases that find this ingredient (lower case, whole words).
  final List<String> words;

  /// E numbers, like 441 (also found as "E441", "E 441", "INS 441").
  final List<String> codes;
  final Halal halal;
  final Veg veg;
  final String why;
}

/// Phrases that make a later rule not apply, checked first and then hidden
/// from the other rules. "Fish gelatin" must not count as "gelatin".
const List<Rule> safeRules = [
  Rule(id: 'fish_gelatin', name: 'Fish gelatin', words: ['fish gelatin', 'fish gelatine', 'gelatin (fish)', 'gelatine (fish)'], veg: Veg.notVegetarian, why: 'Gelatin made from fish. Halal.'),
  Rule(id: 'halal_gelatin', name: 'Halal gelatin', words: ['halal gelatin', 'halal gelatine', 'halal beef gelatin', 'halal bovine gelatin', 'gelatin (halal)', 'gelatine (halal)'], veg: Veg.notVegetarian, why: 'The maker says this gelatin is halal.'),
  Rule(id: 'halal_meat', name: 'Halal meat', words: ['halal beef', 'halal chicken', 'halal lamb', 'halal meat', 'halal turkey', 'halal goat', 'zabiha beef', 'zabiha chicken', 'zabiha meat', 'zabihah beef', 'zabihah chicken'], veg: Veg.notVegetarian, why: 'The maker says this meat is halal.'),
  Rule(id: 'plant_gelatin', name: 'Plant gelling agent', words: ['vegetable gelatin', 'vegan gelatin', 'plant-based gelatin', 'plant based gelatin'], why: 'Made from plants, not animals.'),
  Rule(id: 'wine_vinegar', name: 'Wine vinegar', words: ['red wine vinegar', 'white wine vinegar', 'wine vinegar', 'sherry vinegar', 'malt vinegar', 'balsamic vinegar'], why: 'Vinegar is not alcohol any more. Most scholars say it is halal.'),
  Rule(id: 'sugar_alcohol', name: 'Sugar alcohol', words: ['sugar alcohols', 'sugar alcohol', 'alcohol-free', 'alcohol free', 'non-alcoholic', 'non alcoholic', 'no alcohol', 'cetyl alcohol', 'stearyl alcohol', 'cetearyl alcohol'], why: 'Not drinking alcohol. These are sweeteners or waxes.'),
  Rule(id: 'plant_rennet', name: 'Plant or microbial rennet', words: ['microbial rennet', 'vegetable rennet', 'vegetarian rennet', 'non-animal rennet', 'non animal rennet', 'microbial enzymes', 'microbial enzyme', 'vegetable enzymes'], veg: Veg.vegetarian, why: 'Made without animals. Halal.'),
  Rule(id: 'plant_glycerin', name: 'Plant glycerin', words: ['vegetable glycerin', 'vegetable glycerine', 'vegetable glycerol', 'plant glycerin', 'glycerin (vegetable)', 'glycerine (vegetable)'], why: 'Made from plant oil. Halal.'),
  Rule(id: 'plant_mono', name: 'Plant mono- and diglycerides', words: ['vegetable mono and diglycerides', 'vegetable mono- and diglycerides', 'mono and diglycerides (vegetable)', 'mono- and diglycerides (vegetable)', 'mono and diglycerides of vegetable fatty acids', 'mono- and diglycerides of vegetable fatty acids', 'mono and diglycerides of fatty acids (vegetable)'], why: 'Made from plant fat. Halal.'),
  Rule(id: 'plant_stearate', name: 'Plant stearate', words: ['vegetable magnesium stearate', 'vegetable stearic acid', 'vegetable stearate'], why: 'Made from plant fat. Halal.'),
  Rule(id: 'cocoa_butter', name: 'Cocoa butter', words: ['cocoa butter', 'cacao butter', 'shea butter', 'peanut butter', 'almond butter', 'nut butter', 'butternut'], why: 'A plant fat, not dairy butter.'),
  Rule(id: 'coconut_milk', name: 'Plant milk', words: ['coconut milk', 'coconut cream', 'almond milk', 'oat milk', 'soy milk', 'soya milk', 'rice milk', 'cashew milk'], why: 'Made from plants, not dairy.'),
  Rule(id: 'not_dairy', name: 'Dairy-free item', words: ['cream of tartar', 'vegan cheese', 'dairy-free cheese', 'dairy free cheese', 'vegan butter', 'plant butter', 'dairy-free', 'dairy free', 'non-dairy', 'non dairy', 'milk thistle'], why: 'Not dairy.'),
  Rule(id: 'egg_free', name: 'Egg-free', words: ['egg-free', 'egg free', 'eggplant'], why: 'No egg.'),
  Rule(id: 'meat_free', name: 'Meat-free', words: ['meat-free', 'meat free', 'meatless', 'plant-based meat', 'plant based meat', 'imitation chicken flavor', 'artificial chicken flavor', 'vegan chicken', 'vegetarian chicken'], why: 'Has no meat.'),
];

const List<Rule> rules = [
  // ---- Not halal (clear) ----
  Rule(id: 'pork', name: 'Pork', words: ['pork', 'pig', 'pigs', 'swine', 'porcine', 'ham', 'bacon', 'lard', 'pancetta', 'prosciutto', 'pork fat', 'pork rind', 'pork rinds', 'chicharron'], halal: Halal.haram, veg: Veg.notVegetarian, why: 'Pork and anything from pigs is not halal.'),
  Rule(id: 'pork_gelatin', name: 'Pork gelatin', words: ['pork gelatin', 'pork gelatine', 'porcine gelatin', 'porcine gelatine', 'gelatin (pork)', 'gelatine (pork)'], halal: Halal.haram, veg: Veg.notVegetarian, why: 'Gelatin made from pigs is not halal.'),
  Rule(id: 'wine', name: 'Wine or liquor', words: ['wine', 'red wine', 'white wine', 'cooking wine', 'beer', 'rum', 'brandy', 'whiskey', 'whisky', 'vodka', 'gin', 'liqueur', 'liquor', 'bourbon', 'sherry', 'cognac', 'sake', 'mirin', 'tequila', 'champagne', 'port wine', 'marsala', 'kirsch', 'amaretto', 'lager', 'stout'], halal: Halal.haram, why: 'Wine, beer and liquor are not halal, even in food.'),
  Rule(id: 'blood', name: 'Blood', words: ['blood', 'blood plasma', 'blood sausage', 'black pudding'], halal: Halal.haram, veg: Veg.notVegetarian, why: 'Blood is not halal.'),

  // ---- Doubtful (depends on the source, or scholars differ) ----
  Rule(id: 'alcohol', name: 'Alcohol', words: ['alcohol', 'ethanol', 'ethyl alcohol', 'grain alcohol'], halal: Halal.doubtful, why: 'Has alcohol. Many scholars say avoid it, some allow tiny amounts used to carry flavor.'),
  Rule(id: 'vanilla_extract', name: 'Vanilla extract', words: ['vanilla extract', 'pure vanilla extract', 'natural vanilla extract'], halal: Halal.doubtful, why: 'Usually made with alcohol. Scholars differ on the small amount left.'),
  Rule(id: 'gelatin', name: 'Gelatin', words: ['gelatin', 'gelatine', 'hydrolyzed gelatin', 'gelatin hydrolysate'], codes: ['441'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'Often made from pork or from beef that was not slaughtered the halal way. OK only if it is fish or halal-certified.'),
  Rule(id: 'beef_gelatin', name: 'Beef gelatin', words: ['beef gelatin', 'beef gelatine', 'bovine gelatin', 'bovine gelatine', 'gelatin (beef)', 'gelatine (beef)', 'gelatin (bovine)'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'From cows. Halal only if the cows were slaughtered the halal way.'),
  Rule(id: 'collagen', name: 'Collagen', words: ['collagen', 'collagen peptides', 'collagen casing'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'Comes from animal skin or bones. Often pork or non-halal beef unless it says fish or halal.'),
  Rule(id: 'meat', name: 'Meat', words: ['beef', 'chicken', 'turkey', 'lamb', 'mutton', 'veal', 'goat', 'duck', 'meat', 'beef fat', 'chicken fat', 'tallow', 'beef tallow', 'suet', 'beef broth', 'chicken broth', 'beef stock', 'chicken stock', 'bone broth', 'meat extract', 'beef extract', 'chicken powder', 'chicken meal', 'mechanically separated chicken'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'Meat is halal only if the animal was slaughtered the halal way. Look for a halal mark.'),
  Rule(id: 'sausage', name: 'Pepperoni or salami', words: ['pepperoni', 'salami', 'chorizo', 'hot dog', 'frankfurter', 'bologna', 'kielbasa'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'Often made with pork. Halal only with a halal mark.'),
  Rule(id: 'animal_fat', name: 'Animal fat', words: ['animal fat', 'animal fats', 'animal shortening', 'animal oil'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'The animal is not named. It could be pork.'),
  Rule(id: 'carmine', name: 'Carmine (E120)', words: ['carmine', 'cochineal', 'carminic acid', 'cochineal extract', 'natural red 4', 'crimson lake'], codes: ['120'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'A red color made from crushed insects. Scholars differ on it.'),
  Rule(id: 'shellac', name: 'Shellac (E904)', words: ['shellac', 'confectioner\'s glaze', 'confectioners glaze', 'confectioners\' glaze', 'resinous glaze', 'lac resin'], codes: ['904'], halal: Halal.doubtful, veg: Veg.vegetarian, why: 'A shiny coating from insects. Most scholars allow it, some do not.'),
  Rule(id: 'mono', name: 'Mono- and diglycerides (E471)', words: ['mono and diglycerides', 'mono- and diglycerides', 'mono & diglycerides', 'monoglycerides', 'diglycerides', 'mono-glycerides', 'monoglyceride', 'mono and diglycerides of fatty acids', 'mono- and diglycerides of fatty acids'], codes: ['471', '472', '472a', '472b', '472c', '472d', '472e', '472f'], halal: Halal.doubtful, veg: Veg.unsure, why: 'Can be made from plant oil or from animal fat, sometimes pork. The label rarely says which.'),
  Rule(id: 'glycerin', name: 'Glycerin (E422)', words: ['glycerin', 'glycerine', 'glycerol'], codes: ['422'], halal: Halal.doubtful, veg: Veg.unsure, why: 'Can come from plant oil or animal fat.'),
  Rule(id: 'stearate', name: 'Stearate (E470, E570)', words: ['magnesium stearate', 'calcium stearate', 'stearic acid', 'sodium stearoyl lactylate', 'calcium stearoyl lactylate'], codes: ['470', '470a', '470b', '481', '482', '570'], halal: Halal.doubtful, veg: Veg.unsure, why: 'Can come from plant or animal fat.'),
  Rule(id: 'cysteine', name: 'L-cysteine (E920)', words: ['l-cysteine', 'l cysteine', 'cysteine', 'cystine'], codes: ['920', '921'], halal: Halal.doubtful, veg: Veg.unsure, why: 'Often made from duck feathers or hair. Made from plants or microbes it is fine.'),
  Rule(id: 'rennet', name: 'Rennet or enzymes', words: ['rennet', 'animal rennet', 'calf rennet', 'pepsin', 'lipase', 'enzymes', 'enzyme', 'animal enzymes'], halal: Halal.doubtful, veg: Veg.unsure, why: 'Used to make cheese. Can come from a calf or pig. Plant or microbial enzymes are fine.'),
  Rule(id: 'bone_phosphate', name: 'Bone phosphate (E542)', words: ['bone phosphate', 'edible bone phosphate', 'bone char', 'bone meal'], codes: ['542'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'Made from animal bones.'),
  Rule(id: 'flavor_enhancer', name: 'Flavor enhancer (E627, E631)', words: ['disodium inosinate', 'disodium guanylate', 'disodium ribonucleotides', 'calcium ribonucleotides'], codes: ['627', '631', '635'], halal: Halal.doubtful, veg: Veg.unsure, why: 'Can be made from meat or fish, or from yeast. The label rarely says which.'),
  Rule(id: 'castoreum', name: 'Castoreum', words: ['castoreum'], halal: Halal.doubtful, veg: Veg.notVegetarian, why: 'A flavor from beavers. Rare in food.'),

  // ---- Halal, but matters for vegetarian or vegan ----
  Rule(id: 'fish', name: 'Fish or seafood', words: ['fish', 'anchovy', 'anchovies', 'tuna', 'salmon', 'sardine', 'sardines', 'cod', 'fish sauce', 'fish oil', 'shrimp', 'prawn', 'prawns', 'crab', 'lobster', 'shellfish', 'oyster', 'oyster sauce', 'clam', 'squid', 'isinglass', 'fish extract'], veg: Veg.notVegetarian, why: 'Halal for most scholars. Not vegetarian.'),
  Rule(id: 'milk', name: 'Milk', words: ['milk', 'whole milk', 'skim milk', 'nonfat milk', 'milk powder', 'dry milk', 'milk solids', 'milkfat', 'milk fat', 'cream', 'butter', 'buttermilk', 'cheese', 'whey', 'whey protein', 'casein', 'caseinate', 'sodium caseinate', 'lactose', 'yogurt', 'yoghurt', 'ghee', 'curd', 'condensed milk', 'sour cream'], veg: Veg.vegetarian, why: 'Dairy. Halal. Vegetarian, not vegan.'),
  Rule(id: 'egg', name: 'Egg', words: ['egg', 'eggs', 'egg yolk', 'egg yolks', 'egg white', 'egg whites', 'albumen', 'albumin', 'whole egg', 'dried egg'], veg: Veg.vegetarian, why: 'Halal. Vegetarian, not vegan.'),
  Rule(id: 'honey', name: 'Honey', words: ['honey'], veg: Veg.vegetarian, why: 'Halal. Vegetarian, not vegan.'),
  Rule(id: 'beeswax', name: 'Beeswax (E901)', words: ['beeswax', 'bees wax'], codes: ['901'], veg: Veg.vegetarian, why: 'From bees. Halal. Not vegan.'),
  Rule(id: 'lanolin', name: 'Lanolin or vitamin D3', words: ['lanolin', 'vitamin d3', 'cholecalciferol'], veg: Veg.unsure, why: 'Vitamin D3 often comes from sheep wool. Halal. May not be vegan.'),
];

/// Short notes that don't change the verdict.
const List<Rule> noteRules = [
  Rule(id: 'natural_flavors', name: 'Natural flavors', words: ['natural flavor', 'natural flavors', 'natural flavour', 'natural flavours', 'natural flavoring', 'natural flavouring', 'flavoring', 'flavouring', 'artificial flavor', 'artificial flavors'], veg: Veg.unsure, why: 'The maker does not say what is in it. It can hold a little alcohol or animal parts. Ask the maker if you want to be sure.'),
];

/// Names for E numbers we show in the additives list.
const Map<String, String> eNames = {
  '100': 'Curcumin (color)', '101': 'Riboflavin (color)', '102': 'Tartrazine (color)', '110': 'Sunset yellow (color)',
  '120': 'Carmine (color)', '129': 'Allura red (color)', '133': 'Brilliant blue (color)', '150a': 'Caramel color',
  '150d': 'Caramel color', '160a': 'Beta-carotene (color)', '160c': 'Paprika extract (color)', '162': 'Beet red (color)',
  '171': 'Titanium dioxide (color)', '200': 'Sorbic acid', '202': 'Potassium sorbate', '211': 'Sodium benzoate',
  '220': 'Sulfur dioxide', '250': 'Sodium nitrite', '270': 'Lactic acid', '296': 'Malic acid', '300': 'Vitamin C',
  '322': 'Lecithin', '330': 'Citric acid', '331': 'Sodium citrate', '338': 'Phosphoric acid', '407': 'Carrageenan',
  '412': 'Guar gum', '414': 'Gum arabic', '415': 'Xanthan gum', '422': 'Glycerin', '440': 'Pectin', '441': 'Gelatin',
  '450': 'Diphosphates', '466': 'Cellulose gum', '471': 'Mono- and diglycerides', '500': 'Baking soda',
  '503': 'Ammonium carbonate', '542': 'Bone phosphate', '551': 'Silicon dioxide', '621': 'MSG',
  '627': 'Disodium guanylate', '631': 'Disodium inosinate', '904': 'Shellac', '901': 'Beeswax', '920': 'L-cysteine',
  '950': 'Acesulfame K', '951': 'Aspartame', '955': 'Sucralose', '960': 'Stevia',
};
