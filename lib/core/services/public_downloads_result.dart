/// Résultat d’un téléchargement enregistré pour l’utilisateur.
class SavedDownload {
  const SavedDownload({required this.location, required this.opened});

  /// Où trouver le fichier, lisible par l’utilisateur (ex. `Téléchargements/Omundu/x.pdf`).
  final String location;

  /// `true` quand une application a été lancée pour ouvrir le fichier.
  final bool opened;
}
