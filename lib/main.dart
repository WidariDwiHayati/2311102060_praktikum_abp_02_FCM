// Mengimpor material UI bawaan dari Flutter untuk merancang antarmuka
import 'package:flutter/material.dart';
// Mengimpor package provider untuk manajemen state (mengelola data daftar tugas secara reaktif)
import 'package:provider/provider.dart';
// Mengimpor core Firebase untuk inisialisasi layanan Firebase
import 'package:firebase_core/firebase_core.dart';
// Mengimpor package Firebase Messaging untuk menangani fitur Push Notification (FCM)
import 'package:firebase_messaging/firebase_messaging.dart';

// Mengimpor file task_provider.dart yang berisi kelas logika penyimpanan tugas
import 'task_provider.dart';
// Mengimpor file konfigurasi Firebase yang dihasilkan secara otomatis oleh FlutterFire CLI
import 'firebase_options.dart'; // File ini dihasilkan oleh flutterfire configure

// Fungsi utama aplikasi yang dijalankan pertama kali. Menggunakan async karena ada operasi yang butuh waktu (await)
void main() async {
  // Memastikan semua widget dan binding dasar Flutter sudah siap sebelum menjalankan inisialisasi eksternal
  WidgetsFlutterBinding.ensureInitialized();
  
  // Memulai dan menginisialisasi layanan Firebase ke dalam aplikasi
  await Firebase.initializeApp(
    // Menggunakan opsi konfigurasi default sesuai dengan platform (Android/iOS) yang sedang berjalan
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Meminta izin dari pengguna untuk menampilkan notifikasi (wajib untuk iOS, Web, dan Android 13+)
  await FirebaseMessaging.instance.requestPermission();

  // Menjalankan aplikasi utama
  runApp(
    // Membungkus aplikasi dengan ChangeNotifierProvider agar data (state) dapat diakses di seluruh turunan widget
    ChangeNotifierProvider(
      // Membuat instance dari TaskProvider yang akan memegang data daftar tugas
      create: (context) => TaskProvider(),
      // Menetapkan MyApp sebagai root widget (anak utama) dari Provider ini
      child: const MyApp(),
    ),
  );
}

// Kelas MyApp sebagai pondasi widget aplikasi, bersifat Stateless karena ia tidak menyimpan state lokal yang berubah-ubah
class MyApp extends StatelessWidget {
  // Konstruktor const untuk MyApp dengan key bawaan
  const MyApp({super.key});

  // Method build untuk membangun struktur tampilan antarmuka
  @override
  Widget build(BuildContext context) {
    // Mengembalikan MaterialApp yang menyediakan struktur standar Material Design
    return MaterialApp(
      // Menetapkan judul aplikasi (terlihat di layar recent apps/task manager OS)
      title: 'Tugas Saya',
      // Menyembunyikan banner pita "DEBUG" merah di pojok kanan atas layar
      debugShowCheckedModeBanner: false,
      // Mengatur tema keseluruhan aplikasi
      theme: ThemeData(
        // Mengaktifkan panduan desain Material 3 yang lebih modern
        useMaterial3: true,
        // Mengatur warna latar belakang halaman utama menggunakan kode Hex (#F9F9FF)
        scaffoldBackgroundColor: const Color(0xFFF9F9FF),
        // Mengatur skema warna (colorScheme) yang akan diwariskan ke berbagai komponen UI
        colorScheme: ColorScheme.fromSeed(
          // Menentukan warna dasar (seed) untuk di-generate menjadi palet harmonis
          seedColor: const Color(0xFF416837), // primary
          // Menetapkan warna utama (primary)
          primary: const Color(0xFF416837), // primary
          // Menetapkan warna kontainer utama (biasanya untuk latar tombol besar atau aksen)
          primaryContainer: const Color(0xFFA7D397), // primary-container (hijau pastel)
          // Menetapkan warna teks/ikon yang berada tepat di atas warna primaryContainer
          onPrimaryContainer: const Color(0xFF365C2C),
          // Menetapkan warna sekunder
          secondary: const Color(0xFF64568E), // secondary (ungu)
          // Menetapkan warna kontainer pendukung/sekunder
          secondaryContainer: const Color(0xFFCEBDFD), // secondary-container (ungu pastel)
          // Menetapkan warna permukaan (seperti latar Card, Dialog, atau AppBar)
          surface: const Color(0xFFF9F9FF),
          // Menetapkan warna teks utama yang berada di atas warna surface
          onSurface: const Color(0xFF151C27), // teks gelap
        ),
        // Mengatur tema khusus secara global untuk widget Card
        cardTheme: CardThemeData(
          // Menghilangkan bayangan (shadow) bawaan Card agar terlihat rata
          elevation: 0,
          // Menetapkan warna latar Card menjadi putih
          color: Colors.white,
          // Mengatur bentuk sisi tepi Card
          shape: RoundedRectangleBorder(
            // Membuat sudut-sudut Card melengkung (membulat) dengan radius 16
            borderRadius: BorderRadius.circular(16),
            // Menambahkan garis tepi (border) tipis di sekeliling Card
            side: const BorderSide(color: Color(0xFFE7EEFE), width: 1.5), // surface-container
          ),
        ),
      ),
      // Menetapkan HomeScreen sebagai halaman yang pertama kali ditampilkan saat aplikasi dibuka
      home: const HomeScreen(),
    );
  }
}

// Kelas HomeScreen, bersifat Stateful karena halamannya butuh merespons siklus hidup (seperti mendengarkan notifikasi masuk)
class HomeScreen extends StatefulWidget {
  // Konstruktor const untuk HomeScreen
  const HomeScreen({super.key});

  // Membuat state yang akan mengelola kondisi layar HomeScreen
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// Kelas State (_HomeScreenState) yang berisi logika operasi dan tampilan untuk HomeScreen
class _HomeScreenState extends State<HomeScreen> {
  // Membuat controller untuk menangkap dan mengontrol teks yang diketik pengguna di dalam TextField
  // Dideklarasikan di sini agar tidak terus-terusan dibuat ulang saat layar di-rebuild
  final TextEditingController _taskController = TextEditingController();

  // Method initState dipanggil otomatis sekali saja saat widget pertama kali diload ke memori
  @override
  void initState() {
    // Memanggil fungsi initState dari kelas induk (State)
    super.initState();
    // Memanggil fungsi untuk mengonfigurasi pendengar (listener) notifikasi FCM
    _setupFCM();
    // Memanggil fungsi untuk mendapatkan token unik identitas perangkat
    getToken();
  }

  // Method dispose dipanggil otomatis saat widget ini dihancurkan/ditutup secara permanen
  @override
  void dispose() {
    // Membersihkan memori controller teks agar tidak terjadi memory leak (kebocoran memori)
    _taskController.dispose();
    // Memanggil fungsi dispose dari kelas induk
    super.dispose();
  }

  // Fungsi untuk mengatur listener notifikasi FCM saat aplikasi sedang terbuka di layar (Foreground)
  void _setupFCM() {
    // Mendengarkan secara terus-menerus stream pesan yang masuk dari Firebase
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      // Pengecekan keamanan: Jika layar ini sudah ditutup saat pesan masuk, hentikan proses (mencegah error)
      if (!mounted) return;
      // Mengecek apakah payload pesan tersebut memiliki data 'notification' (terdiri dari judul dan isi pesan)
      if (message.notification != null) {
        // Jika ada, panggil pembuat pop-up notifikasi bawah (SnackBar) menggunakan konteks saat ini
        ScaffoldMessenger.of(context).showSnackBar(
          // Membangun isi SnackBar
          SnackBar(
            // Menggabungkan judul notifikasi dan body pesan sebagai teks
            content: Text('${message.notification!.title}: ${message.notification!.body}'),
            // Membuat tipe SnackBar ini mengambang di atas elemen bawah layar (tidak nempel penuh)
            behavior: SnackBarBehavior.floating,
            // Menetapkan warna latar SnackBar menggunakan warna primaryContainer
            backgroundColor: const Color(0xFFA7D397), // Warna primary-container
            // Membuat sudut SnackBar membulat agar sesuai dengan gaya desain aplikasi
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    });
  }

  // Fungsi asinkron untuk mengambil FCM Token pendaftaran dari Firebase
  Future<void> getToken() async {
    // Menggunakan try-catch untuk menangkap dan mengelola error jika internet mati atau layanan gagal
    try {
      // Meminta token FCM, harus menggunakan await karena menunggu balasan server
      String? token = await FirebaseMessaging.instance.getToken();
      // Menulis token tersebut ke layar terminal IDE secara aman (tidak akan muncul di mode production)
      debugPrint("FCM TOKEN: $token");
    } catch (e) {
      // Jika terjadi kesalahan, cetak alasan errornya ke layar console
      debugPrint("GAGAL MENDAPATKAN TOKEN: $e");
    }
  }

  // Method build untuk membangun struktur antarmuka halaman ini
  @override
  Widget build(BuildContext context) {
    // Menghubungkan variabel taskProvider dengan data TaskProvider. Akan otomatis merender ulang layar jika data berubah
    final taskProvider = Provider.of<TaskProvider>(context);
    // Mengambil palet skema warna dari ThemeData yang sudah dikonfigurasi di MyApp
    final colorScheme = Theme.of(context).colorScheme;

    // Mengembalikan Scaffold sebagai penyedia struktur standar layar (AppBar, Body, FAB)
    return Scaffold(
      // Membangun bilah navigasi atas (AppBar)
      appBar: AppBar(
        // Menentukan judul di dalam AppBar
        title: Text(
          // Teks judul aplikasi
          'Tugas Saya',
          // Menyesuaikan gaya teks judul: menebalkan (bold) dan mewarnainya dengan warna primary
          style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary),
        ),
        // Mengatur warna bilah atas sesuai warna surface (f9f9ff)
        backgroundColor: colorScheme.surface,
        // Menghilangkan efek bayangan di bawah AppBar
        elevation: 0,
        // Daftar widget aksi di sebelah kanan AppBar
        actions: [
          // Membungkus tombol dengan Padding agar tidak menempel terlalu rapat ke pinggir layar
          Padding(
            // Memberikan jarak 8 piksel di sebelah kanan
            padding: const EdgeInsets.only(right: 8.0),
            // Membuat tombol "Hapus Semua" berbentuk teks dengan ikon di sebelahnya
            child: TextButton.icon(
              // Memberikan gaya visual pada tombol
              style: TextButton.styleFrom(
                // Menetapkan latar tombol memakai warna sekunder tapi dengan tingkat transparansi (alpha) 50%
                backgroundColor: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                // Menetapkan warna elemen di dalam tombol (teks dan ikon) dengan warna sekunder padat
                foregroundColor: colorScheme.secondary,
              ),
              // Menetapkan ikon bergambar sapu tangan
              icon: const Icon(Icons.delete_sweep),
              // Menetapkan teks untuk tombol
              label: const Text("Hapus Semua"),
              // Blok perintah yang dieksekusi saat tombol diklik
              onPressed: () {
                // Memanggil fungsi clearTasks() di provider yang akan menghapus semua list item
                taskProvider.clearTasks();
              },
            ),
          )
        ],
      ),
      // Menentukan konten utama (body) di tengah layar. Memeriksa apakah daftar tugas sedang kosong
      body: taskProvider.tasks.isEmpty
          // JIKA KOSONG: Tampilkan pesan "Empty State" menggunakan blok Center
          ? Center(
              // Menyusun ikon dan tulisan motivasi secara vertikal
              child: Column(
                // Memposisikan susunan kolom ini tepat di bagian tengah layar
                mainAxisAlignment: MainAxisAlignment.center,
                // Daftar elemen di dalam kolom
                children: [
                  // Menampilkan ikon centang awan dengan ukuran besar (80)
                  Icon(Icons.cloud_done_rounded, size: 80, color: colorScheme.primaryContainer),
                  // Memberi ruang pemisah vertikal setinggi 16 piksel
                  const SizedBox(height: 16),
                  // Menampilkan judul pesan kosong
                  Text(
                    'Kilauan tanpa stres!',
                    // Mengatur gaya teks judul pesan kosong
                    style: TextStyle(
                        // Mengatur ukuran teks menjadi 24
                        fontSize: 24,
                        // Menebalkan teks
                        fontWeight: FontWeight.bold,
                        // Menyesuaikan warna dengan warna primary
                        color: colorScheme.primary
                    ),
                  ),
                  // Memberi pemisah 8 piksel
                  const SizedBox(height: 8),
                  // Menampilkan pesan tambahan untuk istirahat
                  const Text(
                    // \n berfungsi untuk ganti baris
                    'Daftar tugas Anda benar-benar bersih.\nWaktunya istirahat!',
                    // Menyatukan perataan teks ke titik tengah
                    textAlign: TextAlign.center,
                    // Mengubah warna teks menjadi abu-abu pudar
                    style: TextStyle(color: Color(0xFF42493F)), // on-surface-variant
                  ),
                ],
              ),
            )
          // JIKA ADA TUGAS: Buat daftar list yang bisa di-scroll menggunakan ListView.builder
          : ListView.builder(
              // Memberikan ruang 16 di bagian atas, dan 100 di bawah agar item terbawah tidak tertutup FAB
              padding: const EdgeInsets.only(top: 16, bottom: 100), // Padding bawah untuk FAB
              // Memberitahu ListView seberapa banyak item yang harus di-generate sesuai jumlah data provider
              itemCount: taskProvider.tasks.length,
              // Membangun tampilan berulang-ulang untuk setiap item (baris tugas)
              itemBuilder: (context, index) {
                // Mengembalikan Card untuk membungkus list tiap tugas agar terlihat mengotak putih
                return Card(
                  // Menetapkan jarak margin antar Card
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  // Menggunakan ListTile untuk menyusun ikon bagian kiri, tengah, dan kanan dengan mudah
                  child: ListTile(
                    // Menambahkan kelegaan di dalam pinggiran ListTile
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    // Komponen pemula (leading) di ujung kiri, yaitu ikon lingkaran centang
                    leading: Container(
                      // Menghias pinggiran ikon
                      decoration: BoxDecoration(
                        // Mengubah kotak menjadi lingkaran sempurna
                        shape: BoxShape.circle,
                        // Memberikan batas lingkaran (garis pinggir) setebal 2 piksel
                        border: Border.all(color: colorScheme.primaryContainer, width: 2),
                      ),
                      // Memberikan jarak (napas) di dalam lingkaran
                      padding: const EdgeInsets.all(4),
                      // Menempatkan ikon centang di tengah lingkaran tersebut
                      child: Icon(Icons.task_alt, color: colorScheme.primaryContainer, size: 20),
                    ),
                    // Menampilkan judul (isi teks tugas itu sendiri)
                    title: Text(
                      // Membaca item spesifik di index tersebut dari list tasks
                      taskProvider.tasks[index],
                      // Menebalkan font-nya menjadi semi-bold
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    // Komponen akhir (trailing) di kanan, menampilkan titik tiga sebagai dekorasi
                    trailing: const Icon(Icons.more_vert, color: Color(0xFFC2C9BB)), // outline-variant
                  ),
                );
              },
            ),
      // Membuat tombol aksi yang melayang di pojok kanan bawah (Floating Action Button)
      floatingActionButton: FloatingActionButton(
        // Menetapkan warna latar belakang tombol melayang ini
        backgroundColor: colorScheme.primaryContainer,
        // Menetapkan warna ikon tambah di dalamnya menjadi putih
        foregroundColor: Colors.white,
        // Memberikan nilai bayangan tombol melayang ini sekuat 4 poin
        elevation: 4,
        // Memastikan pinggirannya berbentuk bulat sempurna (circle)
        shape: const CircleBorder(),
        // Aksi ketika tombol FAB tambah ditekan
        onPressed: () {
          // Menjalankan fungsi showDialog bawaan Flutter untuk menampilkan jendela pop-up di tengah
          showDialog(
            // Meloloskan context screen saat ini ke dialog
            context: context,
            // Membangun isi desain pop-up dialog-nya (AlertDialog)
            builder: (context) => AlertDialog(
              // Menetapkan warna latar belakang pop-up dengan warna surface
              backgroundColor: colorScheme.surface,
              // Menetapkan judul pop-up (Tugas Baru)
              title: const Text('Tugas Baru', style: TextStyle(fontWeight: FontWeight.bold)),
              // Konten pop-up, berisi isian input teks dari pengguna
              content: TextField(
                // Menugaskan controller agar bisa menangkap apa yang diketik
                controller: _taskController,
                // Mengatur rupa dan isian dari kotak teks
                decoration: InputDecoration(
                  // Menuliskan instruksi penolong (placeholder) samar-samar
                  hintText: 'Apa yang ingin kamu capai?',
                  // Mengaktifkan latar warna yang diisi
                  filled: true,
                  // Menetapkan warna background dari kotak isian teks (biru pastel muda)
                  fillColor: const Color(0xFFF0F3FF), // surface-container-low
                  // Mengonfigurasi pinggiran border dari kolom teks isian tersebut
                  border: OutlineInputBorder(
                    // Membuat sudutnya menjadi bulat lengkung 12 poin
                    borderRadius: BorderRadius.circular(12),
                    // Menghilangkan garis pembatas karena kita menggunakan gaya warna latar terisi penuh
                    borderSide: BorderSide.none,
                  ),
                ),
                // Ketika pop-up muncul, keyboard handphone akan otomatis keluar (fokus otomatis)
                autofocus: true,
              ),
              // Tombol-tombol aksi di bawah isian text (Batal dan Simpan)
              actions: [
                // Tombol "Batal"
                TextButton(
                  // Bila diklik, akan membuang dialog ke tumpukan belakang (menutup paksa pop-up)
                  onPressed: () => Navigator.pop(context),
                  // Teks tulisan label Batal
                  child: const Text('Batal'),
                ),
                // Tombol "Simpan" memakai gaya tombol yang padat berisi
                ElevatedButton(
                  // Menghias desain warnanya
                  style: ElevatedButton.styleFrom(
                    // Warna background tombol hijau
                    backgroundColor: colorScheme.primaryContainer,
                    // Warna teks Simpan menjadi putih
                    foregroundColor: Colors.white,
                    // Menghapus bayangan tombolnya
                    elevation: 0,
                  ),
                  // Bila ditekan
                  onPressed: () {
                    // Cek kelayakan: jika tulisan dibersihkan dari spasi (trim) dan terbukti ada isinya
                    if (_taskController.text.trim().isNotEmpty) {
                      // Simpan data tersebut ke dalam TaskProvider untuk diproses (menambahkan tugas)
                      taskProvider.addTask(_taskController.text.trim());
                      // Segera hapus tulisan di kotak teks tersebut agar bersih saat ditambahkan tugas kedua nantinya
                      _taskController.clear(); // Bersihkan text field setelah ditambah
                      // Terakhir, hilangkan jendela pop-up-nya
                      Navigator.pop(context);
                    }
                  },
                  // Tulisan di dalam tombol
                  child: const Text('Simpan'),
                ),
              ],
            ),
          );
        },
        // Menetapkan desain ikon plus di tengah-tengah FAB dengan ukuran 32
        child: const Icon(Icons.add, size: 32),
      ),
    );
  }
}
