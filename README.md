# KeyDefender

Jeu hybride **Tower Defense & Dactylographie** dans un environnement de système d'exploitation simulé, développé avec **Godot Engine 4** (GDScript).

> **Période de développement :** Août – Octobre 2026  
> **Auteur :** Léandre BAUDET (Licence 3 Informatique – Le Mans Université)  
> **Téléchargement :** Voir la [Release v1.0](https://github.com/LeandreB8/key-defender/releases/tag/v1.0) (Windows, Linux, Web)

---

## Présentation

**KeyDefender** plonge le joueur au cœur d'un OS simulé où des menaces informatiques (virus, chevaux de Troie, ransomwares, attaques DDoS, rootkits) avancent sur les circuits d'une carte mère pour atteindre le **CPU**. Pour défendre le système, le joueur combine **frappe rapide au clavier** et **placement stratégique de tourelles**.

### Fonctionnalités principales
- **Gameplay hybride Tower Defense + Dactylographie** :
  - Destruction d'ennemis par frappe de mots (`TypingManager.gd`) avec banque multilingue **FR / EN** sur **4 niveaux de difficulté** (`data/words/`) et calcul de précision en temps réel.
  - **4 types de tourelles évolutives** (`Tower.gd`) : **Frost** (ralentissement), **Stun** (étourdissement par arc électrique), **Push** (recul) et **Bounty** (économie), ciblant dynamiquement l'ennemi le plus proche du CPU.
  - **Bestiaire cybersécurité** : Virus, Cheval de Troie, Ransomware, Minions DDoS, Boss DDoS et Boss Rootkit (`scripts/core/`).
- **Progression & cartes variées** :
  - Niveaux à 1, 2 ou 3 voies (`2.1_dual_path.exe`, `2.2_tri_path.exe`, `3.1_kernel_panic.exe`, `3.2_botnet_overload.exe`, `3.3_zero_hour.exe`) et un **mode infini** (`benchmark_infinite.exe`).
- **Interface OS simulée complète** :
  - Écran de démarrage (`BootScreen.gd`), bureau interactif (`Desktop.gd`, `DesktopIcon.gd`), explorateur de niveaux (`ExplorerApp.gd`), boutique de thèmes (`ThemeStoreApp.gd`), paramètres (`SettingsApp.gd`), sauvegarde de profil (`ProfileManager.gd`) et audio complet (`AudioManager.gd`).

---

## Stack technique
- **Moteur :** Godot Engine 4 (GL Compatibility)
- **Langages :** GDScript, Python (`serve_game.py` pour tester l'export web en local)
- **Architecture :** Singletons Autoload (`GameManager`, `WordBank`, `AudioManager`, `ProfileManager`), scènes et scripts modulaires (`scenes/`, `scripts/core/`, `scripts/ui/`).

---

## Lancer le projet en local

1. Cloner le dépôt :
   ```bash
   git clone https://github.com/LeandreB8/key-defender.git
   ```
2. Ouvrir le dossier dans **Godot Engine 4** et lancer le projet (`project.godot`).
3. Ou télécharger directement l'exécutable dans la [Release v1.0](https://github.com/LeandreB8/key-defender/releases/tag/v1.0).
