import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'formulaire_ajout_view.dart';
import 'formulaire_modif_view.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../main.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  static const _volumeChannel = MethodChannel('com.khouchou/volume');

  String? _etatAudioAvantSilence;
  bool _estActuellementEnSilence = false;

  bool isAppActive = true;
  bool isDarkMode = false;
  String currentLanguage = 'FR';
  Timer? _minuteTimer;

  List<Map<String, dynamic>> horaires = [];

  final Map<String, Map<String, String>> tr = {
    'FR': {
      'title_app': 'الخشوع',
      'subtitle': "Recueillement et sérénité dans les maisons d'Allah",
      'no_data': 'Aucun horaire configuré',
      'about': "À propos de l'application",
      'app_desc':
          'Une application intuitive conçue pour gérer et planifier les horaires des prières afin de préserver le calme, la dévotion et la sérénité au sein des mosquées.',
      'developed_by': 'Développé par : ',
      'contact': 'Contact développeur',
      'muted': 'Téléphone mis en silence',
      'restored': 'Son restauré',
      'activated': 'Horaire activé',
      'deactivated': 'Horaire désactivé',
      'master_on': 'Mode automatique activé',
      'master_off': 'Mode automatique désactivé',
      'mode_auto': 'Mode automatique',
    },
    'AR': {
      'title_app': 'الخشوع',
      'subtitle': 'خشوع وسكينة في بيوت الله',
      'no_data': 'لم يتم تكوين أي جدول زمنّي',
      'about': 'حول التطبيق',
      'app_desc':
          'تطبيق سهل الاستخدام مصمم لإدارة وضبط مواقيت الصلوات للحفاظ على الهدوء والسكينة والخشوع داخل المساجد.',
      'developed_by': 'تطوير : ',
      'contact': 'اتصل بالمطور',
      'muted': 'تم كتم الصوت',
      'restored': 'تمت استعادة الصوت',
      'activated': 'تم تفعيل التوقيت',
      'deactivated': 'تم إلغاء تفعيل التوقيت',
      'master_on': 'تم تفعيل الوضع التلقائي',
      'master_off': 'تم إلغاء الوضع التلقائي',
      'mode_auto': 'الوضع التلقائي',
    },
  };

  // ────────────────────────────────────────────────────────────────────────────
  // Cycle de vie
  // ────────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _chargerHoraires();
    _startService();

    // Recevoir les signaux du foreground service
    FlutterForegroundTask.addTaskDataCallback(_onTaskData);

    _minuteTimer = Timer.periodic(
      const Duration(seconds: 15),
      (timer) => _verifierEtAppliquerModeSilencieux(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _verifierEtAppliquerModeSilencieux();
    });
  }

  void _onTaskData(Object data) {
    if (data is Map && data['action'] == 'check') {
      _verifierEtAppliquerModeSilencieux();
    }
  }

  @override
  void dispose() {
    FlutterForegroundTask.removeTaskDataCallback(_onTaskData);
    _minuteTimer?.cancel();
    super.dispose();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Persistance
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> _chargerHoraires() async {
    final prefs = await SharedPreferences.getInstance();
    final String? encoded = prefs.getString('horaires');
    if (encoded != null) {
      final List<dynamic> decoded = jsonDecode(encoded);
      setState(() {
        horaires = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      });
    }
    setState(() {
      isAppActive = prefs.getBool('isAppActive') ?? true;
      isDarkMode = prefs.getBool('isDarkMode') ?? false;
      currentLanguage = prefs.getString('currentLanguage') ?? 'FR';
    });
    _verifierEtAppliquerModeSilencieux();
  }

  Future<void> _sauvegarderHoraires() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('horaires', jsonEncode(horaires));
  }

  Future<void> _sauvegarderPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isAppActive', isAppActive);
    await prefs.setBool('isDarkMode', isDarkMode);
    await prefs.setString('currentLanguage', currentLanguage);
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Service background
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> _startService() async {
    if (await FlutterForegroundTask.isRunningService) return;
    await FlutterForegroundTask.startService(
      notificationTitle: 'Khouchou',
      notificationText: 'Surveillance active des horaires',
      callback: startCallback,
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // Logique silence
  // ────────────────────────────────────────────────────────────────────────────

  Future<void> _verifierEtAppliquerModeSilencieux() async {
    bool doitEtreEnSilencieux = false;

    if (isAppActive) {
      final maintenant = DateTime.now();
      final String heureActuelleStr =
          "${maintenant.hour.toString().padLeft(2, '0')}:${maintenant.minute.toString().padLeft(2, '0')}";

      for (var horaire in horaires) {
        if (horaire["isActive"] == true) {
          String debut = _convertirEnFormat24H(horaire["start"]);
          String fin = _convertirEnFormat24H(horaire["end"]);
          if (heureActuelleStr.compareTo(debut) >= 0 &&
              heureActuelleStr.compareTo(fin) < 0) {
            doitEtreEnSilencieux = true;
            break;
          }
        }
      }
    }

    try {
      if (doitEtreEnSilencieux && !_estActuellementEnSilence) {
        final String etat = await _volumeChannel.invokeMethod('getAudioState');
        _etatAudioAvantSilence = etat;
        await _volumeChannel.invokeMethod('setSilentMode', {'silent': true});
        _estActuellementEnSilence = true;
        _afficherSnackbar(
          tr[currentLanguage]!['muted']!,
          const Color(0xFF095D40),
          Icons.volume_off,
        );
      } else if (!doitEtreEnSilencieux && _estActuellementEnSilence) {
        await _volumeChannel.invokeMethod('restoreAudioState', {
          'previousState': _etatAudioAvantSilence ?? 'normal',
        });
        _estActuellementEnSilence = false;
        _etatAudioAvantSilence = null;
        _afficherSnackbar(
          tr[currentLanguage]!['restored']!,
          Colors.blueGrey,
          Icons.volume_up,
        );
      }
    } catch (e) {
      debugPrint("Erreur volume : $e");
    }
  }

  String _convertirEnFormat24H(String heureStr) {
    heureStr = heureStr.toUpperCase().trim();
    if (!heureStr.contains("AM") && !heureStr.contains("PM")) {
      List<String> parts = heureStr.split(":");
      int h = int.parse(parts[0]);
      int m = int.parse(parts[1]);
      return "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}";
    }
    bool isPM = heureStr.contains("PM");
    String cleanHeure =
        heureStr.replaceAll("AM", "").replaceAll("PM", "").trim();
    List<String> parts = cleanHeure.split(":");
    int heure = int.parse(parts[0]);
    String minute = parts[1].padLeft(2, '0');
    if (isPM && heure != 12) heure += 12;
    if (!isPM && heure == 12) heure = 0;
    return "${heure.toString().padLeft(2, '0')}:$minute";
  }

  void _afficherSnackbar(String message, Color couleur, IconData icone) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icone, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.bold),
                textAlign:
                    currentLanguage == 'AR' ? TextAlign.right : TextAlign.left,
              ),
            ),
          ],
        ),
        backgroundColor: couleur,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // CRUD horaires
  // ────────────────────────────────────────────────────────────────────────────

  void _ajouterNouvelHoraire(String nom, String debut, String fin) {
    setState(() {
      horaires.add({
        "id": DateTime.now().millisecondsSinceEpoch.toString(),
        "title": nom,
        "start": debut,
        "end": fin,
        "isActive": true,
      });
    });
    _sauvegarderHoraires();
    _verifierEtAppliquerModeSilencieux();
  }

  void _modifierHoraireExistant(
      String id, String nouveauNom, String nouveauDebut, String nouveauFin) {
    setState(() {
      final index = horaires.indexWhere((element) => element["id"] == id);
      if (index != -1) {
        horaires[index] = {
          "id": id,
          "title": nouveauNom,
          "start": nouveauDebut,
          "end": nouveauFin,
          "isActive": horaires[index]["isActive"],
        };
      }
    });
    _sauvegarderHoraires();
    _verifierEtAppliquerModeSilencieux();
  }

  void _supprimerHoraire(int index) {
    setState(() => horaires.removeAt(index));
    _sauvegarderHoraires();
    _verifierEtAppliquerModeSilencieux();
  }

  void _toggleHoraireActivation(int index) {
    setState(() {
      horaires[index]["isActive"] = !horaires[index]["isActive"];
    });
    _sauvegarderHoraires();
    final bool actuel = horaires[index]["isActive"];
    _afficherSnackbar(
      actuel
          ? tr[currentLanguage]!['activated']!
          : tr[currentLanguage]!['deactivated']!,
      actuel ? const Color(0xFF095D40) : Colors.grey.shade700,
      actuel ? Icons.notifications_active : Icons.notifications_off,
    );
    _verifierEtAppliquerModeSilencieux();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // UI
  // ────────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final Color bgColor =
        isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F6F8);
    final Color cardColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final Color textPrimaryColor = isDarkMode ? Colors.white : Colors.black87;
    final Color textSecondaryColor =
        isDarkMode ? Colors.grey[400]! : Colors.grey[700]!;
    final Color appBarColor =
        isDarkMode ? const Color(0xFF1B5E20) : const Color(0xFF095D40);
    final TextDirection currentDirection =
        currentLanguage == 'AR' ? TextDirection.rtl : TextDirection.ltr;

    return Directionality(
      textDirection: currentDirection,
      child: Scaffold(
        backgroundColor: bgColor,

        // ── AppBar ───────────────────────────────────────────────────────────
        appBar: AppBar(
          backgroundColor: appBarColor,
          elevation: 0,
          toolbarHeight: size.height * 0.1,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.mosque,
                    color: Colors.white, size: size.width < 360 ? 28 : 34),
              ),
              const SizedBox(width: 14),
              Text(
                tr[currentLanguage]!['title_app']!,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: size.width < 360 ? 22 : 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: Icon(
                        isDarkMode
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        color: Colors.white,
                        size: size.width < 360 ? 20 : 24,
                      ),
                      onPressed: () {
                        setState(() => isDarkMode = !isDarkMode);
                        _sauvegarderPreferences();
                      },
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(left: 4, right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          currentLanguage =
                              currentLanguage == 'FR' ? 'AR' : 'FR';
                        });
                        _sauvegarderPreferences();
                      },
                      child: Text(
                        currentLanguage == 'FR' ? "العربية" : "FR",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: size.width < 360 ? 12 : 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        // ── Drawer ───────────────────────────────────────────────────────────
        drawer: Drawer(
          child: Container(
            color: cardColor,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF095D40), Color(0xFF0E7A52)],
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'images/logo.png',
                        height: 60,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.mosque,
                                color: Colors.white, size: 50),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tr[currentLanguage]!['title_app']!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.info_outline,
                              color: Color(0xFF095D40)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              tr[currentLanguage]!['about']!,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: textPrimaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Divider(color: textSecondaryColor),
                      const SizedBox(height: 5),
                      Text(
                        tr[currentLanguage]!['app_desc']!,
                        style: TextStyle(
                          fontSize: 14,
                          color: textSecondaryColor,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 30),
                      Wrap(
                        children: [
                          Text(
                            tr[currentLanguage]!['developed_by']!,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: textPrimaryColor,
                            ),
                          ),
                          const Text(
                            "Mahamat Daoud Aldjiday",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xFF095D40),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      Text(
                        tr[currentLanguage]!['contact']!,
                        style:
                            TextStyle(color: textSecondaryColor, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        "aldjiday20@gmail.com",
                        style: TextStyle(
                          color: Color(0xFF095D40),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 30),
                      Center(
                        child: Text(
                          'Version 1.0.0',
                          style: TextStyle(
                              color: textSecondaryColor, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── FAB ──────────────────────────────────────────────────────────────
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: const Color(0xFF095D40),
          elevation: 10,
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(
            currentLanguage == 'AR' ? 'إضافة' : 'Ajouter',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FormulaireAjoutView(
                isDarkMode: isDarkMode,
                isArabic: currentLanguage == 'AR',
                onSave: _ajouterNouvelHoraire,
              ),
            ),
          ),
        ),

        // ── Body ─────────────────────────────────────────────────────────────
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(size.width * 0.04),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: size.height * 0.01),

                // Sous-titre
                Text(
                  tr[currentLanguage]!['subtitle']!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: size.width < 360 ? 16 : 18,
                    color: textPrimaryColor,
                  ),
                ),
                SizedBox(height: size.height * 0.02),

                // Bandeau silence actif
                if (_estActuellementEnSilence)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF095D40).withOpacity(.12),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: const Color(0xFF095D40), width: 1),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.volume_off, color: Color(0xFF095D40)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            currentLanguage == 'FR'
                                ? 'Téléphone en silence — intervalle actif'
                                : 'الهاتف في وضع الصمت — الوقت الحالي',
                            style: const TextStyle(
                              color: Color(0xFF095D40),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Master Switch
                Container(
                  padding: EdgeInsets.all(size.width * 0.04),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.08),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Master Switch",
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: size.width < 360 ? 15 : 18,
                                color: textPrimaryColor,
                              ),
                            ),
                            Text(
                              tr[currentLanguage]!['mode_auto']!,
                              style: TextStyle(
                                  color: textSecondaryColor, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isAppActive,
                        activeColor: const Color(0xFF095D40),
                        onChanged: (value) {
                          setState(() => isAppActive = value);
                          _sauvegarderPreferences();
                          _afficherSnackbar(
                            value
                                ? tr[currentLanguage]!['master_on']!
                                : tr[currentLanguage]!['master_off']!,
                            value
                                ? const Color(0xFF095D40)
                                : Colors.grey.shade700,
                            value ? Icons.check_circle : Icons.cancel,
                          );
                          _verifierEtAppliquerModeSilencieux();
                        },
                      ),
                    ],
                  ),
                ),
                SizedBox(height: size.height * 0.02),

                // Liste des horaires
                Expanded(
                  child: horaires.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.schedule,
                                  size: 64, color: textSecondaryColor),
                              const SizedBox(height: 16),
                              Text(
                                tr[currentLanguage]!['no_data']!,
                                style: TextStyle(
                                    color: textSecondaryColor, fontSize: 16),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: horaires.length,
                          itemBuilder: (context, index) {
                            final item = horaires[index];
                            final bool isActive = item["isActive"] ?? true;
                            final maintenant = DateTime.now();
                            final heureActuelle =
                                "${maintenant.hour.toString().padLeft(2, '0')}:${maintenant.minute.toString().padLeft(2, '0')}";
                            final debut = _convertirEnFormat24H(item["start"]);
                            final fin = _convertirEnFormat24H(item["end"]);
                            final enCours = isActive &&
                                heureActuelle.compareTo(debut) >= 0 &&
                                heureActuelle.compareTo(fin) < 0;

                            return Card(
                              color: cardColor,
                              elevation: enCours ? 12 : 4,
                              margin: EdgeInsets.symmetric(
                                  vertical: size.height * 0.008),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                                side: enCours
                                    ? const BorderSide(
                                        color: Color(0xFF095D40), width: 1.5)
                                    : BorderSide.none,
                              ),
                              child: ListTile(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: size.width * 0.04,
                                  vertical: size.height * 0.008,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: enCours
                                      ? const Color(0xFF095D40)
                                      : Colors.grey.shade200,
                                  child: Icon(
                                    enCours
                                        ? Icons.volume_off
                                        : Icons.access_time,
                                    color: enCours
                                        ? Colors.white
                                        : const Color(0xFF095D40),
                                    size: 20,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item["title"]!,
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.bold,
                                          fontSize: size.width < 360 ? 15 : 18,
                                          color: textPrimaryColor,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (enCours)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF095D40),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          currentLanguage == 'FR'
                                              ? 'En cours'
                                              : 'جارٍ الآن',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                subtitle: Text(
                                  "${item["start"]} — ${item["end"]}",
                                  style: TextStyle(
                                      color: textSecondaryColor, fontSize: 13),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        isActive
                                            ? Icons.notifications_active
                                            : Icons.notifications_off,
                                        color: isActive
                                            ? Colors.green
                                            : Colors.grey,
                                        size: 22,
                                      ),
                                      onPressed: () =>
                                          _toggleHoraireActivation(index),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.orange, size: 22),
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              FormulaireModifView(
                                            isArabic: currentLanguage == 'AR',
                                            isDarkMode: isDarkMode,
                                            currentName: item["title"]!,
                                            currentStartTime: item["start"]!,
                                            currentEndTime: item["end"]!,
                                            onUpdate: (nom, deb, fin) =>
                                                _modifierHoraireExistant(
                                              item["id"]!,
                                              nom,
                                              deb,
                                              fin,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red, size: 22),
                                      onPressed: () =>
                                          _confirmerSuppression(index),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmerSuppression(int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          currentLanguage == 'FR' ? 'Supprimer ?' : 'حذف ؟',
          textAlign: currentLanguage == 'AR' ? TextAlign.right : TextAlign.left,
        ),
        content: Text(
          currentLanguage == 'FR'
              ? 'Voulez-vous supprimer cet horaire ?'
              : 'هل تريد حذف هذا التوقيت ؟',
          textAlign: currentLanguage == 'AR' ? TextAlign.right : TextAlign.left,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              currentLanguage == 'FR' ? 'Annuler' : 'إلغاء',
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              _supprimerHoraire(index);
            },
            child: Text(
              currentLanguage == 'FR' ? 'Supprimer' : 'حذف',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
