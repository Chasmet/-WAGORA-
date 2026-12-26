# Signature Android — documentation uniquement
Aucun keystore, mot de passe, clé privée, certificat de signature privé, jeton ou propriété de signature secrète n'est autorisé dans le dépôt public.

- Identifier le package Android définitif et versionCode/versionName avant premier AAB.
- Générer une clé propre au projet dans un coffre sécurisé séparé au moment approprié, prévoir sauvegarde chiffrée et récupération par le propriétaire.
- Configurer le build/test via variables d'environnement ou mécanisme de secrets approuvé. Ne pas écrire de valeurs dans les fichiers du projet ou les notes. Ne pas réutiliser les clés de KAYRO ou VELUMI sans décision explicite.
- Documenter ici uniquement procédure, identifiant de package, empreinte publique et historique de builds quand ils sont connus. Aujourd'hui : non renseignés, aucune signature créée.
