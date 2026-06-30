import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FormulaireModifView extends StatefulWidget {
  final bool isArabic;
  final bool isDarkMode;
  final String currentName;
  final String currentStartTime;
  final String currentEndTime;
  final void Function(String nom, String debut, String fin) onUpdate;

  const FormulaireModifView({
    super.key,
    required this.isArabic,
    required this.isDarkMode,
    required this.currentName,
    required this.currentStartTime,
    required this.currentEndTime,
    required this.onUpdate,
  });

  @override
  State<FormulaireModifView> createState() => _FormulaireModifViewState();
}

class _FormulaireModifViewState extends State<FormulaireModifView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomController;
  late TimeOfDay _heureDebut;
  late TimeOfDay _heureFin;
  bool _erreurIntervalle = false;

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController(text: widget.currentName);
    _heureDebut = _parseHeure(widget.currentStartTime);
    _heureFin = _parseHeure(widget.currentEndTime);
  }

  @override
  void dispose() {
    _nomController.dispose();
    super.dispose();
  }

  TimeOfDay _parseHeure(String s) {
    final parts = s.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatHeure(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  // ── Traductions ────────────────────────────────────────────────────────────
  String get _t_titre =>
      widget.isArabic ? 'تعديل التوقيت' : "Modifier l'horaire";
  String get _t_nom => widget.isArabic ? 'اسم الصلاة' : 'Nom de la prière';
  String get _t_debut => widget.isArabic ? 'وقت البداية' : 'Heure de début';
  String get _t_fin => widget.isArabic ? 'وقت النهاية' : 'Heure de fin';
  String get _t_modifier => widget.isArabic ? 'تعديل' : 'Modifier';
  String get _t_annuler => widget.isArabic ? 'إلغاء' : 'Annuler';
  String get _t_champ_requis =>
      widget.isArabic ? 'هذا الحقل مطلوب' : 'Ce champ est requis';
  String get _t_erreur_intervalle => widget.isArabic
      ? 'يجب أن يكون وقت النهاية بعد وقت البداية'
      : "L'heure de fin doit être après l'heure de début";

  // ── Couleurs (blanc/vert uniquement) ──────────────────────────────────────
  Color get _bgColor =>
      widget.isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F6F8);
  Color get _cardColor =>
      widget.isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
  Color get _textPrimary => widget.isDarkMode ? Colors.white : Colors.black87;
  Color get _textSecondary =>
      widget.isDarkMode ? Colors.grey.shade400 : Colors.grey.shade700;
  Color get _appBarColor =>
      widget.isDarkMode ? const Color(0xFF1B5E20) : const Color(0xFF095D40);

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
    widget.onUpdate(
      _nomController.text.trim(),
      _formatHeure(_heureDebut),
      _formatHeure(_heureFin),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final dir = widget.isArabic ? TextDirection.rtl : TextDirection.ltr;

    return Directionality(
      textDirection: dir,
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _appBarColor,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(
            _t_titre,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),

                  // ── Card principale ──────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(.08),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Champ nom ────────────────────────────────────
                        Text(
                          _t_nom,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nomController,
                          textDirection: dir,
                          style: TextStyle(color: _textPrimary),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.label_outline,
                              color: Color(0xFF095D40),
                            ),
                            filled: true,
                            fillColor: widget.isDarkMode
                                ? Colors.grey.shade900
                                : Colors.grey.shade50,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFF095D40),
                                width: 1.5,
                              ),
                            ),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? _t_champ_requis
                              : null,
                        ),
                        const SizedBox(height: 24),

                        // ── Sélecteurs heure ─────────────────────────────
                        Row(
                          children: [
                            Expanded(
                              child: _buildSelectorHeure(
                                label: _t_debut,
                                heure: _heureDebut,
                                onTap: () => _choisirHeure(true),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildSelectorHeure(
                                label: _t_fin,
                                heure: _heureFin,
                                onTap: () => _choisirHeure(false),
                              ),
                            ),
                          ],
                        ),

                        // ── Erreur intervalle ─────────────────────────────
                        if (_erreurIntervalle) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: Colors.red, size: 16),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _t_erreur_intervalle,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // ── Aperçu durée ─────────────────────────────────
                        _buildApercuDuree(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ── Boutons ───────────────────────────────────────────────
                  Row(
                    children: [
                      // Annuler
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            side: const BorderSide(
                              color: Color(0xFF095D40),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            _t_annuler,
                            style: const TextStyle(
                              color: Color(0xFF095D40),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Modifier
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF095D40),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 8,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _soumettre,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check, color: Colors.white),
                              const SizedBox(width: 8),
                              Text(
                                _t_modifier,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Sélecteur heure (vert uniquement) ─────────────────────────────────────
  Widget _buildSelectorHeure({
    required String label,
    required TimeOfDay heure,
    required VoidCallback onTap,
  }) {
    final size = MediaQuery.of(context).size;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF095D40).withOpacity(.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF095D40).withOpacity(.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.access_time,
                    color: Color(0xFF095D40), size: 16),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _formatHeure(heure),
              style: GoogleFonts.poppins(
                color: const Color(0xFF095D40),
                fontSize: size.width < 360 ? 20 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              widget.isArabic ? 'اضغط للتغيير' : 'Appuyer pour changer',
              style: TextStyle(color: _textSecondary, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApercuDuree() {
    final debutMin = _heureDebut.hour * 60 + _heureDebut.minute;
    final finMin = _heureFin.hour * 60 + _heureFin.minute;
    final dureeMin = finMin - debutMin;
    if (dureeMin <= 0) return const SizedBox.shrink();
    final h = dureeMin ~/ 60;
    final m = dureeMin % 60;
    final dureeStr = h > 0
        ? (widget.isArabic ? '$h س $m د' : '${h}h ${m}min')
        : (widget.isArabic ? '$m دقيقة' : '${m}min');
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF095D40).withOpacity(.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.timer_outlined, color: Color(0xFF095D40), size: 16),
          const SizedBox(width: 8),
          Text(
            widget.isArabic ? 'المدة : $dureeStr' : 'Durée : $dureeStr',
            style: const TextStyle(
              color: Color(0xFF095D40),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
