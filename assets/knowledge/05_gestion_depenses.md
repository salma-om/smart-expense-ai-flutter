# Gestion des dépenses dans SmartExpense AI

## Ajouter une dépense
Appuyer sur le bouton central Ajouter de la barre de navigation. Saisir une description, un montant positif en MAD, la date de l'achat et la catégorie retenue, puis choisir Enregistrer la dépense. Le montant accepte deux décimales maximum. Vérifier la date : c'est elle qui détermine le mois dans lequel la dépense sera comptée. Enregistrer une dépense ne déclenche aucun paiement.

## Choisir la catégorie d'une nouvelle dépense
Le formulaire propose une catégorie à partir des mots-clés de la description. L'utilisateur peut garder la suggestion ou sélectionner une catégorie manuellement. Vérifier la catégorie avant l'enregistrement, notamment pour un achat ambigu. La suggestion locale par mots-clés est distincte du chatbot Gemini et peut fonctionner sans appel au modèle génératif.

## Modifier une dépense enregistrée
Dans Mes dépenses, toucher une dépense pour ouvrir sa fiche préremplie. Une ligne des dernières dépenses du tableau de bord permet aussi d'ouvrir la modification. Corriger les champs souhaités puis enregistrer. Modifier le montant, la date ou la catégorie actualise les totaux et les statistiques concernés ; déplacer la date vers un autre mois déplace aussi la dépense dans les calculs mensuels.

## Supprimer une dépense
La fiche de modification propose Supprimer la dépense avec une demande de confirmation. La liste Mes dépenses permet également une suppression par glissement vers la gauche. Une suppression retire le montant des totaux correspondants. Ne pas supposer qu'une restauration ou une corbeille existe : aucune fonction de récupération n'est garantie. Le chatbot ne peut pas supprimer une dépense à la place de l'utilisateur.

## Rechercher et filtrer les dépenses
Dans Mes dépenses, utiliser le champ de recherche et les filtres disponibles, notamment la catégorie, les dates et l'ordre d'affichage. Les filtres limitent la liste affichée sans effacer les achats. Réinitialiser les filtres si une dépense semble manquer. Le total de la liste filtrée peut être différent du total mensuel du tableau de bord, car les deux vues ne sélectionnent pas nécessairement les mêmes dépenses.

## Corriger un doublon ou une dépense absente
Si un achat a été saisi deux fois, ouvrir les deux fiches, vérifier les dates et les montants, puis supprimer uniquement le doublon confirmé. Si une dépense semble absente, vérifier le compte connecté, les filtres et le mois sélectionné. Ne pas créer automatiquement une nouvelle ligne avant ces vérifications. Le chatbot n'a pas accès aux descriptions individuelles si seules des statistiques agrégées lui sont transmises.
