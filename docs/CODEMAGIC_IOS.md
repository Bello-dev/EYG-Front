# Tests iOS avec Codemagic

## Ce qui est prepare

`codemagic.yaml` est a la racine du depot frontend. Les workflows restent
manuels, sans webhook ni build Android. Le workflow iOS de livraison signe et
televerse l'IPA vers App Store Connect. Il ne soumet pas automatiquement le
build a une revue beta externe et ne soumet rien a l'App Store. Apres traitement
par Apple, l'equipe pourra verifier le build et le distribuer aux testeurs
internes depuis TestFlight.
Flutter est fixe a 3.47.6 pour correspondre au poste local ; les dependances
restent verrouillees par `pubspec.lock`. Xcode utilise l'image maintenue `latest`
et sa version exacte est conservee dans les resultats.

Codemagic fournit un vrai hote macOS distant et son simulateur iOS : il ne
transforme pas Linux en Mac et ne remplace pas un vrai iPhone.

## Premiere configuration dans Codemagic

1. Connecter le depot GitHub `Educate-Young-Girls-Mentor-Her/MentorHer-FrontEnd`,
   pas le depot backend ni le dossier parent contenant les deux projets.
2. Les modifications iOS et ce fichier YAML doivent d'abord etre committes et
   pousses. Selectionner la branche `v2` et la configuration `codemagic.yaml`.
3. Creer le groupe de variables `omundu_ios` et y ajouter la variable protegee
   `FIREBASE_IOS_PLIST_BASE64` : contenu du vrai `GoogleService-Info.plist`
   encode en base64 sur une seule ligne. Le groupe doit etre accessible a l'app.
   Le plist est ignore par Git : le script le restaure sans afficher son contenu
   et verifie le Bundle ID et le projet. Ne pas y mettre une cle APNs `.p8` ou
   un compte de service Firebase.
4. Choisir `iOS - Tests natifs sur simulateur`. Demarrer uniquement lorsqu'on est
   pret a consommer des minutes de compilation. Aucun lancement n'est automatise.

Pour generer la valeur de la variable depuis le fichier local :

La valeur est deja preparee sur le poste actuel dans
`output/codemagic/FIREBASE_IOS_PLIST_BASE64.txt`, un fichier ignore par Git.
La commande ci-dessous permet de la regenerer si le plist change.

```sh
ruby -rbase64 -e 'puts Base64.strict_encode64(File.binread(ARGV.fetch(0)))' /home/bello-dev/Downloads/GoogleService-Info.plist
```

## Workflow de validation

- Verification de Firebase, Flutter, Xcode, CocoaPods et du lockfile.
- Analyse Dart stricte et tests unitaires/widget avec rapport JSON.
- Selection d'un iPhone disponible dans le simulateur de l'image Xcode.
- Compilation et lancement du test d'integration natif : vraie entree de l'app,
  Firebase iOS, Keychain, SQLite sur disque avec reouverture, interrogation du
  plugin biometrie et ouverture d'un PDF de test dans Quick Look.
- Captures du demarrage et du PDF, logs et rapport sous `test-results/`.

L'API pointe obligatoirement vers `http://127.0.0.1:9/api` et le test refuse de
demarrer dans une autre configuration. Il ne demande aucun OTP et ne modifie
aucun utilisateur de production. Les caches de test et la cle Keychain de test
sont distincts des donnees de compte. L'initialisation du client Firebase utilise
le vrai projet configure ; ce n'est pas un test de livraison de push.

## Previsualisation interactive, facultative

Le workflow `iOS - Application pour App Preview` compile l'entree normale, pas
le programme de test. Il ne force pas une compilation `--no-codesign`, afin de
laisser Xcode appliquer sa configuration de signature simulateur. Il expose
`build/ios/iphonesimulator/Runner.app` pour le
bouton Quick Launch de Codemagic. Cette application n'est pas une IPA installable
sur un telephone.

Le YAML verifie le Bundle ID, la plateforme iPhoneSimulator et la presence de
l'executable avant de publier l'artefact. Il n'existe pas de cle YAML a ajouter
pour activer App Preview : l'activation se fait sur le compte Codemagic.
Une fois le service active, lancer manuellement `ios-simulator-preview`, puis
cliquer sur Quick Launch a cote de Runner.app dans les artefacts du build reussi.

App Preview est une option d'equipe avec facturation apres essai ; rien n'est
active par ce depot. Verifier les conditions du compte avant de l'utiliser.

Le workflow App Preview utilise par defaut l'API de production
`https://backend.educateyounggirls.org/api`, en mode `FLAVOR=prod`. La variable
`IOS_PREVIEW_API_BASE_URL` du groupe `omundu_ios` peut remplacer cette URL si
necessaire. Utiliser uniquement des comptes de test autorises : les actions
effectuees depuis cet apercu touchent les donnees de production. Une API
localhost sur notre PC n'est pas accessible depuis Codemagic ; ne pas exposer
directement la base locale sur Internet.

## Etat de preparation TestFlight

- L'integration Apple Developer Portal `omundu_iosX` est connectee dans
  Codemagic. Le profil `Omundu App Store` pour `org.educateyounggirls.omundu`
  est importe sous la reference `omundu-app-store`. Codemagic confirme qu'il
  correspond au certificat Apple Distribution de meme reference.
- Une cle APNs Production est configuree dans Firebase pour l'app iOS Omundu.
  Cela ne suffit pas a signer l'app ni a prouver la livraison d'une notification.
- La cle `omundu_ios` (Key ID `CVFDG7NUBC`) a ete revoquee. La cle active
  `omundu_iosX` (Key ID `4X49F3439D`) est au role `Gestionnaire d'apps`; sa cle
  privee est conservee localement hors du depot. Apple ne permet le
  telechargement d'une cle privee qu'une seule fois. Ne jamais transmettre ce
  secret par chat ni le committer.
- Ne pas ajouter les fichiers `.p8`, `.p12` ou profils prives au depot.
- La premiere archive devra utiliser un numero de build inedit, la version
  marketing voulue et l'ID Apple `6840818369`. L'upload TestFlight et sa
  distribution aux testeurs seront une action distincte de l'aperçu simulateur.
- Le workflow `ios-testflight-upload` est configure pour la fiche iOS 1.0, un
  numero de build Codemagic unique et le backend de production. Il est manuel et
  ne s'executera pas sur un push. Il reference l'integration Apple `omundu_iosX`
  et utilise le fichier d'export genere par `xcode-project use-profiles` pour
  exporter l'IPA avec la signature App Store.

## Ce qui restera apres la premiere execution

- Corriger les eventuelles erreurs Swift, de liaison native ou de signature du
  simulateur observees dans les vrais logs. La preparation locale ne prouve pas
  que la compilation macOS est deja passee.
- Avec un backend staging et des comptes QA : inscription, OTP, profil, imports,
  formation, progression, rapports et certificats de bout en bout.
- Apres configuration Apple Developer : signature, dSYM Crashlytics,
  TestFlight puis essais sur un vrai iPhone (Face ID, photos HEIC, push,
  telechargement/partage et gros medias hors connexion).

References :
- https://docs.codemagic.io/yaml-testing/testing/
- https://docs.codemagic.io/yaml-distributing/app-preview/
