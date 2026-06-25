# Audit creation complete de cours LMS

## Etat actuel

Le backend possede deja un debut de workflow admin pour creer un cours complet :

- Creer un cours brouillon : `POST /api/training/admin/courses/`
- Ajouter des sections : `POST /api/training/admin/courses/{course_id}/sections/`
- Ajouter des modules dans une section : `POST /api/training/admin/courses/{course_id}/sections/{section_id}/modules/`
- Initialiser/finaliser l'upload des assets de module : `/uploads/init/` puis `/uploads/complete/`
- Creer un quiz de section : `POST /api/training/admin/courses/{course_id}/sections/{section_id}/quiz/`
- Creer le quiz final : `POST /api/training/admin/courses/{course_id}/final-quiz/`
- Publier le cours : `POST /api/training/admin/courses/{course_id}/publish/`

Les assets suivent deja la bonne separation :

- Videos : Bunny Stream
- PDF et audio : Cloudflare R2
- Articles texte : contenu inline sans fichier

## Parcours cible cote admin

1. Creer le cours en brouillon avec titre, description, seuil de progression, score minimum, recompense et statut certification.
2. Construire les sections dans l'ordre pedagogique.
3. Ajouter les modules dans chaque section avec type de contenu, ordre, duree estimee et contenu texte si besoin.
4. Uploader les assets du module selon le type : video via Bunny, PDF/audio via R2.
5. Verifier que chaque asset est pret avant publication.
6. Ajouter un quiz a la fin de chaque section avec questions, options et bonne reponse.
7. Ajouter le quiz final de certification.
8. Previsualiser le cours comme une utilisatrice.
9. Publier uniquement si le cours est complet : sections, modules, assets prets, quiz de section et quiz final.

## Gaps a fermer avant une vraie page "Cours"

- Il manque une page frontend admin pour gerer les cours.
- Il manque des endpoints admin de liste/detail brouillon, car les endpoints publics ne listent que les cours publies.
- Il manque les endpoints de modification/suppression pour cours, sections, modules, quiz et questions.
- Il manque une action explicite pour masquer/depublier un cours deja publie.
- Il manque un endpoint de validation de completude avant publication.
- Il manque une API de reorganisation simple pour changer l'ordre des sections/modules/questions.
- Le backend utilise actuellement `is_staff` pour autoriser l'authoring LMS ; il faudra l'aligner explicitement sur `ADMIN_HQ` et `SUPER_ADMIN`.
- Le frontend devra afficher clairement les statuts asset : upload en attente, traitement, pret, echec.

## Ordre d'implementation recommande

1. Ajouter les endpoints admin manquants : list/detail/update/delete/unpublish/validate.
2. Ajouter l'action rapide "Cours" dans le dashboard admin.
3. Creer la page liste des cours avec filtres brouillon/publie/masque.
4. Creer l'assistant de creation en etapes : cours, sections, modules, assets, quiz, validation, publication.
5. Ajouter une previsualisation avant publication.
6. Ajouter les tests API et les tests frontend du parcours de creation complet.
