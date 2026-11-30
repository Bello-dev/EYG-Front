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

## Configuration Apple et TestFlight

Etat verifie dans les portails le 30 novembre 2026 :

- Organisation : Educate Young Girls ; Team ID : `8283YD2LB8`.
- App ID explicite enregistre : `org.educateyounggirls.omundu`, avec Push Notifications.
- Fiche App Store Connect creee : Omundu ; Apple ID : `6840818369` ; SKU : `omundu-ios`.
- Langue principale : anglais Royaume-Uni, comme la fiche Google Play.
- L'acces API App Store Connect est actif. La cle `omundu_ios` (Key ID
  `CVFDG7NUBC`, role Admin) a ete revoquee. La cle active `omundu_iosX` (Key ID
  `4X49F3439D`, role Gestionnaire d'apps) est conservee localement hors du
  depot; Apple n'autorise qu'un seul telechargement de son fichier prive.
- La cle APNs `Omundu Firebase Push` a ete creee pour le sujet
  `org.educateyounggirls.omundu`, environnement Production, puis ajoutee a la
  configuration Firebase Cloud Messaging de l'application Apple. Key ID :
  `27BPN39CA5` ; Team ID : `8283YD2LB8`. La cle privee reste hors du depot.
- Le certificat Apple Distribution et le profil App Store d'Omundu sont
  associes dans Codemagic sous la reference `omundu-app-store`. Aucun build
  signe ou envoi TestFlight n'a encore ete valide.

1. L'integration Developer Portal de Codemagic est connectee avec la cle
   `omundu_iosX`. Ne jamais partager sa cle privee par chat ni la committer.
2. Lancer le workflow manuel `ios-testflight-upload` pour signer et televerser
   le build de `org.educateyounggirls.omundu` vers App Store Connect.
3. Verifier que la capability Push Notifications de l'App ID est incluse dans
   le profil de signature et que l'entitlement APNs est present dans l'archive.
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
