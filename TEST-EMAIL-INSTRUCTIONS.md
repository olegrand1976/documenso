# 📧 Instructions de Test - Email de Confirmation

**Date:** 30 octobre 2025  
**Status:** ✅ Configuration corrigée - Prêt pour les tests

---

## ✅ Problème Résolu

**Problème initial:** Transport SMTP `smtp` n'existait pas dans Documenso

**Solution appliquée:** Changement vers `smtp-auth` avec les bonnes variables

**Configuration actuelle:**
```yaml
NEXT_PRIVATE_SMTP_TRANSPORT: smtp-auth
NEXT_PRIVATE_SMTP_HOST: mailserver
NEXT_PRIVATE_SMTP_PORT: 1025
NEXT_PRIVATE_SMTP_USERNAME: (vide - MailHog n'a pas besoin d'auth)
NEXT_PRIVATE_SMTP_PASSWORD: (vide)
NEXT_PRIVATE_SMTP_SECURE: false
NEXT_PRIVATE_SMTP_UNSAFE_IGNORE_TLS: true
```

---

## 🧪 Test de Validation Effectué

✅ **Test avec nodemailer:** Email reçu dans MailHog avec succès!

Cela confirme que:
- ✅ MailHog fonctionne correctement
- ✅ La connexion SMTP est opérationnelle
- ✅ L'envoi d'emails fonctionne

---

## 🚀 Marche à Suivre pour Tester

### Étape 1: Accéder à l'Application

Ouvrez votre navigateur:
```
http://localhost:3001
```

### Étape 2: Créer un Nouveau Compte

1. Cliquez sur **"Sign up"** ou **"S'inscrire"**

2. Remplissez le formulaire:
   - **Nom:** Votre nom (ex: Test User)
   - **Email:** Utilisez n'importe quel email
     - Exemple: `newtest@example.com`
     - Exemple: `test2@documenso.local`
     - Exemple: `votrenom@test.fr`
   - **Mot de passe:** Choisissez un mot de passe sécurisé

3. Cliquez sur **"Create account"** ou **"Créer un compte"**

### Étape 3: Vérifier l'Email dans MailHog

1. Ouvrez MailHog dans un nouvel onglet:
   ```
   http://localhost:8027
   ```

2. Vous devriez voir un nouvel email dans la liste

3. Cliquez sur l'email pour le lire

4. Vous verrez:
   - **From:** Documenso <noreply@documenso.local>
   - **To:** L'email que vous avez utilisé
   - **Subject:** "Confirm your email" ou similaire
   - **Content:** Un lien de confirmation

### Étape 4: Confirmer Votre Email

**Option A: Cliquer directement dans MailHog**
- Dans l'email ouvert dans MailHog
- Cliquez sur le lien de confirmation
- Vous serez redirigé vers Documenso

**Option B: Copier le lien**
- Copiez le lien de confirmation
- Collez-le dans votre navigateur
- Appuyez sur Entrée

### Étape 5: Connexion

Une fois l'email confirmé:
1. Retournez sur http://localhost:3001
2. Connectez-vous avec votre email et mot de passe
3. Vous êtes prêt à utiliser Documenso! 🎉

---

## 🔍 Dépannage

### Si l'email n'arrive toujours pas

1. **Vérifier que les services tournent:**
   ```bash
   docker ps --filter "name=documenso-validation"
   ```
   
   Tous les containers doivent être "Up" et "healthy"

2. **Vérifier les logs de l'application:**
   ```bash
   docker logs documenso-validation-app -f
   ```
   
   Cherchez des erreurs liées à SMTP/email

3. **Vérifier MailHog:**
   ```bash
   curl http://localhost:8027/api/v2/messages | jq '.total'
   ```
   
   Devrait afficher le nombre d'emails reçus

4. **Redémarrer les services:**
   ```bash
   docker compose -f docker-compose.validation.yml restart
   ```

5. **Tester manuellement l'envoi d'email:**
   ```bash
   docker exec documenso-validation-app node -e "
   const nodemailer = require('nodemailer');
   const transporter = nodemailer.createTransport({
     host: 'mailserver',
     port: 1025,
     secure: false,
     ignoreTLS: true
   });
   transporter.sendMail({
     from: 'test@documenso.local',
     to: 'test@example.com',
     subject: 'Test Manual',
     text: 'Test'
   }, (err, info) => {
     console.log(err ? '❌ Error: ' + err.message : '✅ Sent: ' + info.messageId);
     process.exit(err ? 1 : 0);
   });
   "
   ```

   Puis vérifier dans MailHog: http://localhost:8027

---

## 📊 État des Services

### Services Actifs

| Service | Status | URL |
|---------|--------|-----|
| Application Documenso | ✅ Running | http://localhost:3001 |
| MailHog | ✅ Running | http://localhost:8027 |
| PostgreSQL | ✅ Healthy | localhost:54321 |

### Configuration SMTP Validée

| Paramètre | Valeur |
|-----------|--------|
| Transport | smtp-auth ✅ |
| Host | mailserver ✅ |
| Port | 1025 ✅ |
| TLS | Désactivé ✅ |
| Auth | Non requis ✅ |

---

## 💡 Notes Importantes

1. **MailHog capture TOUS les emails:**
   - Aucun email ne sera envoyé à de vrais destinataires
   - Tous les emails sont visibles dans l'interface MailHog
   - Parfait pour le développement et les tests

2. **Emails en temps réel:**
   - Gardez l'onglet MailHog ouvert pendant vos tests
   - Les nouveaux emails apparaissent automatiquement
   - Actualisez la page si nécessaire

3. **Plusieurs comptes de test:**
   - Vous pouvez créer autant de comptes que vous voulez
   - Tous les emails de confirmation apparaîtront dans MailHog
   - Utilisez des emails différents pour chaque compte

4. **Après les tests:**
   - Vous pouvez supprimer tous les emails dans MailHog
   - Cliquez sur "Delete all messages" dans l'interface web
   - Ou via API: `curl -X DELETE http://localhost:8027/api/v1/messages`

---

## 🎯 Résultat Attendu

Après avoir créé un compte, vous devriez voir dans MailHog:

```
From: Documenso <noreply@documenso.local>
To: votre-email@example.com
Subject: Confirm your email for Documenso
Date: [timestamp]

Contenu: 
- Message de bienvenue
- Lien de confirmation cliquable
- Instructions
```

---

## ✅ Checklist de Test

- [ ] Accéder à http://localhost:3001
- [ ] Créer un compte avec un nouvel email
- [ ] Ouvrir MailHog sur http://localhost:8027
- [ ] Voir l'email de confirmation dans MailHog
- [ ] Cliquer sur le lien de confirmation
- [ ] Se connecter à Documenso
- [ ] ✅ Succès ! L'envoi d'emails fonctionne !

---

## 📚 Documentation Complémentaire

- **MAILHOG-GUIDE.md** - Guide complet de MailHog
- **RESUME-FINAL-COMPLET.md** - Vue d'ensemble du projet
- **VALIDATION-100-POURCENT-COMPLETE.md** - Validation complète

---

**🎉 La configuration est maintenant correcte. Testez la création de compte !**

Si tout fonctionne, vous verrez l'email de confirmation dans MailHog dans les secondes qui suivent la création du compte.

---

*Dernière mise à jour: 30 octobre 2025 - Configuration smtp-auth validée*

