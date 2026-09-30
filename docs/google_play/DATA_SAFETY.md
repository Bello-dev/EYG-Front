# Brouillon Data Safety - Omundu

Ce document sert a remplir le formulaire Google Play. Il doit etre reverifie apres chaque ajout de SDK ou de fonctionnalite.

## Reponse generale

- L'application collecte des donnees utilisateur : Oui.
- Les donnees sont chiffrees en transit : Oui, via HTTPS/TLS.
- L'utilisateur peut demander la suppression : Oui.
- URL publique de suppression : `https://backend.educateyounggirls.org/account-deletion/`
- Politique de confidentialite publique : `https://backend.educateyounggirls.org/privacy/`
- Conditions d'utilisation publiques : `https://backend.educateyounggirls.org/terms/`
- L'application contient des publicites : Non, sous reserve qu'aucun SDK publicitaire ne soit ajoute.

## Donnees a declarer

| Categorie Play | Donnees Omundu | Finalite principale | Requise | Partagee avec un tiers |
|---|---|---|---|---|
| Informations personnelles | Nom, e-mail, telephone, photo, ville, pays | Compte, profil, mentorat | Oui pour le compte | Prestataires techniques agissant pour EYG |
| Localisation | Position precise ou approximative avec consentement | Mentors proches, rapports autorises | Non | Serveur Omundu |
| Activite dans l'application | Cours, progression, quiz, sessions, interactions | Formation, certification, mode hors ligne | Oui pour le LMS | Prestataires techniques |
| Fichiers et documents | Photo, certificats, contenus autorises | Profil et formation | Selon la fonction | Cloudflare R2 et Bunny Stream |
| Informations et performances de l'application | Crashs et diagnostics | Stabilite et securite | Non | Firebase Crashlytics |
| Identifiants d'appareil ou autres | Jeton FCM | Notifications push | Non | Firebase Cloud Messaging |
| Informations sensibles de programme | Notes de mentorat, presences, alertes et informations de protection | Accompagnement et protection | Selon le role | Personnel EYG autorise |

Dans Play Console, un prestataire qui traite des donnees uniquement selon les instructions d'Educate Young Girls peut relever de la notion de fournisseur de services plutot que d'une vente ou d'un partage commercial. La declaration finale doit rester coherente avec les contrats reels de Cloudflare, Bunny, Firebase, l'hebergeur, l'e-mail et le SMS.

## Pratiques de securite a declarer uniquement apres verification

- Chiffrement en transit : oui.
- Suppression de compte : oui.
- Revue de securite independante : ne pas declarer sans audit reconnu.
- Engagement Families : a completer selon les groupes d'age selectionnes.
- Collecte facultative : localisation, notifications, photo et diagnostics selon la configuration effective.

## Points de controle

- Ne pas declarer que l'application ne collecte aucune donnee.
- Inclure les SDK et les traitements du backend, pas uniquement les champs visibles dans Flutter.
- Revoir le formulaire apres toute modification de Firebase, analytics, publicite, paiement ou messagerie.
- Verifier les periodes de conservation et les contrats des prestataires avant soumission finale.
