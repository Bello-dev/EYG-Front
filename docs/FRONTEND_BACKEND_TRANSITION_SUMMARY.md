# Synthese Reprise Frontend / Backend

## Contexte

Au depart, le travail portait uniquement sur le backend. Comme le developpeur frontend n'etait plus disponible, la prise en charge a ete etendue au frontend afin d'aligner l'application mobile avec le contrat API Django actuel, fermer les ecarts MVP et rendre l'ensemble plus stable pour la production.

## Etat Avant Reprise

Le backend disposait deja d'une bonne base fonctionnelle, mais le frontend n'etait pas completement synchronise avec les derniers endpoints et les derniers choix techniques.

Les principaux ecarts concernaient l'authentification, la creation de profil, la selection de mentor, le LMS, les fichiers de cours, la progression, les certificats, les traductions, l'admin et plusieurs problemes d'UX mobile.

L'interface presentait aussi des soucis visibles : textes non traduits, overflows Flutter, blocs trop encadres, messages trop techniques, lecteurs video/PDF/audio incomplets et progression de cours pas toujours persistante.

## Travaux Realises

- Alignement du frontend avec le contrat backend actuel pour l'auth, le profil, les mentors, les cours, les certificats, les rapports, l'admin et les citations.
- Correction du flux photo de profil avec upload via backend/R2 et affichage dans le header et la page profil.
- Amelioration de la selection de mentor avec recherche manuelle et selection basee sur la localisation.
- Stabilisation du parcours LMS : cours, modules, quiz de section, quiz final et certificats.
- Integration de lecteurs internes pour video, audio et PDF afin d'eviter les redirections externes.
- Correction du marquage de progression video/audio/PDF et activation fiable du bouton suivant.
- Protection de la progression : une lecon deja terminee ne peut plus redevenir non terminee apres reouverture.
- Mise en place d'une base offline-first mobile avec cache local Drift/SQLite, file de synchronisation, cache media et sync en arriere-plan.
- Amelioration de la traduction bilingue FR/EN et ajout de nombreuses cles manquantes.
- Nettoyage des messages techniques visibles par l'utilisateur.
- Corrections UX mobile : ecran OTP, clavier, debordements, largeur des pages, navigation et affichage des blocs.
- Ajout de la gestion admin des citations du jour en FR/EN avec expiration et citations par defaut.
- Refonte du design des certificats PDF cote backend.
- Renforcement du stockage assets/certificats via R2 au lieu du local storage.
- Deploiement du backend et du frontend web sur le serveur de production en HTTPS.

## Etat Actuel

L'application mobile reste la cible principale offline-first. Sur Android/iOS, le cache SQLite local, la file de synchronisation, le cache media et la synchronisation en arriere-plan restent actifs.

Les cours, progressions, medias, donnees utilisateur et actions en attente peuvent fonctionner localement puis se synchroniser quand la connexion revient.

Le build web est aussi deploye et fonctionnel. Il reprend les corrections metier principales, mais il n'a pas encore le meme niveau offline-first que le mobile, car le web necessite une implementation specifique IndexedDB/Drift web.

Le backend est deploye en production, les conteneurs sont sains, l'API repond correctement et le frontend web est servi en HTTPS depuis :

- Application web et API : https://backend.educateyounggirls.org
- Health check API : https://backend.educateyounggirls.org/api/health/

## Points A Verifier En Conditions Reelles

Avant validation finale, il faut tester l'application comme une utilisatrice normale :

- Se connecter, fermer l'application, puis la rouvrir sans etre deconnectee.
- Ouvrir un cours, regarder une video jusqu'a la fin et verifier que la lecon reste terminee.
- Lire un PDF ou ecouter un audio, puis verifier que le bouton suivant devient disponible.
- Passer un quiz, quitter l'application, revenir et verifier que le resultat est conserve.
- Couper internet, rouvrir l'application et verifier que les cours deja consultes restent accessibles.
- Revenir en ligne et verifier que les actions faites hors connexion sont bien prises en compte.
- Modifier la photo de profil et verifier qu'elle s'affiche sur l'accueil et la page profil.
- Terminer un parcours et verifier que le certificat s'affiche correctement.

Sur mobile, l'objectif est que l'application reste utilisable meme avec une connexion instable. Sur le web, l'application est disponible en ligne via le domaine de production, mais l'experience hors connexion complete reste prioritaire sur mobile.
