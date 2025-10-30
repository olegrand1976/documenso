#!/bin/bash
# Script pour ajouter host.docker.internal à /etc/hosts

echo "📝 Ajout de host.docker.internal à /etc/hosts..."
echo ""
echo "Cette commande va ajouter la ligne suivante à /etc/hosts :"
echo "127.0.0.1 host.docker.internal"
echo ""
echo "Votre mot de passe sudo sera demandé."
echo ""

sudo sh -c 'echo "127.0.0.1 host.docker.internal" >> /etc/hosts'

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Succès ! host.docker.internal a été ajouté."
    echo ""
    echo "🧪 Vérification..."
    if ping -c 1 host.docker.internal > /dev/null 2>&1; then
        echo "✅ host.docker.internal est maintenant résolvable !"
        echo ""
        echo "🎯 Vous pouvez maintenant accéder à Documenso :"
        echo "   http://host.docker.internal:3001"
    else
        echo "⚠️  La résolution ne fonctionne pas encore."
        echo "   Essayez de redémarrer votre navigateur."
    fi
else
    echo "❌ Erreur lors de l'ajout."
    echo "   Essayez manuellement avec :"
    echo "   sudo nano /etc/hosts"
    echo "   Puis ajoutez : 127.0.0.1 host.docker.internal"
fi

