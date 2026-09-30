# Public cible Google Play - Omundu

## Selection recommandee

Selectionner les groupes correspondant aux utilisatrices reelles :

- 13-15 ans
- 16-17 ans
- 18 ans et plus

Ne pas selectionner 5 ans et moins, 6-8 ans ou 9-12 ans. L'inscription
autonome est desormais validee a partir de 13 ans dans l'application et par
l'API, sans age maximum. Les beneficiaires plus jeunes peuvent uniquement etre suivies au moyen
d'un compte gere par un encadrant.

## Justification

Omundu est une application educative et de mentorat destinee aux adolescentes, jeunes femmes, mentors et responsables de programme. Le site officiel d'Educate Young Girls decrit notamment des actions pour les filles de 10 a 19 ans et des formations pour les meres adolescentes de 12 a 19 ans. Le produit actuel doit donc traiter la protection des mineures comme une exigence centrale.

## Consequences produit

- Afficher clairement la politique de confidentialite et la suppression de compte.
- Demander la localisation uniquement apres une action volontaire et expliquer son utilite.
- Ne pas ajouter de publicite comportementale ni d'identifiant publicitaire.
- Limiter Firebase et les autres SDK aux fonctions necessaires.
- Restreindre les notes, rapports et alertes aux roles autorises.
- Prevoir le consentement du parent, tuteur ou programme lorsque l'age ou la situation l'exige.
- Ne pas utiliser de capture Play Store montrant le nom, la photo ou les informations reelles d'une mineure.

Cette selection correspond maintenant au comportement reel de l'inscription
autonome. Toute ouverture future aux moins de 13 ans devra d'abord ajouter un
consentement parental verifiable et reevaluer les SDK, contenus et declarations
Google Play.
