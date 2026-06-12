import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'task_provider.dart';
import 'firebase_options.dart'; // File ini dihasilkan oleh flutterfire configure

void main() async {
  // Pastikan binding Flutter sudah siap sebelum inisialisasi Firebase
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Meminta izin notifikasi (khususnya untuk iOS/Web, di Android 13+ juga diperlukan)
  await FirebaseMessaging.instance.requestPermission();

  runApp(
    // Membungkus aplikasi dengan Provider
    ChangeNotifierProvider(
      create: (context) => TaskProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tugas Saya',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        // Mengambil warna background dari class: bg-background (#f9f9ff)
        scaffoldBackgroundColor: const Color(0xFFF9F9FF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF416837), // primary
          primary: const Color(0xFF416837), // primary
          primaryContainer: const Color(0xFFA7D397), // primary-container (hijau pastel)
          onPrimaryContainer: const Color(0xFF365C2C),
          secondary: const Color(0xFF64568E), // secondary (ungu)
          secondaryContainer: const Color(0xFFCEBDFD), // secondary-container (ungu pastel)
          surface: const Color(0xFFF9F9FF),
          onSurface: const Color(0xFF151C27), // teks gelap
        ),
        // Konfigurasi Card bergaya Kawaii (rounded, shadow halus)
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE7EEFE), width: 1.5), // surface-container
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Memindahkan controller ke sini agar tidak ter-rebuild terus menerus
  final TextEditingController _taskController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _setupFCM();
    getToken();
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  // Konfigurasi listener FCM untuk menerima pesan saat aplikasi berada di Foreground (sedang dibuka)
  void _setupFCM() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (!mounted) return;
      if (message.notification != null) {
        // Tampilkan SnackBar saat notifikasi masuk
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${message.notification!.title}: ${message.notification!.body}'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFA7D397), // Warna primary-container
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    });
  }

  Future<void> getToken() async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      debugPrint("FCM TOKEN: $token");
    } catch (e) {
      debugPrint("GAGAL MENDAPATKAN TOKEN: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mengakses state dari TaskProvider
    final taskProvider = Provider.of<TaskProvider>(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Tugas Saya',
          style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary),
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
        actions: [
          // Tombol Hapus Semua disesuaikan dengan warna secondary (ungu)
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                foregroundColor: colorScheme.secondary,
              ),
              icon: const Icon(Icons.delete_sweep),
              label: const Text("Hapus Semua"),
              onPressed: () {
                taskProvider.clearTasks();
              },
            ),
          )
        ],
      ),
      body: taskProvider.tasks.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_done_rounded, size: 80, color: colorScheme.primaryContainer),
            const SizedBox(height: 16),
            Text(
              'Kilauan tanpa stres!',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Daftar tugas Anda benar-benar bersih.\nWaktunya istirahat!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF42493F)), // on-surface-variant
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.only(top: 16, bottom: 100), // Padding bawah untuk FAB
        itemCount: taskProvider.tasks.length,
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.primaryContainer, width: 2),
                ),
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.task_alt, color: colorScheme.primaryContainer, size: 20),
              ),
              title: Text(
                taskProvider.tasks[index],
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(Icons.more_vert, color: Color(0xFFC2C9BB)), // outline-variant
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        onPressed: () {
          // Dialog untuk menambahkan tugas baru
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: colorScheme.surface,
              title: const Text('Tugas Baru', style: TextStyle(fontWeight: FontWeight.bold)),
              content: TextField(
                controller: _taskController,
                decoration: InputDecoration(
                  hintText: 'Apa yang ingin kamu capai?',
                  filled: true,
                  fillColor: const Color(0xFFF0F3FF), // surface-container-low
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                autofocus: true,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  onPressed: () {
                    if (_taskController.text.trim().isNotEmpty) {
                      taskProvider.addTask(_taskController.text.trim());
                      _taskController.clear(); // Bersihkan text field setelah ditambah
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            ),
          );
        },
        child: const Icon(Icons.add, size: 32),
      ),
    );
  }
}