Ce script PowerShell est un lanceur graphique portable pour les émulateurs de jeux Laserdisc Hypseus et Singe, habillé avec un thème sombre aux couleurs de Tor.
Il est divisé en 4 blocs fonctionnels principaux :

Bloc 1 : Initialisation et configuration portable

• Masquage de la console : Utilise l'API Windows (user32.dll / Kernel32.dll) pour cacher la fenêtre noire de PowerShell au démarrage afin d'offrir une expérience purement graphique.
• Chemins portables : Détecte automatiquement son dossier d'exécution ($PSScriptRoot) et définit les emplacements relatifs pour hypseus.exe, les dossiers vldp, singe, images et le fichier de log hypseus_launcher.log.
• Support manette (Xpadder) : Vérifie si Xpadder.exe et un profil Hypseus.xpadderprofile sont présents ; si oui, il les lance en arrière-plan minimisé (/M) pour permettre de naviguer et jouer à la manette.
• Palette graphique : Définit les codes couleurs (fond sombre #1D1B22 et violet Tor #7D4698 / #A864D0).

Bloc 2 : Interface graphique (Windows Forms)

• Fenêtre fixe : Crée une fenêtre non redimensionnable de 720x540 pixels centrée à l'écran.
• En-tête et contrôles : Affiche le titre, un rappel des raccourcis clavier, et un bouton rapide d'actualisation (R).
• Tableau personnalisé (ListView OwnerDraw) : Crée une liste à deux colonnes (Titre du Jeu et Mode) avec le DoubleBuffered activé via réflexion .NET pour éviter tout scintillement lors de l'affichage des images de fond.
• Boutons d'action : Ajoute les boutons Lancer le jeu, Voir le Log [L] et Quitter [Échap].

Bloc 3 : Détection des jeux, journaux et exécution

• Détection automatique (Refresh-GameList) :
	• Scanne les sous-dossiers de vldp\ pour les jeux Daphne/Hypseus classiques.
	• Scanne les sous-dossiers de singe\ contenant au moins un fichier .singe.
	• Traduit les noms de dossiers techniques (ex. cliff, tron, chantze-hd) en titres complets grâce au dictionnaire $NomsJeux.
• Visionneuse de logs (Show-LogWindow) : Ouvre une fenêtre secondaire affichant les 25 dernières lignes du log du lanceur et du log natif hypseus.log.
• Lancement intelligent (Launch-SelectedGame) :
	• Recherche automatiquement le bon framefile (.txt) et, pour le mode Singe, filtre les scripts secondaires (globals.singe, controls.singe, dossier Scripts, etc.) pour isoler le script principal du jeu.
	• Masque le lanceur ($Form.Hide()), exécute hypseus.exe en plein écran (-fullscreen) et attend sa fermeture (WaitForExit()).
	• Réaffiche le lanceur à la fin de la partie et affiche une boîte d'erreur avec les dernières lignes de hypseus.log si l'émulateur a planté (ExitCode -ne 0).

Bloc 4 : Rendu visuel et navigation clavier

• Arrière-plan dynamique (Update-GameBackground) : Lorsqu'un jeu est sélectionné, cherche une image portant le nom du dossier dans images\ (.jpg, .png, .bmp) et la charge en mémoire sans verrouiller le fichier sur le disque.
• Dessin sur mesure (DrawSubItem) : Dessine l'image de fond sur toute la liste, applique un filtre sombre semi-transparent pour garder le texte lisible, et surligne la ligne sélectionnée en violet.
• Navigation fluide et en boucle : Gère les flèches Haut/Bas (avec retour en haut/bas de liste arrivé aux extrémités), Entrée/Espace pour lancer, L pour les logs, R/F5 pour actualiser et Échap pour quitter.
