import 'package:item_dropper/item_dropper.dart';

/// Shared immutable fixtures; selection and mutations belong to each demo.
class DemoData {
  const DemoData._();
  static const fruits = [
    ItemDropperItem(value: 'apple', label: 'Apple'),
    ItemDropperItem(value: 'banana', label: 'Banana'),
    ItemDropperItem(value: 'cherry', label: 'Cherry'),
    ItemDropperItem(value: 'date', label: 'Date'),
    ItemDropperItem(value: 'elderberry', label: 'Elderberry'),
    ItemDropperItem(value: 'fig', label: 'Fig'),
    ItemDropperItem(value: 'grape', label: 'Grape'),
    ItemDropperItem(value: 'honeydew', label: 'Honeydew'),
  ];
  static const states = [
    ItemDropperItem(value: 'al', label: 'Alabama'),
    ItemDropperItem(value: 'ak', label: 'Alaska'),
    ItemDropperItem(value: 'az', label: 'Arizona'),
    ItemDropperItem(value: 'ar', label: 'Arkansas'),
    ItemDropperItem(value: 'ca', label: 'California'),
    ItemDropperItem(value: 'co', label: 'Colorado'),
    ItemDropperItem(value: 'ct', label: 'Connecticut'),
    ItemDropperItem(value: 'de', label: 'Delaware'),
    ItemDropperItem(value: 'fl', label: 'Florida'),
    ItemDropperItem(value: 'ga', label: 'Georgia'),
    ItemDropperItem(value: 'hi', label: 'Hawaii'),
    ItemDropperItem(value: 'id', label: 'Idaho'),
    ItemDropperItem(value: 'il', label: 'Illinois'),
    ItemDropperItem(value: 'in', label: 'Indiana'),
    ItemDropperItem(value: 'ia', label: 'Iowa'),
    ItemDropperItem(value: 'ks', label: 'Kansas'),
    ItemDropperItem(value: 'ky', label: 'Kentucky'),
    ItemDropperItem(value: 'la', label: 'Louisiana'),
    ItemDropperItem(value: 'me', label: 'Maine'),
    ItemDropperItem(value: 'md', label: 'Maryland'),
    ItemDropperItem(value: 'ma', label: 'Massachusetts'),
    ItemDropperItem(value: 'mi', label: 'Michigan'),
    ItemDropperItem(value: 'mn', label: 'Minnesota'),
    ItemDropperItem(value: 'ms', label: 'Mississippi'),
    ItemDropperItem(value: 'mo', label: 'Missouri'),
    ItemDropperItem(value: 'mt', label: 'Montana'),
    ItemDropperItem(value: 'ne', label: 'Nebraska'),
    ItemDropperItem(value: 'nv', label: 'Nevada'),
    ItemDropperItem(value: 'nh', label: 'New Hampshire'),
    ItemDropperItem(value: 'nj', label: 'New Jersey'),
    ItemDropperItem(value: 'nm', label: 'New Mexico'),
    ItemDropperItem(value: 'ny', label: 'New York'),
    ItemDropperItem(value: 'nc', label: 'North Carolina'),
    ItemDropperItem(value: 'nd', label: 'North Dakota'),
    ItemDropperItem(value: 'oh', label: 'Ohio'),
    ItemDropperItem(value: 'ok', label: 'Oklahoma'),
    ItemDropperItem(value: 'or', label: 'Oregon'),
    ItemDropperItem(value: 'pa', label: 'Pennsylvania'),
    ItemDropperItem(value: 'ri', label: 'Rhode Island'),
    ItemDropperItem(value: 'sc', label: 'South Carolina'),
    ItemDropperItem(value: 'sd', label: 'South Dakota'),
    ItemDropperItem(value: 'tn', label: 'Tennessee'),
    ItemDropperItem(value: 'tx', label: 'Texas'),
    ItemDropperItem(value: 'ut', label: 'Utah'),
    ItemDropperItem(value: 'vt', label: 'Vermont'),
    ItemDropperItem(value: 'va', label: 'Virginia'),
    ItemDropperItem(value: 'wa', label: 'Washington'),
    ItemDropperItem(value: 'wv', label: 'West Virginia'),
    ItemDropperItem(value: 'wi', label: 'Wisconsin'),
    ItemDropperItem(value: 'wy', label: 'Wyoming'),
  ];
  static const countries = [
    ItemDropperItem(value: 'us', label: 'United States'),
    ItemDropperItem(value: 'uk', label: 'United Kingdom'),
    ItemDropperItem(value: 'ca', label: 'Canada'),
    ItemDropperItem(value: 'au', label: 'Australia'),
    ItemDropperItem(value: 'de', label: 'Germany'),
    ItemDropperItem(value: 'fr', label: 'France'),
    ItemDropperItem(value: 'jp', label: 'Japan'),
    ItemDropperItem(value: 'cn', label: 'China'),
    ItemDropperItem(value: 'in', label: 'India'),
    ItemDropperItem(value: 'br', label: 'Brazil'),
    ItemDropperItem(value: 'mx', label: 'Mexico'),
    ItemDropperItem(value: 'es', label: 'Spain'),
    ItemDropperItem(value: 'it', label: 'Italy'),
    ItemDropperItem(value: 'ru', label: 'Russia'),
    ItemDropperItem(value: 'kr', label: 'South Korea'),
  ];
  static const maxTestItems = [
    ItemDropperItem(value: 'item1', label: 'Item 1'),
    ItemDropperItem(value: 'item2', label: 'Item 2'),
    ItemDropperItem(value: 'item3', label: 'Item 3'),
    ItemDropperItem(value: 'item4', label: 'Item 4'),
    ItemDropperItem(value: 'item5', label: 'Item 5'),
    ItemDropperItem(value: 'item6', label: 'Item 6'),
    ItemDropperItem(value: 'item7', label: 'Item 7'),
    ItemDropperItem(value: 'item8', label: 'Item 8'),
    ItemDropperItem(value: 'item9', label: 'Item 9'),
    ItemDropperItem(value: 'item10', label: 'Item 10'),
  ];
  static const citiesWithStates = <ItemDropperRow<String>>[
    // New York group
    ItemDropperGroupHeader(label: 'New York'),
    ItemDropperItem(value: 'nyc', label: 'New York City'),
    ItemDropperItem(value: 'buffalo', label: 'Buffalo'),
    ItemDropperItem(value: 'rochester', label: 'Rochester'),
    ItemDropperItem(value: 'albany', label: 'Albany'),
    ItemDropperItem(value: 'syracuse', label: 'Syracuse'),
    // Connecticut group
    ItemDropperGroupHeader(label: 'Connecticut'),
    ItemDropperItem(value: 'hartford', label: 'Hartford'),
    ItemDropperItem(value: 'new_haven', label: 'New Haven'),
    ItemDropperItem(value: 'stamford', label: 'Stamford'),
    ItemDropperItem(value: 'bridgeport', label: 'Bridgeport'),
    ItemDropperItem(value: 'waterbury', label: 'Waterbury'),
    // New Jersey group
    ItemDropperGroupHeader(label: 'New Jersey'),
    ItemDropperItem(value: 'newark', label: 'Newark'),
    ItemDropperItem(value: 'jersey_city', label: 'Jersey City'),
    ItemDropperItem(value: 'paterson', label: 'Paterson'),
    ItemDropperItem(value: 'edison', label: 'Edison'),
    ItemDropperItem(value: 'trenton', label: 'Trenton'),
  ];
  static const deletableDemoBaseItems = [
    ItemDropperItem(value: 'd1', label: 'Deletable 1', isDeletable: true),
    ItemDropperItem(value: 'd2', label: 'Deletable 2', isDeletable: true),
    ItemDropperItem(value: 'd3', label: 'Deletable 3', isDeletable: true),
    ItemDropperItem(value: 'd4', label: 'Deletable 4', isDeletable: true),
    ItemDropperItem(value: 'd5', label: 'Deletable 5', isDeletable: true),
    ItemDropperItem(value: 'k6', label: 'Keep 6'),
    ItemDropperItem(value: 'k7', label: 'Keep 7'),
    ItemDropperItem(value: 'k8', label: 'Keep 8'),
    ItemDropperItem(value: 'k9', label: 'Keep 9'),
    ItemDropperItem(value: 'k10', label: 'Keep 10'),
  ];
  static const disabledDemoBaseItems = [
    ItemDropperItem(value: 'e1', label: 'Item 1', isEnabled: true),
    ItemDropperItem(value: 'e2', label: 'Item 2', isEnabled: false),
    ItemDropperItem(value: 'e3', label: 'Item 3', isEnabled: true),
    ItemDropperItem(value: 'e4', label: 'Item 4', isEnabled: false),
    ItemDropperItem(value: 'e5', label: 'Item 5', isEnabled: true),
    ItemDropperItem(value: 'e6', label: 'Item 6', isEnabled: false),
    ItemDropperItem(value: 'e7', label: 'Item 7', isEnabled: true),
    ItemDropperItem(value: 'e8', label: 'Item 8', isEnabled: false),
    ItemDropperItem(value: 'e9', label: 'Item 9', isEnabled: true),
    ItemDropperItem(value: 'e10', label: 'Item 10', isEnabled: false),
  ];
  static const fontSizeTestItems = [
    ItemDropperItem(value: 'y', label: 'y'),
    ItemDropperItem(value: 'j', label: 'j'),
    ItemDropperItem(value: 'g', label: 'g'),
    ItemDropperItem(value: '14', label: '14'),
    ItemDropperItem(value: '16', label: '16'),
    ItemDropperItem(value: '18', label: '18'),
    ItemDropperItem(value: '20', label: '20'),
  ];
  static const decorationTestItems = [
    ItemDropperItem(value: 'alpha', label: 'Alpha'),
    ItemDropperItem(value: 'beta', label: 'Beta'),
    ItemDropperItem(value: 'gamma', label: 'Gamma'),
    ItemDropperItem(value: 'delta', label: 'Delta'),
    ItemDropperItem(value: 'epsilon', label: 'Epsilon'),
    ItemDropperItem(value: 'zeta', label: 'Zeta'),
    ItemDropperItem(value: 'eta', label: 'Eta'),
    ItemDropperItem(value: 'theta', label: 'Theta'),
    ItemDropperItem(value: 'iota', label: 'Iota'),
    ItemDropperItem(value: 'kappa', label: 'Kappa'),
  ];
  static const addEnabledItems = [
    ItemDropperItem(value: 'task1', label: 'Task 1'),
    ItemDropperItem(value: 'task2', label: 'Task 2'),
    ItemDropperItem(value: 'task3', label: 'Task 3'),
  ];
  static final numbers = List<ItemDropperItem<int>>.unmodifiable(
    List.generate(
      50,
      (index) =>
          ItemDropperItem(value: index + 1, label: 'Number ${index + 1}'),
    ),
  );
  static const _labels = [
    'Product',
    'Component',
    'Element',
    'Widget',
    'Module',
    'Entity',
    'Object',
    'Asset',
  ];
  static final largeItemsList = List<ItemDropperItem<int>>.unmodifiable(
    List.generate(
      5000,
      (index) => ItemDropperItem(
        value: index,
        label:
            'Item ${index.toString().padLeft(4, '0')} - ${_labels[index % _labels.length]}',
      ),
    ),
  );
}
