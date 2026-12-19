# Questions fréquentes sur SmartExpense AI

## SmartExpense AI est-elle une application bancaire ?
Non. SmartExpense AI enregistre les dépenses saisies par l'utilisateur et les compare à un budget. L'application ne réalise pas de paiement, n'importe pas automatiquement les opérations bancaires et ne vérifie pas le solde d'un compte bancaire. Le reste affiché est un indicateur de budget, pas une preuve de fonds disponibles.

## Dois-je me connecter après l'inscription ?
Oui. Créer un compte ne connecte pas automatiquement l'utilisateur. Après l'inscription, revenir à Connexion et saisir les identifiants. Les dépenses et les budgets sont associés au compte connecté sur l'appareil. La déconnexion ne supprime pas les achats enregistrés.

## Pourquoi mon total semble-t-il incorrect ?
Vérifier le mois choisi, les dates des dépenses, les doublons et les filtres de Mes dépenses. Le total mensuel et celui d'une liste filtrée peuvent porter sur des ensembles différents. Les dépenses non saisies ne peuvent pas être comptées. Le chatbot peut expliquer ces vérifications mais ne peut pas inspecter les fiches individuelles lorsqu'il reçoit uniquement des agrégats.

## Pourquoi le reste est-il négatif ?
Un reste négatif signifie que les dépenses enregistrées dépassent le budget défini pour la période. Vérifier les saisies avant de conclure à un dépassement réel. Un budget absent est une situation différente : il faut d'abord définir un montant pour interpréter correctement le reste disponible.

## Pourquoi une catégorie est-elle mal proposée ?
La suggestion du formulaire utilise des mots-clés et peut se tromper sur une description ambiguë. Choisir manuellement la catégorie adaptée avant d'enregistrer, ou modifier la dépense déjà sauvegardée. Les règles personnalisées sont configurables dans Paramètres, mais ne sont pas conservées durablement comme les dépenses et les budgets.

## L'application fonctionne-t-elle sans Internet ?
La saisie et la consultation des données locales ne nécessitent pas d'appel Gemini. Le chatbot nécessite un backend accessible et une connexion permettant au backend de joindre Gemini. Une panne du chatbot ne signifie pas que les dépenses SQLite ont été effacées. Le serveur doit rester lancé pendant une démonstration locale.

## Quelles données sont envoyées à l'assistant ?
Le contexte actuel peut contenir la question, le mois analysé, le budget, les totaux dépensés, le reste, le reste par jour, le nombre de dépenses, la part du budget consommée, le dépassement éventuel, les montants par catégorie du mois sélectionné ainsi que le total et les catégories du mois précédent. Ces agrégats sont transmis au backend puis au fournisseur Gemini pour rédiger la réponse. Les descriptions des dépenses ne sont pas incluses dans ce bloc. Cela reste une transmission de données financières : ne pas l'assimiler à un traitement entièrement local.

## Pourquoi le chatbot ne répond-il pas à certaines questions ?
Le chatbot est limité aux documents et aux données qui lui sont effectivement transmis. Il ne connaît pas les opérations absentes de l'application, les données d'autres comptes, les tarifs actuels ou les événements futurs. Un message d'erreur réseau ou de quota n'est pas une réponse métier. Une requête acceptée par le serveur ne garantit pas que Gemini soit disponible.

## Puis-je répartir mon budget ou faire modifier une dépense par le chatbot ?
Le chatbot peut expliquer une méthode de répartition et suggérer des pistes générales. Il ne sauvegarde pas de plafonds par catégorie et ne crée, modifie ou supprime aucune dépense. Les changements se font dans les écrans de l'application. Une proposition n'est pas une opération exécutée ; le chatbot ne doit pas affirmer avoir enregistré un changement.

## Le chatbot mémorise-t-il toutes mes questions ?
L'interface peut afficher plusieurs messages de la conversation. Cela ne signifie pas que l'historique complet est envoyé au modèle : le service actuel traite la question avec les extraits et les statistiques fournis pour cet appel. Éviter les questions reposant uniquement sur un pronom comme « et celui-là ? » ; préciser la période et la catégorie dans chaque question.
