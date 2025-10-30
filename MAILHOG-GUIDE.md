# 📧 Guide MailHog pour Documenso

**Date de configuration:** 30 octobre 2025  
**Version:** MailHog latest

---

## 🎯 Qu'est-ce que MailHog ?

MailHog est un serveur SMTP de test pour le développement local. Il capture **tous les emails** envoyés par votre application et vous permet de les consulter dans une interface web.

**Avantages:**
- ✅ Aucun email n'est réellement envoyé (pas de risque d'envoyer des emails de test à de vrais utilisateurs)
- ✅ Tous les emails sont capturés automatiquement
- ✅ Interface web simple et intuitive
- ✅ Support de HTML, pièces jointes, images, etc.
- ✅ Aucune configuration complexe requise

---

## 🌐 Accès à MailHog

### Interface Web (Boîte de réception)

**URL:** http://localhost:8027

Ouvrez cette URL dans votre navigateur pour voir tous les emails reçus.

### Port SMTP (pour l'application)

**Port:** 2526 (configuré automatiquement dans Documenso)

---

## 📬 Comment Tester l'Envoi d'Emails

### Étape 1: Créer un Compte

1. Ouvrez votre navigateur: http://localhost:3001
2. Cliquez sur "Sign up" / "S'inscrire"
3. Remplissez le formulaire d'inscription:
   - **Nom:** Votre nom
   - **Email:** n'importe quelle adresse (ex: test@example.com)
   - **Mot de passe:** Choisissez un mot de passe

4. Cliquez sur "Create account" / "Créer un compte"

### Étape 2: Vérifier l'Email dans MailHog

1. Ouvrez MailHog: http://localhost:8027
2. Vous devriez voir un nouvel email dans la liste
3. Cliquez dessus pour voir son contenu
4. Vous verrez:
   - 📧 L'expéditeur: `Documenso <noreply@documenso.local>`
   - 🎯 Le destinataire: L'email que vous avez saisi
   - 📄 Le sujet: "Confirm your email"
   - 🔗 Un lien de confirmation

### Étape 3: Confirmer Votre Email

**Option 1: Cliquer directement dans MailHog**
1. Dans l'email ouvert dans MailHog
2. Cliquez sur le lien de confirmation
3. Vous serez redirigé vers Documenso avec votre email confirmé ✅

**Option 2: Copier le lien**
1. Copiez le lien de confirmation dans l'email
2. Collez-le dans votre navigateur
3. Votre email sera confirmé ✅

---

## 🔍 Interface MailHog - Guide Rapide

### Vue d'Ensemble

```
┌─────────────────────────────────────────────────────────────┐
│  MailHog                                           [Delete]   │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  📧 Liste des Emails (gauche)                                │
│  ┌─────────────────────────────────┐                        │
│  │ From: Documenso                 │                        │
│  │ To: test@example.com            │                        │
│  │ Subject: Confirm your email     │                        │
│  │ Date: 2025-10-30 10:30:15       │                        │
│  └─────────────────────────────────┘                        │
│                                                               │
│  📄 Contenu de l'Email (droite)                             │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                                                       │   │
│  │  Hi there!                                           │   │
│  │                                                       │   │
│  │  Please confirm your email by clicking the link:    │   │
│  │                                                       │   │
│  │  [Confirm Email]                                     │   │
│  │                                                       │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

### Fonctionnalités

| Fonction | Description |
|----------|-------------|
| **📧 Liste des emails** | Tous les emails capturés apparaissent ici |
| **🔍 Recherche** | Rechercher par expéditeur, destinataire, sujet |
| **📄 Vue HTML** | Voir le rendu HTML de l'email |
| **📝 Vue Source** | Voir le code source de l'email |
| **🗑️ Supprimer** | Supprimer un ou tous les emails |
| **📥 Télécharger** | Télécharger l'email au format .eml |

---

## 🐳 Configuration Docker

### Services Actifs

```bash
$ docker ps --filter "name=documenso-validation"
```

| Container | Port Externe | Port Interne | Description |
|-----------|--------------|--------------|-------------|
| `documenso-validation-app` | 3001 | 3000 | Application Documenso |
| `documenso-validation-mailhog` | 8027 | 8025 | Interface web MailHog |
| `documenso-validation-mailhog` | 2526 | 1025 | Serveur SMTP |
| `documenso-validation-db` | 54321 | 5432 | Base de données PostgreSQL |

### Arrêter MailHog

```bash
docker compose -f docker-compose.validation.yml stop mailserver
```

### Redémarrer MailHog

```bash
docker compose -f docker-compose.validation.yml start mailserver
```

### Voir les logs de MailHog

```bash
docker logs documenso-validation-mailhog -f
```

---

## 🛠️ Gestion des Emails

### Supprimer Tous les Emails

**Option 1: Via l'interface web**
1. Ouvrez http://localhost:8027
2. Cliquez sur "Delete all messages" en haut à droite

**Option 2: Via l'API**
```bash
curl -X DELETE http://localhost:8027/api/v1/messages
```

### Compter les Emails

```bash
curl -s http://localhost:8027/api/v2/messages | jq '.total'
```

### Lister Tous les Emails (JSON)

```bash
curl -s http://localhost:8027/api/v2/messages | jq '.'
```

---

## ⚙️ Configuration SMTP dans Documenso

La configuration est déjà appliquée dans `docker-compose.validation.yml`:

```yaml
environment:
  - NEXT_PRIVATE_SMTP_TRANSPORT=smtp
  - NEXT_PRIVATE_SMTP_HOST=mailserver
  - NEXT_PRIVATE_SMTP_PORT=1025
  - NEXT_PRIVATE_SMTP_FROM_NAME=Documenso
  - NEXT_PRIVATE_SMTP_FROM_ADDRESS=noreply@documenso.local
  - NEXT_PRIVATE_SMTP_SECURE=false
```

**Explications:**
- `SMTP_TRANSPORT=smtp` - Transport SMTP simple (pas d'authentification)
- `SMTP_HOST=mailserver` - Nom du service Docker (résolu automatiquement)
- `SMTP_PORT=1025` - Port SMTP interne de MailHog
- `SMTP_SECURE=false` - Pas de TLS/SSL (pas nécessaire en local)

---

## 🔧 Dépannage

### Problème: Les emails n'apparaissent pas dans MailHog

**Solutions:**

1. **Vérifier que MailHog est démarré:**
   ```bash
   docker ps --filter "name=mailhog"
   ```
   
2. **Vérifier les logs de l'application:**
   ```bash
   docker logs documenso-validation-app | grep -i smtp
   ```

3. **Vérifier les logs de MailHog:**
   ```bash
   docker logs documenso-validation-mailhog
   ```

4. **Tester l'envoi d'un email manuellement:**
   ```bash
   docker exec documenso-validation-app sh -c '
   echo -e "Subject: Test\nFrom: test@test.com\nTo: dest@test.com\n\nTest email" | 
   nc mailserver 1025
   '
   ```

### Problème: Interface MailHog ne s'affiche pas

**Solutions:**

1. **Vérifier le port:**
   ```bash
   curl http://localhost:8027/
   ```

2. **Vérifier que le container tourne:**
   ```bash
   docker ps --filter "name=mailhog"
   ```

3. **Redémarrer MailHog:**
   ```bash
   docker compose -f docker-compose.validation.yml restart mailserver
   ```

### Problème: Conflit de port

Si le port 8027 ou 2526 est déjà utilisé, modifiez `docker-compose.validation.yml`:

```yaml
mailserver:
  ports:
    - "NOUVEAU_PORT:8025"  # Ex: 8028:8025
    - "NOUVEAU_PORT:1025"  # Ex: 2527:1025
```

Puis redémarrez:
```bash
docker compose -f docker-compose.validation.yml down
docker compose -f docker-compose.validation.yml up -d
```

---

## 📊 Comparaison MailHog vs Inbucket

| Fonctionnalité | MailHog | Inbucket |
|----------------|---------|----------|
| Interface web | ✅ Simple et claire | ✅ Fonctionnelle |
| API REST | ✅ Complète | ✅ Basique |
| WebSockets | ✅ Oui | ❌ Non |
| Pièces jointes | ✅ Oui | ✅ Oui |
| Images inline | ✅ Oui | ✅ Oui |
| Popularité | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ |
| Maintenance | ✅ Actif | ⚠️ Moins actif |

**Pourquoi MailHog?**
- Plus populaire dans la communauté
- Meilleure intégration avec Node.js
- Interface plus moderne
- API plus complète

---

## 🚀 Utilisation Avancée

### Webhook

MailHog peut envoyer des webhooks quand un email est reçu:

```bash
docker run -d \
  -p 8027:8025 \
  -p 2526:1025 \
  mailhog/mailhog \
  -webhook-url http://votre-webhook-url
```

### Authentification SMTP

Pour tester l'authentification SMTP:

```bash
docker run -d \
  -p 8027:8025 \
  -p 2526:1025 \
  -e MH_AUTH_FILE=/auth.txt \
  mailhog/mailhog
```

### Stockage Persistant

Pour conserver les emails entre les redémarrages:

```yaml
mailserver:
  image: mailhog/mailhog:latest
  volumes:
    - mailhog-data:/data
  environment:
    - MH_STORAGE=maildir
    - MH_MAILDIR_PATH=/data
```

---

## 📚 Ressources

- **Documentation officielle:** https://github.com/mailhog/MailHog
- **API Documentation:** https://github.com/mailhog/MailHog/blob/master/docs/API/swagger-2.0.yaml
- **Docker Hub:** https://hub.docker.com/r/mailhog/mailhog

---

## 🎓 Cas d'Usage Courants

### 1. Test d'Inscription Utilisateur

```
1. Créer un compte → 2. Voir l'email dans MailHog → 3. Cliquer sur le lien de confirmation
```

### 2. Test de Récupération de Mot de Passe

```
1. Cliquer sur "Forgot password" → 2. Voir l'email dans MailHog → 3. Cliquer sur le lien de réinitialisation
```

### 3. Test de Notification de Document

```
1. Envoyer un document à signer → 2. Voir l'email de notification dans MailHog
```

### 4. Test d'Invitation d'Équipe

```
1. Inviter un membre d'équipe → 2. Voir l'email d'invitation dans MailHog → 3. Cliquer sur le lien d'acceptation
```

---

## 💡 Conseils

1. **Gardez MailHog ouvert** dans un onglet pendant le développement pour voir les emails en temps réel

2. **Utilisez des adresses email descriptives** pendant les tests:
   - `admin@test.com`
   - `user1@test.com`
   - `signer@test.com`

3. **Nettoyez régulièrement** les vieux emails pour garder l'interface claire

4. **Testez différents scénarios** pour vous assurer que tous les emails sont envoyés correctement

---

## ✅ Checklist de Validation

- [ ] MailHog est accessible sur http://localhost:8027
- [ ] L'application Documenso est accessible sur http://localhost:3001
- [ ] La création de compte déclenche l'envoi d'un email
- [ ] L'email apparaît dans MailHog
- [ ] Le lien de confirmation fonctionne
- [ ] Les autres fonctionnalités d'email fonctionnent (reset password, invitations, etc.)

---

**🎉 MailHog est maintenant configuré et prêt à l'emploi !**

Pour toute question, consultez la documentation ou les logs Docker.

---

*Dernière mise à jour: 30 octobre 2025*

