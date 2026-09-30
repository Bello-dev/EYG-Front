# Publication Google Play - Omundu

## Identite de l'application

- Nom public : Omundu
- Organisation : Educate Young Girls
- Package Android definitif : `org.educateyounggirls.omundu`
- Categorie recommandee : Education
- Langue principale recommandee : anglais, avec fiche francaise localisee
- URL de confidentialite : `https://backend.educateyounggirls.org/privacy/`
- URL des conditions : `https://backend.educateyounggirls.org/terms/`
- URL de suppression : `https://backend.educateyounggirls.org/account-deletion/`
- Contact public : `info@educateyounggirls.org`

## Etat technique

- L'application cible Android API 36.
- La signature release et Firebase utilisent le package Omundu.
- La suppression de compte est accessible dans Parametres et sur une page web publique.
- La suppression exige un OTP et efface le compte, les donnees applicatives directement liees, les certificats personnels et les photos de profil stockees dans R2.
- Le compte de revue Play doit etre cree avant activation de l'acces temporaire.
- L'icone Play Store et le visuel principal sont disponibles dans
  `docs/google_play/assets/`.

## Actions avant le premier AAB

1. Deployer le backend contenant les routes legales et la suppression de compte.
2. Tester la suppression avec un compte jetable, sur mobile puis depuis la page publique.
3. Faire relire la politique de confidentialite par la responsable legale d'Educate Young Girls.
4. Creer un compte apprenant reserve a Google Play Review et completer son profil.
5. Activer l'OTP de revue uniquement pour ce compte avec une date d'expiration inferieure a 45 jours.
6. Completer les declarations Data Safety a partir de `DATA_SAFETY.md`.
7. Produire les captures finales sur la version release exacte.
8. Incrementer `version` dans `pubspec.yaml`, puis generer le fichier AAB signe.
9. Televerser d'abord sur le canal de test interne.
10. Corriger tous les blocages du rapport de pre-lancement avant le test ferme ou la production.

## Validation indispensable

- Connexion OTP normale et compte de revue.
- Suppression depuis l'application.
- Suppression depuis la page publique.
- Absence de reconnexion apres suppression.
- Suppression des fichiers R2 et des donnees locales hors ligne.
- Permissions de localisation et notifications demandees au moment utile.
- Lecture video, audio et PDF sur un appareil fourni par Play Test Lab.
- Notifications FCM sur le build distribue par Google Play.
- Compatibilite 16 KB et absence de bibliotheque native rejetee par Play Console.

Cette checklist technique ne remplace pas une validation juridique de la politique de confidentialite ni des procedures de protection des mineures.
