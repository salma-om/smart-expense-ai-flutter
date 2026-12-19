# Gestion du budget mensuel

## Définir ou modifier le budget du mois
Dans Paramètres, sélectionner le mois, saisir un montant positif en MAD dans Budget mensuel, puis enregistrer. Le montant accepte deux décimales maximum. Le budget est associé au compte et au mois sélectionnés ; changer le budget d'un mois ne change pas celui des autres mois. L'enregistrement d'un budget n'ajoute aucune dépense et ne représente pas un versement bancaire.

## Calcul du reste estimé
Le reste estimé est le budget du mois moins la somme des dépenses datées de ce mois. Un reste positif indique une marge disponible par rapport au budget saisi. Un reste négatif indique un dépassement. Ce reste n'est pas le solde d'un compte bancaire : seuls les montants enregistrés dans l'application sont pris en compte. Les dépenses oubliées ne peuvent pas apparaître dans ce calcul.

## Pourcentage du budget et couleurs d'alerte
Lorsque le budget est positif, la part consommée est le total dépensé divisé par le budget. La progression est verte sous 80 %, orange de 80 % à 100 % inclus, et rouge au-delà de 100 %. L'orange invite à surveiller les achats restants ; le rouge signifie que les dépenses enregistrées dépassent le budget prévu. Le chatbot doit utiliser un pourcentage calculé par l'application s'il en reçoit un, pas inventer cette valeur.

## Estimation du reste par jour
Pour le mois en cours, l'estimation du reste par jour répartit le reste positif sur les jours restants, aujourd'hui inclus. Cette estimation change quand une dépense est ajoutée et quand la date avance. Elle vaut zéro si le reste n'est pas positif ou si le mois sélectionné n'est pas le mois en cours. Ce n'est pas un plafond obligatoire ni une prédiction des dépenses futures.

## Budget non défini et mois sans dépense
Un budget non défini signifie qu'aucun montant n'a été enregistré pour ce mois. Cela ne signifie pas que l'utilisateur dispose réellement de zéro dirham. Les dépenses et leurs totaux restent consultables sans budget, mais le chatbot ne doit pas affirmer un reste disponible ou un dépassement fondé sur un budget absent. Un mois sans dépense signifie seulement qu'aucune dépense n'y est enregistrée.

## Répartir un budget entre les catégories
Une répartition par catégorie consiste à prévoir des enveloppes pour l'alimentation, le transport et les autres besoins. Commencer par les charges essentielles, réserver une marge pour les imprévus, puis répartir le reste selon les priorités personnelles. La somme des enveloppes doit correspondre au budget disponible. L'application actuelle conserve un budget global par mois : elle n'enregistre pas encore de plafonds par catégorie. Une proposition du chatbot est une suggestion, pas un budget automatiquement sauvegardé.

## Que faire après un dépassement ?
Examiner les catégories les plus coûteuses et les achats inhabituels avant de changer le budget. Distinguer une dépense ponctuelle d'une hausse récurrente. Réduire les achats reportables si cela est possible, sans compromettre l'alimentation, le logement, la santé ou les déplacements indispensables. Modifier le budget est pertinent seulement s'il correspond mieux aux ressources réelles ; cela n'efface pas les dépenses déjà enregistrées.
