import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FormulaireAjoutView extends StatefulWidget {
  final bool isArabic;
  final bool isDarkMode;
  final void Function(String nom, String debut, String fin) onSave;

  const FormulaireAjoutView({
    super.key,
    required this.isArabic,
    required this.isDarkMode,
    required this.onSave,
  });

  @override
  State<FormulaireAjoutView> createState() => _FormulaireAjoutViewState();
}

class _FormulaireAjoutViewState extends State<FormulaireAjoutView> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  TimeOfDay _heureDebut = const TimeOfDay(hour: 5, minute: 0);
  TimeOfDay _heureFin = const TimeOfDay(hour: 6, minute: 0);
  bool _erreurIntervalle = false;

  @override
  void dispose() {
    _nomController.dispose();
    super.dispose();
  }

  // --- LOGIQUE ---
  String _formatHeure(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _choisirHeure(bool estDebut) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: estDebut ? _heureDebut : _heureFin,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (estDebut) {
          _heureDebut = picked;
        } else {
          _heureFin = picked;
        }
        _erreurIntervalle = false;
      });
    }
  }

  void _soumettre() {
    if (!_formKey.currentState!.validate()) return;
    final debutMin = _heureDebut.hour * 60 + _heureDebut.minute;
    final finMin = _heureFin.hour * 60 + _heureFin.minute;
    if (finMin <= debutMin) {
      setState(() => _erreurIntervalle = true);
      return;
    }
    widget.onSave(_nomController.text.trim(), _formatHeure(_heureDebut),
        _formatHeure(_heureFin));
    Navigator.pop(context);
  }

  // --- UI ---
  @override
  Widget build(BuildContext context) {
    final dir = widget.isArabic ? TextDirection.rtl : TextDirection.ltr;
    return Directionality(
      textDirection: dir,
      child: Scaffold(
        backgroundColor: widget.isDarkMode
            ? const Color(0xFF121212)
            : const Color(0xFFF5F6F8),
        appBar: AppBar(
          backgroundColor: widget.isDarkMode
              ? const Color(0xFF1B5E20)
              : const Color(0xFF095D40),
          title: Text(widget.isArabic ? 'إضافة وقت جديد' : 'Ajouter un horaire',
              style: GoogleFonts.poppins(color: Colors.white)),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nomController,
                  decoration: InputDecoration(
                      labelText: widget.isArabic ? 'اسم الصلاة' : 'Nom'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                        child: ElevatedButton(
                            onPressed: () => _choisirHeure(true),
                            child: const Text("Début"))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: ElevatedButton(
                            onPressed: () => _choisirHeure(false),
                            child: const Text("Fin"))),
                  ],
                ),
                if (_erreurIntervalle)
                  const Text("Heure invalide",
                      style: TextStyle(color: Colors.red)),
                const SizedBox(height: 30),
                ElevatedButton(
                    onPressed: _soumettre, child: const Text("Enregistrer"))
              ],
            ),
          ),
        ),
      ),
    );
  }
}
