# Les Trois Arcanes — Version Godot

Portage du jeu de cartes roguelike sur le moteur **Godot 4.2+**.

## Prérequis

- [Godot 4.2 ou supérieur](https://godotengine.org/download) (gratuit, open source)

## Comment lancer le jeu

1. Télécharge tout le dossier `godot_project/`
2. Ouvre Godot
3. Clique sur **Importer** (Import)
4. Sélectionne le fichier `project.godot` dans le dossier
5. Clique sur **F6** ou **F5** pour lancer le jeu

## Structure du projet

```
godot_project/
├── project.godot          # Configuration du projet Godot
├── icon.svg               # Icône du jeu
├── scenes/
│   └── Main.tscn          # Scène principale
├── scripts/
│   ├── GameData.gd        # Données statiques (cartes, monstres, événements)
│   ├── GameState.gd       # État du jeu (autoload)
│   └── Main.gd            # Interface utilisateur (toutes les vues)
```

## Fonctionnalités

- 🗺️ **Carte de donjon verticale** style Slay the Spire
- 🎴 **Système pierre-papier-ciseaux** avec avantages/contrés
- 👹 **Cartes monstres typées** avec effets uniques
- ⚔️ **Dégâts fixes** (pas de hasard dans les combats)
- 🛡️ **Système de bouclier**
- ❔ **Événements** avec décisions
- 💰 **Boutique** pour acheter des cartes
- ⛲ **Fontaines** pour récupérer des PV
- 💀 **Monstres élites** et **boss finaux**
- 🎁 **Système de récompenses** (choix de cartes)

## Personnalisation

Pour modifier le jeu :
- **Cartes** : édite `scripts/GameData.gd` → constantes `BASE_CARDS`, `LOOT`
- **Monstres** : édite `scripts/GameData.gd` → constante `MONSTER_CARDS`
- **Événements** : édite `scripts/GameData.gd` → constante `EVENTS`
- **Couleurs/thème** : édite les constantes en haut de `scripts/Main.gd`
- **Logique de jeu** : édite `scripts/GameState.gd`

## Prochaines étapes possibles

- [ ] Ajouter des sprites pixel art au lieu des emoji
- [ ] Ajouter des animations de cartes
- [ ] Ajouter des sons et musiques
- [ ] Implémenter le mode coopératif (multijoueur local)
- [ ] Ajouter des succès/accomplissements
- [ ] Sauvegarder la progression
