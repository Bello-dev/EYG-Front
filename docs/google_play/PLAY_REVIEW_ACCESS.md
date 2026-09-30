# Acces Google Play Review

## Principe

Google doit pouvoir se connecter sans attendre qu'un membre de l'equipe transmette un OTP. Omundu dispose d'un code de revue temporaire, limite a une seule adresse e-mail, soumis au rate limiting et automatiquement invalide apres sa date d'expiration.

## Preparation

1. Creer normalement un compte dedie, par exemple `play-review@...`.
2. Completer son profil comme un compte MENTEE.
3. Lui attribuer un mentor de demonstration et des donnees non personnelles.
4. Verifier que le compte n'est ni administrateur, ni suspendu, ni gere hors ligne.
5. Generer un code numerique aleatoire a six chiffres uniquement pour la periode de revue.
6. Configurer en production :

```dotenv
REVIEWER_OTP_BYPASS_ENABLED=True
REVIEWER_OTP_BYPASS_EMAIL=adresse-du-compte-de-revue
REVIEWER_OTP_BYPASS_CODE=code-temporaire
REVIEWER_OTP_BYPASS_EXPIRES_AT=2026-10-01T23:59:59Z
```

La date doit etre dans le futur et a moins de 45 jours. Le backend refuse sinon de demarrer. Le code ne cree jamais de compte : l'adresse doit deja correspondre a un compte actif.

## Instructions a saisir dans Play Console

```text
Choose Sign in, select Email, and enter the review email provided below.
On the verification screen, enter the six-digit review code. The account is a
dedicated learner profile containing demonstration data only. No SMS, external
device, QR code, payment, or administrator access is required.
```

Saisir l'adresse et le code dans les champs proteges de Play Console, jamais dans la description publique ou les captures d'ecran.

## Apres la revue

Remettre `REVIEWER_OTP_BYPASS_ENABLED=False`, redeployer et conserver le compte de demonstration pour les mises a jour futures. Reactiver un nouveau code et une nouvelle expiration uniquement lors d'une revue.
