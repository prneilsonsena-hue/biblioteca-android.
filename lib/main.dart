import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const BibliotecaApp());

const ink = Color(0xFF202A36);
const accent = Color(0xFF476B58);
const paper = Color(0xFFF6F4EF);

class BibliotecaApp extends StatelessWidget {
  const BibliotecaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Biblioteca',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: paper,
        colorScheme: ColorScheme.fromSeed(seedColor: accent, surface: paper),
        appBarTheme: const AppBarTheme(backgroundColor: paper, foregroundColor: ink),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class Book {
  final String id;
  final String title;
  final String author;
  final String path;
  final int page;
  final int pages;

  const Book({
    required this.id, required this.title, required this.author,
    required this.path, this.page = 1, this.pages = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'author': author, 'path': path,
    'page': page, 'pages': pages,
  };

  factory Book.fromJson(Map<String, dynamic> j) => Book(
    id: j['id'], title: j['title'], author: j['author'],
    path: j['path'], page: j['page'] ?? 1, pages: j['pages'] ?? 0,
  );

  Book withPage(int value, int total) => Book(
    id: id, title: title, author: author, path: path, page: value, pages: total,
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  List<Book> books = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('books') ?? [];
    final loaded = raw.map((s) => Book.fromJson(jsonDecode(s))).where((b) => File(b.path).existsSync()).toList();
    if (mounted) setState(() { books = loaded; loading = false; });
  }

  Future<void> _saveBooks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('books', books.map((b) => jsonEncode(b.toJson())).toList());
  }

  Future<void> _importPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom, allowedExtensions: ['pdf'], withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.single;
    final bytes = picked.bytes;
    if (bytes == null) {
      _message('Não foi possível acessar esse arquivo. Tente selecionar novamente.');
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    final safeName = '${DateTime.now().microsecondsSinceEpoch}_${picked.name.replaceAll(RegExp(r"[^a-zA-Z0-9._-]"), "_")}';
    final destination = File('${dir.path}/$safeName');
    await destination.writeAsBytes(bytes, flush: true);
    final title = picked.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
    setState(() {
      books.insert(0, Book(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title, author: 'PDF pessoal', path: destination.path,
      ));
    });
    await _saveBooks();
    _message('PDF adicionado à sua biblioteca.');
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _openBook(Book book) async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => ReaderPage(book: book, onProgress: (page, total) async {
        final index = books.indexWhere((b) => b.id == book.id);
        if (index >= 0) {
          books[index] = books[index].withPage(page, total);
          await _saveBooks();
          if (mounted) setState(() {});
        }
      }),
    ));
    await _loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Biblioteca', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        actions: [
          IconButton(tooltip: 'Adicionar PDF', onPressed: _importPdf, icon: const Icon(Icons.add_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) :
        IndexedStack(index: tab, children: [
          _library(),
          const CatalogPage(),
        ]),
      floatingActionButton: tab == 0 ? FloatingActionButton.extended(
        onPressed: _importPdf, icon: const Icon(Icons.upload_file_rounded), label: const Text('Adicionar PDF'),
      ) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories), label: 'Minha biblioteca'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Catálogo'),
        ],
      ),
    );
  }

  Widget _library() {
    final recent = books.isNotEmpty ? books.first : null;
    return RefreshIndicator(
      onRefresh: _loadBooks,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          const Text('Seu próximo capítulo começa aqui.', style: TextStyle(fontSize: 25, height: 1.15, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 8),
          Text('${books.length} ${books.length == 1 ? "livro" : "livros"} na sua estante', style: TextStyle(color: Colors.blueGrey.shade600)),
          const SizedBox(height: 22),
          if (recent != null) ...[
            const SectionTitle('CONTINUE LENDO'),
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _openBook(recent),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  Container(width: 62, height: 84, decoration: BoxDecoration(color: const Color(0xFFD9C8A8), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.picture_as_pdf_rounded, color: ink, size: 32)),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('RETOMAR LEITURA', style: TextStyle(color: Color(0xFFB9C8BE), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 7),
                    Text(recent.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
                    const SizedBox(height: 5),
                    Text('Página ${recent.page}${recent.pages > 0 ? " de ${recent.pages}" : ""}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 10),
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
                      value: recent.pages > 0 ? (recent.page / recent.pages).clamp(0, 1) : 0.04,
                      minHeight: 5, backgroundColor: Colors.white24, color: const Color(0xFFD9C8A8),
                    )),
                  ])),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ]),
              ),
            ),
            const SizedBox(height: 26),
          ],
          SectionTitle('MINHA ESTANTE', trailing: books.isNotEmpty ? '${books.length} itens' : null),
          const SizedBox(height: 10),
          if (books.isEmpty) _emptyState() else ...books.map((b) => _bookTile(b)),
        ],
      ),
    );
  }

  Widget _emptyState() => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
    child: Column(children: [
      const Icon(Icons.menu_book_rounded, size: 48, color: accent),
      const SizedBox(height: 12),
      const Text('Sua estante está esperando por você', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text('Adicione um PDF do seu celular ou descubra obras de acesso aberto no catálogo.', textAlign: TextAlign.center, style: TextStyle(color: Colors.blueGrey.shade600, height: 1.4)),
      const SizedBox(height: 14),
      OutlinedButton.icon(onPressed: _importPdf, icon: const Icon(Icons.add), label: const Text('Importar primeiro PDF')),
    ]),
  );

  Widget _bookTile(Book b) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      leading: Container(width: 46, height: 58, decoration: BoxDecoration(color: const Color(0xFFE9E3D8), borderRadius: BorderRadius.circular(7)), child: const Icon(Icons.picture_as_pdf, color: accent)),
      title: Text(b.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('Página ${b.page}${b.pages > 0 ? " de ${b.pages}" : ""} · ${b.author}', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openBook(b),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Row(children: [
    Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: Color(0xFF66736D))),
    const Spacer(),
    if (trailing != null) Text(trailing!, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
  ]);
}

class ReaderPage extends StatefulWidget {
  final Book book;
  final Future<void> Function(int page, int total) onProgress;
  const ReaderPage({super.key, required this.book, required this.onProgress});
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  final controller = PdfViewerController();
  bool dark = false;
  bool sepia = false;
  double fontScale = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF17191C) : (sepia ? const Color(0xFFF0E5CF) : Colors.white),
      appBar: AppBar(
        backgroundColor: dark ? const Color(0xFF17191C) : paper,
        title: Text(widget.book.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => setState(() {
              if (v == 'dark') { dark = !dark; sepia = false; }
              if (v == 'sepia') { sepia = !sepia; dark = false; }
              if (v == 'normal') { dark = false; sepia = false; }
            }),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'normal', child: Text('Tema claro')),
              PopupMenuItem(value: 'sepia', child: Text('Tom sépia')),
              PopupMenuItem(value: 'dark', child: Text('Modo escuro')),
            ],
            icon: const Icon(Icons.palette_outlined),
          ),
        ],
      ),
      body: ColorFiltered(
        colorFilter: dark
          ? const ColorFilter.matrix(<double>[-1,0,0,0,255, 0,-1,0,0,255, 0,0,-1,0,255, 0,0,0,1,0])
          : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
        child: SfPdfViewer.file(
          File(widget.book.path),
          controller: controller,
          onDocumentLoaded: (details) => widget.onProgress(widget.book.page, details.document.pages.count),
          onPageChanged: (details) => widget.onProgress(details.newPageNumber, details.pageCount),
        ),
      ),
      bottomNavigationBar: Container(
        color: dark ? const Color(0xFF17191C) : paper,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
        child: Row(children: [
          const Icon(Icons.bookmark_border),
          const SizedBox(width: 8),
          Expanded(child: Text('Página ${widget.book.page}', style: TextStyle(color: dark ? Colors.white : ink))),
          IconButton(onPressed: () => controller.previousPage(), icon: const Icon(Icons.chevron_left)),
          IconButton(onPressed: () => controller.nextPage(), icon: const Icon(Icons.chevron_right)),
        ]),
      ),
    );
  }
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final search = TextEditingController();
  List<dynamic> results = [];
  bool busy = false;
  String? error;

  Future<void> _search([String? term]) async {
    final q = (term ?? search.text).trim();
    if (q.isEmpty) return;
    setState(() { busy = true; error = null; });
    try {
      final uri = Uri.https('openlibrary.org', '/search.json', {
        'q': q, 'limit': '20', 'fields': 'key,title,author_name,first_publish_year,cover_i,ia,ebook_access',
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('Catálogo indisponível no momento.');
      final data = jsonDecode(response.body);
      setState(() => results = (data['docs'] as List).where((x) => x['title'] != null).toList());
    } catch (_) {
      setState(() => error = 'Não foi possível carregar o catálogo. Verifique sua conexão e tente novamente.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _openRecord(Map book) async {
    final key = book['key']?.toString() ?? '';
    if (key.isEmpty) return;
    final url = Uri.https('openlibrary.org', key);
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() { search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
    children: [
      const Text('Descubra sua próxima leitura.', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink, height: 1.15)),
      const SizedBox(height: 8),
      Text('Pesquise obras no catálogo da Open Library. A disponibilidade e os direitos variam por título.', style: TextStyle(color: Colors.blueGrey.shade600, height: 1.4)),
      const SizedBox(height: 18),
      SearchBar(
        controller: search,
        hintText: 'Título, autor ou assunto',
        leading: const Icon(Icons.search),
        trailing: [IconButton(onPressed: busy ? null : () => _search(), icon: const Icon(Icons.arrow_forward_rounded))],
        onSubmitted: (_) => _search(),
      ),
      const SizedBox(height: 18),
      if (busy) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      if (results.isEmpty && !busy && error == null)
        Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: const Column(children: [
          Icon(Icons.travel_explore, size: 42, color: accent),
          SizedBox(height: 10),
          Text('Encontre livros para explorar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          SizedBox(height: 5),
          Text('Experimente pesquisar por “Machado de Assis”, “filosofia” ou “história”.', textAlign: TextAlign.center, style: TextStyle(color: Colors.blueGrey)),
        ])),
      ...results.map((raw) {
        final b = raw as Map;
        final authors = (b['author_name'] as List?)?.take(2).join(', ') ?? 'Autor não informado';
        final year = b['first_publish_year']?.toString() ?? '';
        final cover = b['cover_i'];
        return Card(
          margin: const EdgeInsets.only(bottom: 9),
          child: ListTile(
            contentPadding: const EdgeInsets.all(10),
            leading: SizedBox(width: 48, height: 66, child: cover != null
              ? ClipRRect(borderRadius: BorderRadius.circular(6), child: Image.network('https://covers.openlibrary.org/b/id/$cover-M.jpg', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.menu_book)))
              : const Icon(Icons.menu_book, size: 38, color: accent)),
            title: Text(b['title'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('$authors${year.isNotEmpty ? " · $year" : ""}\nVer disponibilidade e opções', maxLines: 2, overflow: TextOverflow.ellipsis),
            isThreeLine: true,
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _openRecord(b),
          ),
        );
      }),
      const SizedBox(height: 10),
      Text('Fonte do catálogo: Open Library. Este app não hospeda nem distribui cópias sem autorização; o acesso ao texto depende da licença e da disponibilidade informadas pelo provedor.', style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600, height: 1.4)),
    ],
  );
}
