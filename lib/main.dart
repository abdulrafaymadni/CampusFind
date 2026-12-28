import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import 'config.dart';
import 'domain.dart';
import 'data.dart';

const ink = Color(0xff102f39),
    teal = Color(0xff007565),
    mint = Color(0xffbaf4d9),
    paper = Color(0xfff3f6f5);
const icons = [
  Icons.devices_rounded,
  Icons.badge_outlined,
  Icons.backpack_outlined,
  Icons.menu_book,
  Icons.key,
  Icons.checkroom,
  Icons.inventory_2_outlined,
];
Text heading(String s, [double size = 22, Color color = ink]) => Text(
  s,
  style: TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -.5,
    color: color,
  ),
);
ThemeData get theme => ThemeData(
  scaffoldBackgroundColor: paper,
  colorScheme: ColorScheme.fromSeed(
    seedColor: teal,
    primary: teal,
    surface: Colors.white,
    onSurface: ink,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: paper,
    foregroundColor: ink,
    scrolledUnderElevation: 0,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: options);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CampusFind',
      theme: theme,
      home: const Gate(),
    ),
  );
}

void message(BuildContext c, String s) {
  if (c.mounted) {
    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s)));
  }
}

const gap = SizedBox(height: 14);
Widget box(Widget child, [Color color = Colors.white]) => Container(
  padding: const EdgeInsets.all(18),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(22),
  ),
  child: child,
);
Widget brand() => Row(
  children: [
    const CircleAvatar(
      backgroundColor: mint,
      foregroundColor: ink,
      child: Icon(Icons.travel_explore_rounded),
    ),
    const SizedBox(width: 10),
    Flexible(
      child: FittedBox(fit: BoxFit.scaleDown, child: heading('CampusFind')),
    ),
  ],
);

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _Gate();
}

class _Gate extends State<Gate> {
  bool demo = false, register = false, busy = false, hide = true;
  String email = '', password = '', warning = '';
  Future<void> login([bool reset = false]) async {
    setState(() {
      busy = true;
      warning = '';
    });
    try {
      final auth = FirebaseAuth.instance;
      if (reset) {
        await auth.sendPasswordResetEmail(email: email.trim());
        if (mounted) {
          message(context, 'Check your inbox for reset instructions.');
        }
      } else if (register) {
        await auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      }
    } on FirebaseAuthException catch (e) {
      warning = e.message ?? e.code;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, s) {
      if (demo || s.data != null) {
        return ChangeNotifierProvider(
          key: ValueKey(s.data?.uid ?? 'demo'),
          create: (_) => Board(demo)..init(),
          child: Home(
            exit: () {
              email = password = warning = '';
              hide = true;
              register = false;
              if (demo) {
                setState(() => demo = false);
              } else {
                FirebaseAuth.instance.signOut();
              }
            },
          ),
        );
      }
      return Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              gap,
              brand(),
              const SizedBox(height: 36),
              box(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.radar, size: 56, color: mint),
                    gap,
                    heading(
                      'Lost on campus?\nFind it together.',
                      31,
                      Colors.white,
                    ),
                    gap,
                    const Text(
                      'AIR UNIVERSITY   /   ISLAMABAD',
                      style: TextStyle(color: mint, letterSpacing: 1.6),
                    ),
                  ],
                ),
                ink,
              ),
              gap,
              heading(register ? 'Create account' : 'Welcome back'),
              gap,
              TextField(
                keyboardType: TextInputType.emailAddress,
                onChanged: (v) => email = v,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              gap,
              TextField(
                obscureText: hide,
                onChanged: (v) => password = v,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => hide = !hide),
                    icon: Icon(hide ? Icons.visibility : Icons.visibility_off),
                  ),
                ),
              ),
              if (warning.isNotEmpty)
                Text(warning, style: const TextStyle(color: Colors.red)),
              gap,
              FilledButton(
                onPressed: busy ? null : () => login(),
                child: Text(register ? 'Create account' : 'Sign in'),
              ),
              TextButton(
                onPressed: () => setState(() => register = !register),
                child: Text(
                  register
                      ? 'Already registered? Sign in'
                      : 'New here? Create an account',
                ),
              ),
              if (!register)
                TextButton(
                  onPressed: busy ? null : () => login(true),
                  child: const Text('Forgot password?'),
                ),
              OutlinedButton(
                onPressed: () => setState(() => demo = true),
                child: const Text('Explore offline demo'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

void open(BuildContext c, Widget screen) => Navigator.push(
  c,
  MaterialPageRoute(
    builder: (_) =>
        ChangeNotifierProvider.value(value: c.read<Board>(), child: screen),
  ),
);
Uint8List safePhoto(String s) {
  try {
    return base64Decode(s);
  } on FormatException {
    return Uint8List(0);
  }
}

Widget photo(RowData r, [double size = 84]) {
  final i = categories.indexOf(r['category']);
  return ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      width: size,
      height: size,
      child: r['photo'] == ''
          ? ColoredBox(
              color: [
                mint,
                const Color(0xffffe7cd),
                const Color(0xffe2e4ff),
              ][i % 3],
              child: Icon(icons[i < 0 ? 6 : i], size: size * .48, color: ink),
            )
          : Image.memory(
              safePhoto(r['photo']),
              cacheWidth: (size * 2.5).round(),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
            ),
    ),
  );
}

Widget badge(String s) => Text(
  s.toUpperCase(),
  style: TextStyle(
    fontWeight: FontWeight.w800,
    fontSize: 11,
    letterSpacing: 1.1,
    color: s == 'Lost' ? const Color(0xffae4c14) : teal,
  ),
);

class Home extends StatefulWidget {
  final VoidCallback exit;
  const Home({super.key, required this.exit});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  int tab = 0;
  String q = '', kind = 'All', category = 'All', place = 'All';
  @override
  Widget build(BuildContext context) {
    final b = context.watch<Board>();
    if (!b.ready) {
      return Scaffold(
        body: Center(
          child: b.error == null
              ? const CircularProgressIndicator()
              : Text(b.error!),
        ),
      );
    }
    final waitingCount = b.claims.values
        .where(
          (c) =>
              c['owner'] == b.uid &&
              c['status'] == 'Waiting' &&
              b.items[c['report']]?['status'] == 'Open',
        )
        .length;
    final all = b.items.values.toList()
      ..sort((a, b) => b['time'].compareTo(a['time']));
    final list = all
        .where(
          (r) => tab == 0
              ? matches(r, q, kind, category, place)
              : tab == 1
              ? r['owner'] == b.uid
              : b.claims.containsKey(claimId(r['id'], b.uid)),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: brand(),
        actions: [
          if (b.demo)
            IconButton(
              tooltip: 'Reset demo',
              icon: const Icon(Icons.restart_alt),
              onPressed: () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Reset demo?'),
                    content: const Text(
                      'This replaces only local demo reports and claims with the four original examples.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                );
                if (yes == true && mounted) {
                  setState(() {
                    tab = 0;
                    q = '';
                    kind = category = place = 'All';
                  });
                  await b.resetDemo();
                }
              },
            ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: widget.exit,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        onPressed: () => open(context, const Report()),
        icon: const Icon(Icons.add),
        label: const Text('Report item'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() {
          tab = i;
          if (i != 0) q = "";
        }),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: waitingCount,
              isLabelVisible: waitingCount > 0,
              child: const Icon(Icons.inventory_2_outlined),
            ),
            label: 'My reports',
          ),
          const NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            label: 'My claims',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          if (b.demo)
            Row(
              children: [
                Expanded(child: badge('Demo  •  ${b.uid}')),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => setState(
                    () => b.person = b.uid == 'Ali' ? 'Sara' : 'Ali',
                  ),
                  icon: const Icon(Icons.swap_horiz),
                  label: Text('Switch to ${b.uid == 'Ali' ? 'Sara' : 'Ali'}'),
                ),
              ],
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                b.account.email ?? '',
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${b.online ? 'Live' : 'Offline cache'}  •  ${b.queue.length} pending',
              ),
              trailing: IconButton(
                onPressed: b.sync,
                icon: const Icon(Icons.sync),
              ),
            ),
          if (b.error != null) Text(b.error!),
          if (tab == 0) ...[
            box(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AIR UNIVERSITY   /   ISLAMABAD',
                    style: TextStyle(
                      color: mint,
                      fontSize: 11,
                      letterSpacing: 1.7,
                    ),
                  ),
                  heading('Campus board', 28, Colors.white),
                  gap,
                  TextField(
                    onChanged: (v) => setState(() => q = v),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search items or places',
                    ),
                  ),
                ],
              ),
              ink,
            ),
            gap,
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final t in ['All', 'Lost', 'Found'])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        showCheckmark: false,
                        selected: t == kind,
                        label: Text(t),
                        onSelected: (_) => setState(() => kind = t),
                      ),
                    ),
                  PopupMenuButton<String>(
                    tooltip: 'Category',
                    onSelected: (v) => setState(() => category = v),
                    itemBuilder: (_) => [
                      for (final v in ['All', ...categories])
                        PopupMenuItem(value: v, child: Text(v)),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.tune, size: 17),
                      label: Text(category == 'All' ? 'Category' : category),
                    ),
                  ),
                  const SizedBox(width: 6),
                  PopupMenuButton<String>(
                    tooltip: 'Location',
                    onSelected: (v) => setState(() => place = v),
                    itemBuilder: (_) => [
                      for (final v in {
                        'All',
                        ...all.map((r) => r['place'] as String),
                      })
                        PopupMenuItem(value: v, child: Text(v)),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.location_on_outlined, size: 17),
                      label: Text(place == 'All' ? 'Place' : place),
                    ),
                  ),
                ],
              ),
            ),
            gap,
          ],
          heading(
            '${['Latest items', 'My reports', 'My claims'][tab]}  ·  ${list.length}',
            19,
          ),
          gap,
          if (list.isEmpty)
            box(
              Text(
                tab == 0
                    ? 'No matches yet. Clear filters or report an item.'
                    : 'Nothing here yet.',
              ),
            ),
          for (final r in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => open(context, Details(id: r['id'])),
                child: box(
                  Row(
                    children: [
                      photo(r),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            badge(
                              tab == 2
                                  ? responseStatus(
                                      r,
                                      b.claims[claimId(r['id'], b.uid)]!,
                                    )
                                  : b.queue.containsKey(r['id'])
                                  ? 'Pending sync'
                                  : r['status'] == 'Open'
                                  ? r['kind']
                                  : r['status'],
                            ),
                            heading(r['title'], 17),
                            Text(r['place']),
                            Text(
                              MaterialLocalizations.of(context).formatShortDate(
                                DateTime.fromMillisecondsSinceEpoch(r['time']),
                              ),
                              style: const TextStyle(
                                color: Colors.blueGrey,
                                fontSize: 12,
                              ),
                            ),
                            if (tab == 1 && r['status'] == 'Open')
                              Text(
                                '${b.claims.values.where((c) => c['report'] == r['id'] && c['status'] == 'Waiting').length} waiting',
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.blueGrey),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class Report extends StatefulWidget {
  const Report({super.key});
  @override
  State<Report> createState() => _Report();
}

class _Report extends State<Report> {
  String kind = 'Found', category = categories.first, pic = '';
  final fields = <String, String>{};
  final form = GlobalKey<FormState>();
  bool busy = false;
  Future<void> pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (file == null) return;
      final bytes = await FlutterImageCompress.compressWithList(
        await file.readAsBytes(),
        minWidth: 720,
        minHeight: 720,
        quality: 68,
      );
      if (bytes.length > 480000) throw Exception();
      if (mounted) setState(() => pic = base64Encode(bytes));
    } catch (_) {
      if (mounted) {
        message(context, 'Cannot add this photo. Try a smaller image.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: heading('Report item')),
    body: Form(
      key: form,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Lost', label: Text('I lost it')),
                ButtonSegment(value: 'Found', label: Text('I found it')),
              ],
              selected: {kind},
              onSelectionChanged: (s) => setState(() => kind = s.first),
            ),
            gap,
            if (pic != '')
              Stack(
                children: [
                  Center(
                    child: photo({'category': category, 'photo': pic}, 160),
                  ),
                  IconButton(
                    onPressed: () => setState(() => pic = ''),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              children: [
                for (final src in ImageSource.values)
                  OutlinedButton.icon(
                    onPressed: () => pick(src),
                    icon: Icon(
                      src == ImageSource.camera
                          ? Icons.photo_camera
                          : Icons.image,
                    ),
                    label: Text(
                      src == ImageSource.camera ? 'Camera' : 'Gallery',
                    ),
                  ),
              ],
            ),
            gap,
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (c) => category = c!,
            ),
            gap,
            for (final e in {
              'title': 'Item name',
              'place': 'Campus location',
              'description': 'Description (optional)',
              'question': kind == 'Found'
                  ? 'Proof question'
                  : 'Question for the finder',
            }.entries) ...[
              TextFormField(
                decoration: InputDecoration(labelText: e.value),
                maxLength: e.key == 'description' ? 320 : 90,
                validator: (v) => e.key != 'description' && v!.trim().isEmpty
                    ? 'Required'
                    : null,
                onSaved: (v) => fields[e.key] = v!.trim(),
              ),
              gap,
            ],
            const Text(
              'Keep contact details and identifying marks private. Your account email is shared after approval.',
            ),
            gap,
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      form.currentState!.save();
                      setState(() => busy = true);
                      try {
                        await context.read<Board>().post({
                          ...fields,
                          'kind': kind,
                          'category': category,
                          'photo': pic,
                        });
                        if (context.mounted) {
                          Navigator.pop(context);
                          message(context, 'Report saved on this device.');
                        }
                      } catch (_) {
                        if (context.mounted) {
                          setState(() => busy = false);
                          message(context, 'Could not save report.');
                        }
                      }
                    },
              child: const Text('Save report'),
            ),
          ],
        ),
      ),
    ),
  );
}

class Details extends StatefulWidget {
  final String id;
  const Details({super.key, required this.id});
  @override
  State<Details> createState() => _Details();
}

class _Details extends State<Details> {
  String answer = '';
  bool busy = false;
  Future<void> run(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action().timeout(const Duration(seconds: 15));
    } catch (_) {
      if (mounted) {
        message(
          context,
          'Could not confirm. Check connectivity and refresh the item.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = context.watch<Board>(), r = b.items[widget.id];
    if (r == null) {
      return Scaffold(appBar: AppBar(), body: const Text('Item unavailable'));
    }
    final related = suggestions(r, b.items.values);
    final mine = b.uid == r['owner'],
        waiting = r['status'] == 'Open',
        own = b.claims[claimId(widget.id, b.uid)];
    return Scaffold(
      appBar: AppBar(title: heading('Item details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: GestureDetector(
              onTap: r['photo'] == ''
                  ? null
                  : () => showDialog<void>(
                      context: context,
                      builder: (ctx) => Dialog(
                        child: Stack(
                          children: [
                            InteractiveViewer(
                              maxScale: 5,
                              child: Image.memory(
                                safePhoto(r['photo']),
                                errorBuilder: (_, _, _) =>
                                    const Icon(Icons.broken_image),
                              ),
                            ),
                            IconButton.filled(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                    ),
              child: photo(r, 190),
            ),
          ),
          gap,
          badge('${r['kind']}  /  ${r['category']}  /  ${r['status']}'),
          heading(r['title'], 28),
          Text(
            "${r['place']}  •  ${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(r['time']))}",
          ),
          gap,
          Text(r['description']),
          gap,
          box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                badge('Verification question'),
                gap,
                heading(r['question'], 18),
              ],
            ),
            mint,
          ),
          gap,
          if (busy) const LinearProgressIndicator(),
          if (!mine && waiting && own == null) ...[
            TextField(
              maxLength: 300,
              maxLines: 3,
              onChanged: (v) => answer = v.trim(),
              decoration: const InputDecoration(labelText: 'Private answer'),
            ),
            const Text(
              'Only the reporter can review your answer. Approval shares both account emails.',
            ),
            gap,
            FilledButton(
              onPressed: busy
                  ? null
                  : () {
                      if (answer.isEmpty) {
                        message(context, 'Enter your answer.');
                        return;
                      }
                      run(() => b.claim(r, answer));
                    },
              child: Text(r['kind'] == 'Found' ? 'Claim item' : 'I found this'),
            ),
          ],
          if (own != null)
            box(
              Text(
                'Your response • ${!waiting && own['status'] == 'Waiting' ? 'Closed' : own['status']}\n${own['answer']}',
              ),
            ),
          if (mine) ...[
            heading('Responses', 20),
            gap,
            for (final c in b.claims.values.where(
              (c) => c['report'] == widget.id,
            ))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: box(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      badge(
                        !waiting && c['status'] == 'Waiting'
                            ? 'Closed'
                            : c['status'],
                      ),
                      gap,
                      Text(c['answer']),
                      if (waiting && c['status'] == 'Waiting')
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => run(() => b.decide(r, c, 'Rejected')),
                              child: const Text('Reject'),
                            ),
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : () => run(() => b.decide(r, c, 'Approved')),
                              child: const Text('Approve & share email'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            if (!b.claims.values.any((c) => c['report'] == widget.id))
              const Text('No responses yet.'),
          ],
          if (r['status'] == 'Matched' && (mine || r['winner'] == b.uid)) ...[
            gap,
            OutlinedButton.icon(
              icon: const Icon(Icons.mail_outline),
              label: const Text('Show contact'),
              onPressed: busy
                  ? null
                  : () => run(() async {
                      final mail = await b.contact(r);
                      if (context.mounted) {
                        await showDialog<void>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Arrange handover'),
                            content: SelectableText(
                              '$mail\n\nMeet in a public area on campus.',
                            ),
                          ),
                        );
                      }
                    }),
            ),
            if (mine)
              FilledButton(
                onPressed: busy
                    ? null
                    : () => run(() => b.decide(r, null, 'Returned')),
                child: const Text('Mark returned'),
              ),
          ],
          if (waiting && related.isNotEmpty) ...[
            gap,
            heading('Possible matches', 19),
            for (final item in related)
              ListTile(
                leading: photo(item, 44),
                title: Text(item['title']),
                subtitle: Text(item['place']),
                trailing: badge(item['kind']),
                onTap: () => open(context, Details(id: item['id'])),
              ),
          ],
        ],
      ),
    );
  }
}
