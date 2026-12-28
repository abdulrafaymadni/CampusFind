typedef RowData = Map<String, dynamic>;
const categories = [
  'Electronics',
  'Cards',
  'Bags',
  'Books',
  'Keys',
  'Clothing',
  'Other',
];
bool matches(
  RowData item,
  String search,
  String kind,
  String category,
  String place,
) {
  final words = [
    'title',
    'place',
    'category',
    'description',
  ].map((k) => item[k]).join(' ').toLowerCase();
  return item['status'] == 'Open' &&
      (kind == 'All' || kind == item['kind']) &&
      (category == 'All' || category == item['category']) &&
      (place == 'All' || place == item['place']) &&
      search.trim().toLowerCase().split(RegExp(r'\s+')).every(words.contains);
}

String claimId(String report, String user) => '${report}_$user';

List<RowData> suggestions(RowData current, Iterable<RowData> rows) {
  Set<String> words(RowData r) => r['title']
      .toString()
      .toLowerCase()
      .split(RegExp(r'\W+'))
      .where((s) => s.length > 2)
      .toSet();
  final title = words(current);
  int score(RowData r) =>
      title.intersection(words(r)).length * 2 +
      (current['place'].toLowerCase() == r['place'].toLowerCase() ? 1 : 0);
  final result = rows
      .where(
        (r) =>
            r['kind'] != current['kind'] &&
            r['category'] == current['category'] &&
            r['status'] == 'Open' &&
            score(r) > 0,
      )
      .toList();
  result.sort((a, b) => score(b).compareTo(score(a)));
  return result.take(3).toList();
}

String responseStatus(RowData r, RowData c) =>
    r['status'] != 'Open' && c['status'] == 'Waiting' ? 'Closed' : c['status'];
