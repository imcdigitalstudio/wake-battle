"""Gives every dish the food photo model can name a calorie estimate.

Each dish name is matched, by its words, to one of about 90 typical foods
(per 100 g: kcal, protein, carbs, fat; plus a normal serving). Writes lib/dish_map.dart.
usage: python3 tool/make_dish_map.py
"""
import re

# id: (kcal, protein, carbs, fat, grams, portion)
T = {
 'soup': (55, 3, 6, 2, 350, '1 bowl'), 'cream_soup': (90, 2.5, 8, 5.5, 350, '1 bowl'), 'noodle_soup': (60, 4, 7, 1.5, 450, '1 bowl'),
 'stew': (110, 8, 7, 5.5, 300, '1 bowl'), 'curry': (150, 10, 7, 9, 250, '1 bowl'), 'veg_curry': (110, 3.5, 11, 6, 250, '1 bowl'),
 'dal': (115, 7, 17, 2.5, 250, '1 bowl'), 'chili': (110, 8, 10, 4.5, 300, '1 bowl'),
 'rice_dish': (165, 5, 26, 4.5, 300, '1 plate'), 'fried_rice': (165, 4.5, 24, 5.5, 300, '1 plate'), 'biryani': (180, 8, 24, 6, 350, '1 plate'),
 'plain_rice': (130, 2.7, 28, 0.3, 160, '1 cup'), 'risotto': (140, 4, 20, 5, 300, '1 plate'), 'porridge': (70, 2, 13, 1, 300, '1 bowl'),
 'noodles': (150, 6, 22, 4.5, 300, '1 plate'), 'pasta': (165, 6.5, 22, 6, 300, '1 plate'), 'creamy_pasta': (200, 7, 22, 9, 300, '1 plate'),
 'lasagna': (135, 8, 12, 6, 300, '1 piece'), 'dumpling': (210, 9, 25, 8, 150, '6 pieces'), 'bun': (250, 8, 40, 6, 100, '1 bun'),
 'bread': (265, 9, 49, 3.2, 60, '2 slices'), 'flatbread': (300, 8, 50, 7, 80, '1 piece'), 'paratha': (320, 6.5, 40, 15, 80, '1 paratha'),
 'fried_bread': (360, 6, 45, 17, 60, '2 pieces'), 'toast': (280, 9, 40, 9, 80, '2 slices'), 'pancake': (227, 6.4, 28, 10, 150, '3 pancakes'),
 'crepe': (220, 6, 28, 9, 120, '2 crepes'), 'waffle': (291, 7.9, 33, 14, 75, '1 waffle'), 'pizza': (266, 11, 33, 10, 214, '2 slices'),
 'burger': (250, 13, 22, 12, 220, '1 burger'), 'hot_dog': (290, 10, 22, 18, 130, '1 hot dog'), 'sandwich': (230, 11, 25, 9, 200, '1 sandwich'),
 'wrap': (220, 10, 25, 9, 220, '1 wrap'), 'taco': (210, 10, 18, 11, 170, '2 tacos'), 'burrito': (190, 9, 22, 7, 300, '1 burrito'),
 'kebab': (215, 18, 4, 14, 150, '1 serving'), 'grilled_meat': (230, 26, 1, 14, 150, '1 serving'), 'steak': (250, 26, 0, 16, 170, '1 steak'),
 'roast_chicken': (190, 27, 0, 9, 200, '1 serving'), 'fried_chicken': (260, 20, 9, 16, 180, '2 pieces'), 'chicken_dish': (180, 18, 6, 9, 250, '1 serving'),
 'meat_dish': (210, 17, 6, 13, 250, '1 serving'), 'sausage': (300, 12, 2, 27, 100, '2 sausages'), 'meatball': (200, 14, 7, 13, 150, '5 meatballs'),
 'fish': (180, 22, 3, 9, 170, '1 fillet'), 'fried_fish': (230, 15, 13, 13, 170, '1 piece'), 'shrimp': (120, 20, 3, 3, 150, '1 serving'),
 'crab': (100, 19, 1, 2, 150, '1 serving'), 'sushi': (150, 6, 28, 1.5, 200, '8 pieces'), 'seafood_dish': (140, 15, 8, 5, 250, '1 serving'),
 'egg_dish': (155, 11, 2, 11, 150, '1 serving'), 'omelette': (155, 11, 1, 12, 150, '2-egg omelette'), 'tofu_dish': (120, 9, 5, 7, 250, '1 serving'),
 'beans': (120, 7, 18, 2.5, 200, '1 cup'), 'salad': (60, 2, 6, 3.5, 200, '1 bowl'), 'rich_salad': (150, 5, 10, 10, 200, '1 bowl'),
 'potato_dish': (150, 3, 20, 7, 200, '1 serving'), 'fries': (312, 3.4, 41, 15, 117, '1 medium'), 'veg_dish': (80, 2.5, 9, 4, 200, '1 serving'),
 'fried_veg': (220, 4, 22, 13, 150, '1 serving'), 'casserole': (160, 8, 14, 8, 250, '1 serving'), 'pie_savory': (260, 9, 22, 15, 180, '1 slice'),
 'pastry_savory': (300, 8, 30, 17, 120, '1 piece'), 'fried_snack': (300, 6, 30, 17, 100, '1 serving'), 'cheese_dish': (280, 13, 15, 19, 150, '1 serving'),
 'dip': (170, 4, 12, 12, 60, '1/4 cup'), 'sauce': (100, 2, 10, 6, 60, '1/4 cup'),
 'cake': (370, 5, 52, 16, 100, '1 slice'), 'cheesecake': (321, 5.5, 26, 22, 125, '1 slice'), 'pie_sweet': (260, 2.5, 37, 12, 125, '1 slice'),
 'tart': (350, 4, 45, 17, 100, '1 tart'), 'pastry_sweet': (400, 6, 45, 22, 80, '1 pastry'), 'cookie': (480, 5.5, 64, 23, 40, '2 cookies'),
 'donut': (420, 5, 50, 22, 70, '1 donut'), 'pudding': (130, 3.5, 20, 4, 150, '1 cup'), 'ice_cream': (207, 3.5, 24, 11, 130, '2 scoops'),
 'sweet': (380, 4, 60, 14, 60, '1 serving'), 'indian_sweet': (380, 5, 50, 18, 60, '2 pieces'), 'jelly': (70, 1.5, 16, 0, 120, '1 cup'),
 'candy': (400, 2, 80, 8, 40, '1 handful'), 'chocolate': (535, 7.6, 59, 30, 40, '1 bar'), 'fruit': (55, 0.7, 14, 0.2, 180, '1 cup'),
 'fruit_dessert': (150, 2, 28, 4, 150, '1 cup'), 'cereal': (380, 8, 80, 3, 40, '1 cup'), 'nuts': (600, 18, 20, 52, 30, '1 handful'),
 'drink': (45, 0.5, 11, 0, 300, '1 glass'), 'milk_drink': (100, 3.5, 15, 3, 300, '1 glass'), 'coffee_tea': (40, 1.5, 6, 1.5, 250, '1 cup'),
 'rice_cake': (230, 4, 50, 0.5, 100, '1 serving'), 'mixed_dish': (160, 9, 17, 7, 300, '1 serving'),
}

# Ordered: the first pattern that matches the dish name wins. Words that name the
# dish type are checked before words that only name an ingredient.
R = [
 ('~(tang|guk|jjigae|guksu|jjim)\\b', 'soup'),
 (r'pancake|hotcake|rice cake|fish cake|crab cake|potato cake|cornish|yorkshire pudding|hash brown|spring roll|egg roll|sushi roll|california roll|black pudding|blood sausage|hot chocolate|soda bread|shortcake|cupcake|coffee cake', None),
 (r'burger|hamburger|cheeseburger|slider|whopper', 'burger'), (r'hot dog|corn dog|frankfurter|chili dog|coney', 'hot_dog'),
 (r'cheesecake', 'cheesecake'), ('~\\w+cake\\b', 'cake'), ('~\\w+bread\\b', 'bread'), (r'pain au|cronut', 'pastry_sweet'), (r'ice cream|gelato|sundae|kulfi|sorbet|frozen yogurt|semifreddo|parfait', 'ice_cream'),
 (r'\b(doughnut|donut|beignet|churro|cruller|bomboloni|bambalouni|loukoumades|zeppole|sufganiyah|berliner|krapfen|malasada|youtiao|vada)\b', 'donut'),
 (r'cake|torte|gateau|brownie|muffin|cupcake|madeleine|financier|lamington|roulade|stollen|panettone|baba|savarin|kuchen|bundt|tiramisu', 'cake'),
 (r'\b(pie|cobbler|crumble|crisp|strudel)\b.*\b(apple|cherry|berry|peach|pumpkin|pecan|lemon|key lime|sweet|cream|chocolate|custard|sugar|rhubarb|banoffee|mince)\b|\b(apple|cherry|berry|blueberry|peach|pumpkin|pecan|lemon|key lime|sweet potato|banana cream|chocolate|custard|sugar|rhubarb|banoffee|mince|shoofly|chess)\b.*\b(pie|cobbler|crumble|crisp|strudel)\b|cobbler|crumble|strudel', 'pie_sweet'),
 (r'\btart\b|tartlet|tarte|clafoutis|galette', 'tart'),
 (r'croissant|danish|baklava|eclair|profiterole|cannoli|cream puff|macaron|pastel de nata|mille|napoleon|kouign|pastry|puff|sfogliatella|rugelach|kolach|strudel', 'pastry_sweet'),
 (r'cookie|biscotti|shortbread|snickerdoodle|gingerbread|wafer|ghoriba|maamoul|biscuit(?! and gravy)', 'cookie'),
 (r'pudding|custard|flan|crème caramel|creme caramel|panna cotta|creme brulee|crème brûlée|mousse|kheer|payasam|halwa|halva|trifle|blancmange|rice pudding|bread pudding|posset|junket|zabaglione', 'pudding'),
 (r'jalebi|gulab|rasgulla|laddu|ladoo|barfi|burfi|peda|sandesh|rasmalai|mysore pak|soan|kaju|imarti|ghevar|modak|chikki|shrikhand|basundi|rabri|malpua|meetha|pitha|sweet', 'indian_sweet'),
 (r'jelly|jello|gelatin|agar', 'jelly'), (r'candy|toffee|fudge|caramel|brittle|nougat|marshmallow|lollipop|praline|marzipan|turron|licorice|liquorice|halwa|delight|gummy', 'candy'),
 (r'chocolate|truffle', 'chocolate'),
 (r'smoothie|milkshake|shake|lassi|horchata|bubble tea|boba|hot chocolate|eggnog|kefir|milk', 'milk_drink'),
 (r'\b(coffee|tea|chai|latte|espresso|cappuccino|matcha)\b', 'coffee_tea'),
 (r'juice|lemonade|soda|punch|cider|sherbet|sharbat|agua fresca|drink|kvass|wine|beer|cocktail|sake|sangria|liqueur|whisky|vodka|rum', 'drink'),
 (r'fruit salad|compote|fruit cocktail|baked apple|poached pear|macedonia|ambrosia', 'fruit_dessert'),
 (r'chowder|bisque|cream of|velouté|potage|vichyssoise|soup.*cream|cream.*soup', 'cream_soup'),
 (r'pho|ramen|udon|laksa|noodle soup|soba soup|mee soto|bun bo|wonton noodle|beef noodle|jjamppong|guksu|naengmyeon|kalguksu|saimin|hu tieu|khao soi|boat noodles|noodles in soup', 'noodle_soup'),
 (r'soup|broth|consomm|gazpacho|borscht|tang\b|guk\b|sopa|zuppa|minestrone|pozole|menudo|caldo|rasam|shorba|harira|avgolemono|solyanka|okroshka|tom yum|tom kha|sinigang|miso', 'soup'),
 (r'chili con carne|\bchili\b(?! pepper)|chilli', 'chili'),
 (r'stew|jjigae|ragout|goulash|stroganoff|tagine|tajine|cassoulet|daube|bourguignon|fricassee|gumbo|jambalaya|feijoada|cocido|ratatouille|jeongol|hot pot|hotpot|pot au feu|irish|hash|braise|jjim|adobo|tinola|nihari|haleem|paya|potjie|bigos|sancocho|ajiaco|estofado|guisado|olla', 'stew'),
 (r'\b(dal|daal|dhal|sambar|rajma|chole|chana|misal|kadhi|dal bhat|usal)\b', 'dal'),
 (r'paneer|aloo gobi|baingan|bhindi|palak|saag|navratan|kofta curry|malai kofta|veg.*curry|vegetable curry|korma.*veg|sabzi|subzi|bharta|poriyal|thoran|avial|kootu', 'veg_curry'),
 (r'curry|masala|tikka masala|korma|vindaloo|rogan|karahi|kadai|jalfrezi|madras|bhuna|do pyaza|makhani|butter chicken|rendang|massaman|phanaeng|panang|kari|gulai|kare|tikka|tandoori|saag|keema|qorma|salan', 'curry'),
 (r'biryani|biriyani|pulao|pilaf|pilau|plov|polo\b|tahdig|mandi|kabsa|maqluba|machboos', 'biryani'),
 (r'fried rice|nasi goreng|com chien|khao pad|chahan|bokkeumbap|yangzhou', 'fried_rice'),
 (r'risotto|paella|arancini', 'risotto'),
 (r'congee|porridge|jook|juk\b|oatmeal|grits|polenta|upma|pongal|khichdi|khichri|kasha|genfo|ugali|fufu|sadza|nshima|pap\b|banku|kenkey', 'porridge'),
 (r'\b(rice|gohan|bap|nasi|arroz|riz|khao|com)\b|bibimbap|donburi|don\b|omurice|jollof|onigiri', 'rice_dish'),
 (r'rice cake|tteok|mochi|dango|puttu|idli|idiyappam|appam|kue|nian gao', 'rice_cake'),
 (r'lasagna|lasagne|moussaka|pastitsio|cannelloni|manicotti|baked ziti|timballo', 'lasagna'),
 (r'carbonara|alfredo|mac and cheese|macaroni and cheese|cacio|stroganoff', 'creamy_pasta'),
 (r'spaghetti|pasta|penne|fettuccine|linguine|rigatoni|tagliatelle|pappardelle|ravioli|tortellini|gnocchi|orecchiette|fusilli|farfalle|bucatini|macaroni|orzo|scampi|vongole|bolognese|pesto|ziti|noodle kugel|spätzle|spaetzle|pelmeni|vareniki|pierogi|varenyky', 'pasta'),
 (r'noodle|mein|chow fun|pad thai|pad see ew|lo mein|soba|yakisoba|japchae|mee\b|mi goreng|bihun|vermicelli|kway teow|char kway|hokkien|pancit|glass noodle|dandan|biangbiang|guo|fun\b|rice noodle|cellophane', 'noodles'),
 (r'dumpling|gyoza|potsticker|wonton|jiaozi|mandu|momo|xiaolongbao|siu mai|shumai|har gow|dim sum|khinkali|manti|buuz|ravioli', 'dumpling'),
 (r'\bbun\b|bao|baozi|mantou|char siu bao|pandesal|brioche|roll\b|bagel|pretzel|scone|ppang|pan\b|bolo|kaiser|pastel', 'bun'),
 (r'paratha|parotta|kulcha|thepla', 'paratha'),
 (r'puri|bhatura|bhature|poori|luchi|sopaipilla|fry bread|frybread|langos|mandazi|puff puff|bake\b', 'fried_bread'),
 (r'naan|roti|chapati|pita|flatbread|lavash|tortilla|injera|arepa|pupusa|focaccia|bhakri|lahmacun|piadina|sel roti|khubz|matnakash|tandoor', 'flatbread'),
 (r'french toast|toast|bruschetta|crostini|welsh rarebit', 'toast'),
 (r'bread|loaf|cornbread|soda bread|baguette|ciabatta|sourdough|rye|challah|focaccia|bread', 'bread'),
 (r'pancake|hotcake|dosa|uttapam|chilla|cheela|okonomiyaki|pajeon|jeon\b|blini|bing\b|latke|hash brown|hoppers|crumpet|pesarattu|injera', 'pancake'),
 (r'crepe|crêpe|blintz|palacinka|galette', 'crepe'), (r'waffle', 'waffle'),
 (r'pizza|calzone|flammkuchen|tarte flambée|pide|khachapuri|manakish|lahmajoun|stromboli', 'pizza'),
 (r'sandwich|sub\b|hoagie|panini|po.? ?boy|club|banh mi|reuben|grilled cheese|cheesesteak|sloppy joe|cubano|torta|bocadillo|toastie|vada pav|pav bhaji|pav|dabeli|gatsby|beef on weck|muffuletta|melt', 'sandwich'),
 (r'wrap|shawarma|gyro|doner|döner|kati roll|frankie|falafel|souvlaki pita|durum|burrito bowl', 'wrap'),
 (r'taco|tostada|quesadilla|enchilada|tamale|chimichanga|flauta|taquito|sope|gordita|empanada', 'taco'),
 (r'burrito|fajita', 'burrito'),
 (r'kebab|kabab|kebap|seekh|shish|souvlaki|satay|sate\b|yakitori|skewer|anticucho|brochette|shashlik|suya|chuan|tikka', 'kebab'),
 (r'meatball|kofta|köfte|kofte|polpette|frikadel|albondigas|bitterballen|cevapi|ćevapi', 'meatball'),
 (r'sausage|chorizo|bratwurst|kielbasa|salami|pepperoni|boerewors|longganisa|merguez|haggis|black pudding|blood|bacon|ham\b|prosciutto|pancetta|jamón|pork', 'sausage'),
 (r'fried chicken|chicken nugget|chicken finger|chicken tender|karaage|chicken 65|popcorn chicken|buffalo wing|chicken wing|wing\b|katsu|schnitzel|cutlet|milanesa|chicken fried|tonkatsu|kiev|cordon bleu', 'fried_chicken'),
 (r'roast chicken|rotisserie|tandoori chicken|grilled chicken|chicken roast|peri peri|piri piri|jerk chicken|beer can|roast turkey|turkey|duck|goose|peking|confit', 'roast_chicken'),
 (r'chicken|pollo|poulet|gai\b|ayam|dak|murgh|hen|poultry', 'chicken_dish'),
 (r'steak|ribeye|sirloin|t-bone|tenderloin|filet mignon|churrasco|asado|picanha|carne asada|bulgogi|galbi|kalbi|brisket|prime rib|roast beef|pot roast|tri-tip', 'steak'),
 (r'barbecue|bbq|grill|grilled|roast\b|roasted|rib|ribs|lamb chop|chop\b|gyu|yakiniku|samgyeopsal|lechon|char siu|siu yuk|porchetta|shawarma|mutton|lamb|goat|venison|rabbit|veal|beef|pork', 'grilled_meat'),
 (r'meatloaf|shepherd|cottage pie|pot pie|meat pie|pasty|pastie|tourtière|tourtiere|bobotie|empanada|samosa|kachori|sambusa|börek|borek|spanakopita|quiche|vol-au-vent|sausage roll|knish|piroshki|pirozhki|bierock|calzone|patty', 'pie_savory'),
 (r'sushi|sashimi|maki|nigiri|temaki|uramaki|chirashi|poke|ceviche|kinilaw|tartare|crudo|carpaccio', 'sushi'),
 (r'fish and chips|fish fry|fried fish|fish finger|fish stick|tempura|fritto misto|calamari|fish cake|crab cake|fritter|pakora|pakoda|bhaji|bajji|onion ring|tempura', 'fried_fish'),
 (r'shrimp|prawn|scampi|langoustine|crayfish|crawfish', 'shrimp'), (r'crab|lobster|clam|oyster|mussel|scallop|squid|octopus|cuttlefish|abalone|sea urchin|conch|whelk', 'crab'),
 (r'fish|salmon|tuna|cod|trout|mackerel|sardine|anchovy|herring|tilapia|halibut|sea bass|snapper|catfish|eel|unagi|haddock|pollock|carp|pomfret|hilsa|bangus|mahi|swordfish|grouper|lox|gravlax|smoked', 'fish'),
 (r'seafood|cioppino|bouillabaisse|zarzuela|frutti di mare', 'seafood_dish'),
 (r'omelet|omelette|frittata|tortilla española|tamagoyaki|kuku|shakshuka|menemen|eggs?\b|benedict|huevos|scrambled|deviled|quiche', 'omelette'),
 (r'tofu|tempeh|seitan|tahu|dubu|mapo', 'tofu_dish'),
 (r'beans|bean\b|lentil|chickpea|hummus|ful medames|foul|feijoada|refried|cholent|baked beans|frijoles|edamame', 'beans'),
 (r'hummus|baba ghanoush|baba ganoush|guacamole|tzatziki|salsa|dip|raita|chutney|muhammara|tapenade|queso|fondue|aioli|pâté|pate|rillettes|spread|labneh|skordalia', 'dip'),
 (r'caesar|potato salad|macaroni salad|pasta salad|egg salad|chicken salad|tuna salad|cobb|waldorf|coleslaw|slaw|olivier|seven-layer|taco salad|snickers salad|watergate|ambrosia|jello salad|frogeye', 'rich_salad'),
 (r'salad|salat|ensalada|insalata|som tam|larb|laab|yam\b|gado gado|rojak|kachumber|fattoush|tabbouleh|tabouli|caprese|niçoise|nicoise|panzanella|kimchi|pickle|achar|sauerkraut|namul|banchan|tsukemono', 'salad'),
 (r'french fries|fries|chips|patatas bravas|poutine|wedges|tater tots|hash brown|home fries|rösti|rosti|croquette|croqueta', 'fries'),
 (r'potato|potatoes|aloo|mash|gratin|dauphinoise|colcannon|bubble and squeak|pierogi|latke|duchess|hasselback|boxty|stamppot', 'potato_dish'),
 (r'pakora|pakoda|bhaji|bhajji|tempura|fritter|vada|wada|bonda|samosa|spring roll|egg roll|lumpia|crispy|nachos|chips|crackers|kachori|chakli|murukku|mathri|namak|chivda|mixture|sev|bhel|chaat|pani puri|golgappa|papdi|dahi', 'fried_snack'),
 (r'casserole|bake\b|baked|gratin|kugel|hotdish|strata|pot pie', 'casserole'),
 (r'mac and cheese|cheese|fondue|raclette|saganaki|halloumi|burrata|mozzarella|poutine|queso', 'cheese_dish'),
 (r'sauce|gravy|curry sauce|mole|salsa verde|chimichurri|pesto', 'sauce'),
 (r'vegetable|veggie|veg\b|eggplant|aubergine|okra|cabbage|cauliflower|broccoli|spinach|greens|mushroom|zucchini|squash|pumpkin|asparagus|artichoke|stuffed pepper|dolma|sarma|stir.?fry|chop suey|ratatouille|caponata|escalivada|imam bayildi|ajapsandali|pisto|lecho|succotash|tumbet', 'veg_dish'),
 (r'cereal|granola|muesli|cornflakes|oats', 'cereal'), (r'nut\b|nuts|almond|cashew|peanut|pistachio|walnut|trail mix', 'nuts'),
 (r'fruit|mango|banana|apple|berry|berries|strawberr|grape|melon|watermelon|pineapple|orange|papaya|guava|lychee|durian|jackfruit|kiwi|peach|plum|cherry|fig|date|pomegranate|persimmon', 'fruit'),
 (r'pie|pastry', 'pie_savory'), (r'fried', 'fried_veg'), (r'plantain|corn|tomato', 'veg_dish'),
]

SPECIAL = {'pancake': 'pancake', 'hotcake': 'pancake', 'rice cake': 'rice_cake', 'fish cake': 'fried_fish', 'crab cake': 'fried_fish',
 'potato cake': 'potato_dish', 'cornish': 'pie_savory', 'yorkshire pudding': 'bread', 'hash brown': 'fries', 'spring roll': 'fried_snack',
 'egg roll': 'fried_snack', 'sushi roll': 'sushi', 'california roll': 'sushi', 'black pudding': 'sausage', 'blood sausage': 'sausage',
 'hot chocolate': 'milk_drink', 'soda bread': 'bread', 'shortcake': 'cake', 'cupcake': 'cake', 'coffee cake': 'cake'}

def norm(s):
    return s.lower()

labels = [l.strip() for l in open('assets/model/food_labels.txt', encoding='utf-8') if l.strip()][1:]
out, miss = {}, []
for l in labels:
    n = norm(l)
    for pat, tid in R:
        if tid is None:
            m = re.search(r'\b(?:' + pat + ')', n)
            if m:
                tid = SPECIAL[m.group(0)]
                out[l] = tid
                break
            continue
        rx = pat[1:] if pat.startswith('~') else r'\b(?:' + pat + ')'
        if re.search(rx, n):
            out[l] = tid
            break
    else:
        out[l] = 'mixed_dish'
        miss.append(l)
    if l in out and out[l] is None:
        pass

def dart(s):
    return s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$')

lines = ["// Made by tool/make_dish_map.py. Do not edit by hand.", "// Typical values per 100 g for each kind of dish, and which kind each dish name is.", "",
         "class DishKind {", "  const DishKind(this.kcal, this.p, this.c, this.f, this.g, this.portion);",
         "  final double kcal, p, c, f, g;", "  final String portion;", "}", "",
         "const dishKinds = <String, DishKind>{"]
for k, v in T.items():
    lines.append(f"  '{k}': DishKind({v[0]}, {v[1]}, {v[2]}, {v[3]}, {v[4]}, '{dart(v[5])}'),")
lines += ["};", "", "/// Dish names from the food photo model, and their kind.", "const dishKindOf = <String, String>{"]
for l, t in out.items():
    lines.append(f"  '{dart(l)}': '{t}',")
lines += ["};", ""]
open('lib/dish_map.dart', 'w', encoding='utf-8').write('\n'.join(lines))
from collections import Counter
c = Counter(out.values())
print(len(labels), 'dishes;', len(miss), 'fell to mixed_dish')
print(c.most_common(15))
print('unmatched sample:', miss[:120])
