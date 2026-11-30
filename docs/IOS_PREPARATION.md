# Preparation iOS Omundu

## Etat local

Les corrections sont dans le code, sans archive iOS ni deploiement. Les tests
Dart avec canaux natifs simules ne valident pas le Swift ou les services Apple.
Une compilation Xcode et un essai sur un vrai iPhone restent indispensables.

L'hote macOS pour la premiere compilation sera Codemagic. Voir
[CODEMAGIC_IOS.md](CODEMAGIC_IOS.md) pour les workflows manuels et leur configuration.

- Bundle ID : `org.educateyounggirls.omundu`.
- Minimum : iOS 15 pour les versions Firebase actuellement installees.
- Cycle de vie UIScene, plugins et canaux enregistres dans le moteur implicite.
- Keychain configure pour les sessions ; aucune cle Apple privee dans le depot.
- Apercu PDF Quick Look et export par le selecteur Fichiers (pas un faux dossier
  public Android). Annuler le selecteur ne signifie pas que le fichier est sauve.
- Rappels locaux Darwin et attente bornee du jeton APNs avant FCM.
- Synchronisation au retour dans l'application et du reseau. La tache iOS
  d'arriere-plan est opportuniste : aucune garantie d'execution toutes les 15 min.
- L'ecran d'examen est masque pour l'enregistrement et l'apercu du multitache.
  iOS ne fournit pas d'API publique pour interdire toutes les captures fixes.

## Configuration Firebase integree

- L'application Apple a ete enregistree dans `mentorher-eyg` avec le Bundle ID
  `org.educateyounggirls.omundu`.
- Le vrai `GoogleService-Info.plist` fourni est ajoute aux ressources Runner.
- Les options Dart iOS et les metadonnees FlutterFire correspondent au plist.
  La configuration Android est conservee, sans activer Analytics ni AdMob.
- Ne pas ajouter une seconde dependance Firebase native depuis l'assistant
  Swift de la console : les plugins Flutter gerent deja le SDK iOS.

## Configuration Apple restante

Etat verifie dans les portails le 30 novembre 2026 :

- Organisation : Educate Young Girls ; Team ID : `8283YD2LB8`.
- App ID explicite enregistre : `org.educateyounggirls.omundu`, avec Push Notifications.
- Fiche App Store Connect creee : Omundu ; Apple ID : `6840818369` ; SKU : `omundu-ios`.
- Langue principale : anglais Royaume-Uni, comme la fiche Google Play.
- Le profil connecte est Admin. L'acces API App Store Connect n'est pas encore
  autorise : Apple demande une intervention du titulaire du compte pour l'activer.
  Aucune cle API, cle APNs, signature ou livraison TestFlight n'est creee par
  la creation de la fiche.

1. Selectionner la vraie equipe Apple dans Xcode et la signature appropriee.
2. Activer Push Notifications pour l'App ID et le target Runner. Ajouter
   l'entitlement APNs correspondant au profil, sans inventer de valeur locale.
3. Charger la cle APNs `.p8`, son Key ID et le Team ID dans Firebase. Ne jamais
   committer cette cle. Verifier les notifications en developpement et TestFlight.
4. Finaliser Crashlytics dans Xcode, notamment l'envoi des symboles dSYM.
   `uploadDebugSymbols` reste desactive tant que cette etape n'est pas configuree.
5. Fournir l'ID de la fiche App Store Connect avec
   `--dart-define=IOS_APP_STORE_ID=6840818369`. Sans ID, aucun controle de mise a jour
   Apple n'est lance. Les versions Android du backend ne sont pas utilisees sur
   iPhone. La recherche Apple concerne seulement les versions publiques, pas
   les builds TestFlight, et depend de leur disponibilite dans le storefront.

## Sur le Mac, apres accord pour compiler

Utiliser la meme version stable de Flutter que l'environnement local et une
version de Xcode/SDK admise par Apple au moment de la soumission. Installer
CocoaPods pour les plugins sans support SwiftPM. Flutter migre l'integration
SwiftPM au premier lancement ; le Podfile fournit le repli necessaire.

Verifier `flutter doctor -v`, puis resoudre les dependances depuis le dossier
du projet avec `flutter pub get` et, si necessaire, `cd ios && pod install`.
Ouvrir `Runner.xcworkspace` et controler les profils avant l'archive/TestFlight.
Verifier le manifeste de confidentialite agrege des SDK et les declarations
App Privacy reelles : le manifeste du Runner ne remplace pas ces declarations.

## Matrice de validation reelle

- Installation neuve, demarrage sans Firebase configure, puis avec Firebase.
- OTP, completion du profil, photos HEIC/JPEG et acces limite a la phototheque.
- Persistance de session, Face ID, refus de biometrie et actions sensibles PIN.
- Push autorise/refuse, premier jeton APNs, premier plan, arriere-plan,
  lancement depuis une notification et changement de compte.
- Videos/audio en ligne et hors ligne, regles de progression mobile conservees.
- Gros medias : mesurer les pics memoire du cache chiffre/dechiffre existant,
  l'espace disque et l'exclusion des fichiers retelechargeables de la sauvegarde
  iCloud. Ce chantier ne refond pas le format de chiffrement des medias.
- Quiz, examen, certificat : apercu PDF, export Fichiers, annulation et partage.
- Rapport hors connexion puis reprise au retour reseau/application.
- Petit iPhone, texte agrandi, clavier, encoches et iPad si distribue.
- Suppression du compte, politique publique et compte de demonstration Apple.
