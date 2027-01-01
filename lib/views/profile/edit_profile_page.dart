import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/file_service.dart';
import '../../utils/constants.dart';
import '../../widgets/common.dart';
import '../../utils/i18n.dart';

/// Modification du profil, et formulaire d'adhésion si [applying] est vrai.
class EditProfilePage extends StatefulWidget {
  final Member member;
  final bool applying;
  const EditProfilePage({
    super.key,
    required this.member,
    this.applying = false,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.member.name);
  late final _phone = TextEditingController(text: widget.member.phone);
  late final _address = TextEditingController(text: widget.member.address);
  late final Set<String> _genres = widget.member.favoriteGenres.toSet();
  PickedFile? _proof;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickProof() async {
    final files = context.read<FileService>();
    await runAction(context, () async {
      final file = await files.pick(LibraryConfig.documentExtensions);
      if (file != null && mounted) setState(() => _proof = file);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final files = context.read<FileService>();
    final uid = widget.member.id;
    setState(() => _saving = true);
    final ok = await runAction(
      context,
      () async {
        if (!widget.applying) {
          await auth.updateProfile(
            uid,
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            favoriteGenres: _genres.toList(),
          );
          return;
        }
        final proof = _proof;
        var proofUrl = '';
        if (proof != null) {
          final (url, _) = await files.upload(proof, 'justificatifs/$uid');
          proofUrl = url;
        }
        await auth.applyForMembership(
          uid,
          phone: _phone.text.trim(),
          address: _address.text.trim(),
          favoriteGenres: _genres.toList(),
          proofUrl: proofUrl,
        );
      },
      success:
          widget.applying ? tr('Demande envoyée !') : tr('Profil mis à jour.'),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final applying = widget.applying;
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(
        title: Text(applying ? tr('Demande d’adhésion') : tr('Mon profil')),
      ),
      body: Form(
        key: _formKey,
        child: CenteredList(
          children: [
            if (!applying) ...[
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: tr('Nom et prénom')),
                validator: requiredField,
              ),
              gap,
            ],
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: tr('Téléphone')),
              validator: applying ? requiredField : null,
            ),
            if (applying) ...[
              gap,
              TextFormField(
                controller: _address,
                maxLines: 2,
                decoration: InputDecoration(labelText: tr('Adresse')),
                validator: requiredField,
              ),
              gap,
              OutlinedButton.icon(
                onPressed: _pickProof,
                icon: const Icon(Icons.attach_file_rounded),
                label: Text(
                  _proof?.name ?? tr('Joindre un justificatif (facultatif)'),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  tr('PDF, JPG ou PNG, 5 Mo maximum.'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
            SectionTitle(tr('Mes genres favoris')),
            GenrePicker(
              genres: bookCategories,
              selected: _genres,
              onChanged: (genre, selected) => setState(
                () => selected ? _genres.add(genre) : _genres.remove(genre),
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(
                _saving
                    ? tr('Envoi…')
                    : applying
                        ? tr('Envoyer ma demande')
                        : tr('Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
