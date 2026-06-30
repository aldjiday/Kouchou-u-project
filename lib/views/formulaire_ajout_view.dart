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
    widget.onSave(
      _nomController.text.trim(),
      _formatHeure(_heureDebut),
      _formatHeure(_heureFin),
    );
    Navigator.pop(context);
  }

  // ── Traductions ────────────────────────────────────────────────────────────
  String get _t_titre =>
      widget.isArabic ? 'إضافة توقيت جديد' : 'Ajouter un horaire';
  String get _t_nom => widget.isArabic ? 'اسم الصلاة' : 'Nom de la prière';
  String get _t_nom_hint =>
      widget.isArabic ? 'مثال: الظهر، العصر...' : 'Ex: Dhor, Asr...';
  String get _t_debut => widget.isArabic ? 'وقت البداية' : 'Heure de début';
  String get _t_fin => widget.isArabic ? 'وقت النهاية' : 'Heure de fin';
  String get _t_appuyer =>
      widget.isArabic ? 'اضغط للتغيير' : 'Appuyer pour changer';
  String get _t_enregistrer => widget.isArabic ? 'حفظ' : 'Enregistrer';
  String get _t_annuler => widget.isArabic ? 'إلغاء' : 'Annuler';
  String get _t_requis =>
      widget.isArabic ? 'هذا الحقل مطلوب' : 'Ce champ est requis';
  String get _t_heure_invalide => widget.isArabic
      ? 'يجب أن يكون وقت النهاية بعد وقت البداية'
      : "L'heure de fin doit être après l'heure de début";

  // ── Couleurs ───────────────────────────────────────────────────────────────
  Color get _bgColor =>
      widget.isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F6F8);
  Color get _cardColor =>
      widget.isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
  Color get _textPrimary => widget.isDarkMode ? Colors.white : Colors.black87;
  Color get _textSecondary =>
      widget.isDarkMode ? Colors.grey.shade400 : Colors.grey.shade700;
  Color get _appBarColor =>
      widget.isDarkMode ? const Color(0xFF1B5E20) : const Color(0xFF095D40);

  @override
  Widget build(BuildContext context) {
    final dir = widget.isArabic ? TextDirection.rtl : TextDirection.ltr;
    final size = MediaQuery.of(context).size;

    return Directionality(
      textDirection: dir,
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _appBarColor,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text(
            _t_titre,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: size.width < 360 ? 16 : 18,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(size.width * 0.05),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: size.height * 0.02),

                  // ── Card formulaire ──────────────────────────────────────
                  Container(
                    padding: EdgeInsets.all(size.width * 0.05),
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
                            hintText: _t_nom_hint,
                            hintStyle: TextStyle(color: _textSecondary),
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
                              ? _t_requis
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
                                size: size,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildSelectorHeure(
                                label: _t_fin,
                                heure: _heureFin,
                                onTap: () => _choisirHeure(false),
                                size: size,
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
                                  _t_heure_invalide,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // ── Aperçu durée ──────────────────────────────────
                        _buildApercuDuree(),
                      ],
                    ),
                  ),

                  SizedBox(height: size.height * 0.03),

                  // ── Boutons ───────────────────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                                vertical: size.height * 0.018),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            side: const BorderSide(color: Color(0xFF095D40)),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            _t_annuler,
                            style: const TextStyle(
                              color: Color(0xFF095D40),
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF095D40),
                            padding: EdgeInsets.symmetric(
                                vertical: size.height * 0.018),
                            elevation: 8,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _soumettre,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.save, color: Colors.white),
                              const SizedBox(width: 8),
                              Text(
                                _t_enregistrer,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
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

  Widget _buildSelectorHeure({
    required String label,
    required TimeOfDay heure,
    required VoidCallback onTap,
    required Size size,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(size.width * 0.03),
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
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _formatHeure(heure),
              style: GoogleFonts.poppins(
                color: const Color(0xFF095D40),
                fontSize: size.width < 360 ? 20 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              _t_appuyer,
              style: TextStyle(color: _textSecondary, fontSize: 9),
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
