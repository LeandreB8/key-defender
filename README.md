# KeyDefender

Jeu vidéo d'arcade et de dactylographie dans un environnement de bureau simulé, développé avec **Godot Engine 4** (GDScript).

> **Période de développement :** Août – Octobre 2026  
> **Auteur :** Léandre BAUDET (Licence 3 Informatique – Le Mans Université)

---

## Présentation

**KeyDefender** plonge le joueur dans un système d'exploitation simulé (écran de démarrage, bureau interactif, explorateur de fichiers, boutique de thèmes, paramètres) où il doit défendre son CPU en tapant rapidement des mots générés par une banque de mots dynamique.

### Fonctionnalités principales
- **Environnement OS simulé** : écran de boot (`BootScreen.gd`), bureau et icônes interactives (`Desktop.gd`, `DesktopIcon.gd`), applications intégrées (`ExplorerApp.gd`, `SettingsApp.gd`, `ThemeStoreApp.gd`).
- **Gameplay de défense au clavier** : gestion du CPU (`BaseCPU.gd`), boucle de jeu principale (`MainGame.gd`) et banque de mots (`WordBank`).
- **Gestion de profils et audio** : sauvegarde de progression (`ProfileManager.gd`), gestion sonore (`AudioManager`) et architecture modulaire (`scripts/autoload/`, `scripts/core/`, `scripts/ui/`).
- **Support export web local** : script utilitaire Python (`serve_game.py`) pour tester le jeu dans un navigateur.

---

## Stack technique
- **Moteur :** Godot Engine 4 (GL Compatibility)
- **Langages :** GDScript, Python (serveur local de test)
- **Architecture :** Autoload singletons (`GameManager`, `WordBank`, `AudioManager`, `ProfileManager`), séparation `scenes/`, `scripts/`, `assets/`, `data/`.

---

## Lancer le projet en local

1. Cloner le dépôt :
   ```bash
   git clone https://github.com/LeandreB8/key-defender.git
   ```
2. Ouvrir le dossier dans **Godot Engine 4** et lancer la scène principale (`project.godot`).
