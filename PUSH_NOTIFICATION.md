# Guide de configuration & de test des Push Notifications (FCM)

Ce document explique le fonctionnement des notifications push d'invitations aux salons entre **Rose Gold App Messenger** (Flutter) et **Supabase** (Docker auto-hébergé), ainsi que toutes les commandes pour vérifier et déboguer chaque maillon de la chaîne.

---

## 1. Architecture du flux

1. **Enregistrement de l'appareil** : à la connexion (`signIn` / `checkSession`), l'application Android demande la permission `POST_NOTIFICATIONS`, récupère le jeton FCM et fait un `upsert` dans `public.user_push_tokens` avec l'état du switch **« Notifications d’invitations »**.
2. **Synchronisation des préférences** : basculer **Paramètres → Général → Notifications** met à jour le cache local (`SharedPreferences`) **et** la colonne `notification_status` (`NOTIFICATIONS_ON` / `NOTIFICATIONS_OFF`) dans `public.user_push_tokens`.
3. **Déclenchement SQL automatique** : lorsqu'une ligne dans `public.room_invitations` est insérée (ou ré-activée via `upsert`) avec `status = 'pending'`, le trigger `trg_notify_room_invitation_push` vérifie que l'invité a au moins un appareil autorisé et n'a pas bloqué l'inviteur, puis appelle `http://functions:9000/send-invitation-push` via `pg_net`.
4. **Envoi FCM HTTP v1** : l'Edge Function `send-invitation-push` re-vérifie l'invitation en base, génère un jeton OAuth2 Google et envoie la notification sur le canal Android `room_invitations` (`IMPORTANCE_HIGH`). Si un jeton est expiré (`UNREGISTERED`), il est automatiquement supprimé de la base.
5. **Déconnexion** : avant `signOut`, l'application supprime le jeton de l'appareil dans `public.user_push_tokens`.

---

## 2. Prérequis Firebase

### Côté applications Flutter (Android, iOS, macOS — configuré via FlutterFire)
- Fichier généré `lib/firebase_options.dart` utilisé au démarrage dans `lib/main.dart` (`DefaultFirebaseOptions.currentPlatform`).
- **Android** : `android/app/google-services.json` + canaux système haute priorité par catégorie (`general_notifications` par défaut et `room_invitations` pour les invitations) créés dans `MainActivity.kt`.
- **iOS & macOS** : `ios/Runner/GoogleService-Info.plist`, `macos/Runner/GoogleService-Info.plist` et `UIBackgroundModes` (`fetch`, `remote-notification`) dans `ios/Runner/Info.plist`.
  - *Pour activer la réception réelle sur un iPhone physique (nécessite un compte Apple Developer payant)* :
    1. Ouvrir `ios/Runner.xcworkspace` dans **Xcode** → onglet **Signing & Capabilities** → cliquer sur **+ Capability** et ajouter **Push Notifications**.
    2. Sur **Apple Developer** (*Certificates, Identifiers & Profiles → Keys*), créer une clé **Apple Push Notifications service (APNs)** (`.p8`), puis l'importer dans **Firebase Console → Paramètres du projet → Cloud Messaging → Configuration de l'application Apple**.

### Côté serveur Supabase (`supabase-project`)
Pour autoriser l'Edge Function à appeler l'API **FCM HTTP v1** :
1. Ouvrir **Firebase Console** → ⚙️ **Paramètres du projet** → onglet **Comptes de service**.
2. Cliquer sur **Générer une nouvelle clé privée** (télécharge un fichier `rosegoldappmessenger-firebase-adminsdk-xxxxx.json`).
3. **Option recommandée** : déposer ce fichier JSON directement dans `../supabase-project/volumes/functions/` (sous son nom d'origine `*firebase-adminsdk*.json` ou renommé en `service-account.json` — le routeur `volumes/functions/main/index.ts` injecte automatiquement ses variables aux Edge Functions). Il est déjà ignoré par `.gitignore`. En cas de mise à jour du fichier, un simple `docker restart supabase-edge-functions` vide le cache des workers.
4. **Alternative via `.env`** : renseigner `FCM_PROJECT_ID`, `FCM_CLIENT_EMAIL` et `FCM_PRIVATE_KEY` dans `../supabase-project/.env`, puis redémarrer le conteneur `functions`.

---

## 3. Procédure de vérification étape par étape

> Les commandes ci-dessous s'exécutent depuis le dossier `supabase-project`.

### Étape 1 — Vérifier la table et les triggers SQL

Depuis le dossier `supabase-project`, vérifier que les deux triggers sont bien actifs :

```bash
cd ../supabase-project
docker compose -f compose.dev.yml exec -T db psql -U supabase_admin -d postgres -c \
  "SELECT tgname FROM pg_trigger WHERE tgname IN ('trg_claim_device_push_token', 'trg_notify_room_invitation_push');"
```

Résultat attendu :
```text
             tgname              
---------------------------------
 trg_claim_device_push_token
 trg_notify_room_invitation_push
(2 rows)
```

---

### Étape 2 — Tester la sécurité et la réponse de l'Edge Function (`curl`)

#### A. Test d'accès externe non authentifié (doit être bloqué en `401`)
```bash
curl -s -w "\nHTTP_STATUS:%{http_code}\n" \
  -X POST "http://localhost:8000/functions/v1/send-invitation-push" \
  -H "Content-Type: application/json" \
  -d '{"record":{"id":"00000000-0000-0000-0000-000000000000"}}'
```

Résultat attendu :
```json
{"error":"Unauthorized"}
HTTP_STATUS:401
```

#### B. Test authentifié avec `SERVICE_ROLE_KEY` sur un UUID fictif (doit répondre `200`)
```bash
SERVICE_ROLE_KEY=$(grep '^SERVICE_ROLE_KEY=' .env.minimal | cut -d '=' -f2- | tr -d '\r')

curl -s -w "\nHTTP_STATUS:%{http_code}\n" \
  -X POST "http://localhost:8000/functions/v1/send-invitation-push" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${SERVICE_ROLE_KEY}" \
  -d '{"record":{"id":"00000000-0000-0000-0000-000000000000"}}'
```

Résultat attendu :
```json
{"skipped":true,"reason":"invitation_not_pending"}
HTTP_STATUS:200
```

---

### Étape 3 — Vérifier l'enregistrement du téléphone et du switch en base

1. Lancer l'application Flutter sur un **appareil Android physique** ou un **émulateur Android avec Google Play Services** *(attention : si vous testez sur un téléphone physique, `SUPABASE_APP_URL` dans le `.env` Flutter doit pointer vers l'IP locale de votre Mac sur le Wi-Fi, ex. `http://192.168.1.xx:8000`, et non `localhost`)*.
2. Se connecter à un compte utilisateur et accepter la permission système de notifications.
3. Vérifier en base que le jeton FCM a bien été enregistré :

```bash
docker compose -f compose.dev.yml exec -T db psql -U supabase_admin -d postgres -c \
  "SELECT user_id, platform, notification_status, left(token, 24) || '...' AS token_preview, updated_at FROM public.user_push_tokens;"
```

4. Dans l'application, aller dans **Paramètres → Général** et désactiver le switch **« Notifications »**, puis relancer la commande ci-dessus : la colonne `notification_status` doit afficher **`NOTIFICATIONS_OFF`**. Le réactiver ensuite pour la remettre à **`NOTIFICATIONS_ON`**.

---

### Étape 4 — Tester l'envoi d'une vraie Push Notification

#### Méthode A : Test réel de bout en bout
1. Sur l'appareil Android du **Compte B** (invité), appuyer sur le bouton **Accueil** d'Android pour mettre l'application en arrière-plan (ou verrouiller l'écran).
2. Depuis un **Compte A** (sur un autre appareil/émulateur), inviter le **Compte B** dans un salon.
3. Une notification système **« Nouvelle invitation »** apparaît immédiatement sur l'appareil du Compte B.
4. Appuyer sur la notification : l'application s'ouvre et ramène sur la page d'accueil où la carte d'invitation est prête à être acceptée ou refusée.
5. **Contre-test du blocage** : couper **« Notifications d’invitations »** sur le Compte B, remettre l'app en arrière-plan et renvoyer une invitation → **aucune push notification** ne doit arriver, mais l'invitation sera bien visible en ouvrant l'app.

#### Méthode B : Test manuel par `curl` sur une invitation `pending` existante
Si une invitation est déjà à l'état `pending` en base (envoyée depuis l'app et pas encore acceptée/refusée), vous pouvez déclencher l'Edge Function manuellement pour inspecter le retour exact de FCM.

1. Récupérer l'ID de la dernière invitation en attente :

```bash
INVITATION_ID=$(docker compose -f compose.dev.yml exec -T db psql -U supabase_admin -d postgres -Atc \
  "SELECT id FROM public.room_invitations WHERE status = 'pending' ORDER BY updated_at DESC LIMIT 1;" | tr -d '\r\n')
echo "Invitation testée : ${INVITATION_ID:-AUCUNE_INVITATION_PENDING}"
```

2. Appeler l'Edge Function avec `SERVICE_ROLE_KEY` :

```bash
INVITATION_ID=$(docker compose -f compose.dev.yml exec -T db psql -U supabase_admin -d postgres -Atc \
  "SELECT id FROM public.room_invitations WHERE status = 'pending' ORDER BY updated_at DESC LIMIT 1;" | tr -d '\r\n')
echo "Invitation testée : ${INVITATION_ID:-AUCUNE_INVITATION_PENDING}"
SERVICE_ROLE_KEY=$(grep '^SERVICE_ROLE_KEY=' .env.minimal | cut -d '=' -f2- | tr -d '\r\n')
curl -s -w "\n" -X POST "http://localhost:8000/functions/v1/send-invitation-push" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${SERVICE_ROLE_KEY}" \
  -d "{\"record\":{\"id\":\"${INVITATION_ID}\"}}"
```

Réponses possibles et leur signification :
- `{"sent":1,"removed_unregistered_tokens":0,"total_targets":1}` : notification envoyée avec succès à Firebase !
- `{"skipped":true,"reason":"fcm_credentials_not_configured"}` : le fichier Service Account Firebase n'a pas encore été déposé dans `volumes/functions/`.
- `{"skipped":true,"reason":"no_active_tokens_or_disabled"}` : l'utilisateur invité n'a pas de token enregistré ou a désactivé le switch **Notifications d’invitations**.
- `{"skipped":true,"reason":"inviter_blocked"}` : l'invité a bloqué l'inviteur.

---

## 4. Dépannage & Logs utiles

Suivre en temps réel les logs de l'Edge Function Deno :

```bash
docker logs -f supabase-edge-functions
```

Vérifier l'historique des requêtes HTTP envoyées par le trigger SQL (`pg_net`) :

```bash
docker compose -f compose.dev.yml exec -T db psql -U supabase_admin -d postgres -c \
  "SELECT id, status_code, error_msg, left(content, 120) AS response, created FROM net._http_response ORDER BY created DESC LIMIT 10;"
```
