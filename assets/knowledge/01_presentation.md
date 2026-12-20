# Présentation de SmartExpense AI

## À quoi sert SmartExpense AI ?
SmartExpense AI aide les étudiants à suivre leurs dépenses et à gérer un budget mensuel en dirhams marocains (MAD). L'application permet d'enregistrer les achats du quotidien, de les ranger par catégorie et de consulter les montants dépensés. Elle propose un tableau de bord, une liste de dépenses, des statistiques, des paramètres et un assistant conversationnel. Elle ne se connecte pas à un compte bancaire et ne réalise aucun paiement.

## Fonctionnalités du tableau de bord
Le tableau de bord affiche, pour le mois sélectionné, le budget, le total dépensé, le reste estimé, le nombre de dépenses et une estimation du reste par jour. Il présente également la répartition par catégorie et les dernières dépenses. Les informations sont actualisées après un ajout, une modification ou une suppression. Le sélecteur de mois permet de consulter une autre période ; un mois futur peut être choisi sans créer automatiquement des dépenses.

## Comptes et stockage local
Les dépenses et les budgets sont enregistrés dans une base SQLite sur l'appareil. Les données sont associées au compte connecté. L'inscription crée un compte, puis l'utilisateur doit se connecter pour accéder à ses données. La déconnexion ne supprime pas les dépenses enregistrées. Le stockage local ne constitue pas une synchronisation entre appareils ; une désinstallation peut faire perdre les données locales.

## Rôle de l'assistant SmartExpense AI
L'assistant explique le fonctionnement de l'application et propose des conseils généraux de gestion du budget. Il utilise des documents de connaissance et, lorsque Flutter les transmet, des statistiques agrégées du compte connecté. Le backend FastAPI appelle Gemini pour rédiger la réponse. Le chatbot ne lit pas directement le fichier SQLite du téléphone et ne modifie ni les dépenses ni le budget.

## Catégorisation automatique et intelligence artificielle
La suggestion de catégorie du formulaire repose sur des mots-clés : ce n'est pas une analyse Gemini de chaque achat. L'utilisateur peut choisir une autre catégorie. Le chatbot, lui, utilise un modèle génératif avec une recherche documentaire RAG. La catégorisation locale et l'assistant conversationnel sont donc deux fonctionnalités différentes.
