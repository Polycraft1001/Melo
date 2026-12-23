# À faire

50 améliorations et fonctionnalités pour Melo. Ce qui existe déjà est décrit dans le [README](README.md#fonctionnalités).

**Priorité** : 🔴 haute · 🟠 moyenne · 🟢 plus tard
**Effort** : S (petit) · M (moyen) · L (gros chantier)

⚠️ Les points cochés sont écrits, mais **pas encore compilés ni testés sur iPhone**.

## Corrections et finitions

- [ ] 1. 🔴 S : corriger le texte d'import qui annonce « 100 premiers titres » pour Spotify, alors que la suite est lue
- [ ] 2. 🔴 S : citer Apple Music et SoundCloud dans les textes de l'import (fait pour la bibliothèque vide)
- [x] 3. 🔴 S : corriger les textes qui disent que Melo ne télécharge aucun fichier audio, faux depuis le mode hors ligne
- [x] 4. 🔴 S : demander confirmation avant de supprimer une playlist depuis la bibliothèque (balayage et appui long)
- [x] 5. 🔴 S : pouvoir annuler un téléchargement en cours, même si aucun titre de la playlist n'est encore téléchargé
- [x] 6. 🟠 S : vider aussi le cache disque des images, pas seulement la mémoire
- [ ] 7. 🟠 S : retirer les mentions dépassées de `docs/DEVELOPPEMENT.md` (« non testé », recommandations « à faire »)

## Lecture

- [x] 8. 🔴 M : reprise complète à la réouverture (titre, position et file d'attente)
- [x] 9. 🟠 S : bouton « Vider la file »
- [x] 10. 🟠 S : enregistrer la file d'attente comme playlist
- [x] 11. 🟠 S : annuler un retrait de la file
- [x] 12. 🟠 S : liker un titre depuis l'écran verrouillé (`likeCommand`)
- [x] 13. 🟠 S : durée libre pour la minuterie de veille
- [x] 14. 🟠 S : baisser le son progressivement à la fin de la minuterie
- [ ] 15. 🟢 S : vitesse de lecture réglable
- [ ] 16. 🟢 L : vrai fondu enchaîné, avec chevauchement des deux titres
- [ ] 17. 🟢 L : égaliseur pour les titres téléchargés seulement (impossible en HLS direct, voir la doc technique)

## Hors ligne

- [x] 18. 🔴 S : afficher l'espace utilisé dans les réglages (`OfflineStore.diskUsage()` existe déjà)
- [x] 19. 🔴 S : bouton « Supprimer tous les téléchargements » (`OfflineStore.removeAll()` existe déjà)
- [x] 20. 🔴 M : option « Télécharger en Wi-Fi seulement »
- [x] 21. 🔴 S : télécharger un titre seul depuis son menu
- [x] 22. 🟠 S : télécharger un album ou tous les titres likés
- [x] 23. 🟠 M : écran des téléchargements (en cours, en échec, relancer, trier par taille)
- [ ] 24. 🟠 M : téléchargement automatique des nouveaux titres d'une playlist choisie
- [x] 25. 🟠 S : filtre « Téléchargés » dans les playlists et les titres likés
- [ ] 26. 🟢 M : enregistrer les paroles avec le titre téléchargé

## Bibliothèque et playlists

- [x] 27. 🔴 M : sauvegarde et restauration complètes dans un fichier (playlists, likes, historique, réglages)
- [ ] 28. 🔴 L : lecture de fichiers locaux (MP3, M4A, FLAC) depuis l'app Fichiers
- [ ] 29. 🟠 M : sélection multiple de titres (ajouter, retirer, télécharger)
- [x] 30. 🟠 S : épingler des playlists en haut de la bibliothèque
- [x] 31. 🟠 S : trier la liste des playlists (nom, date, nombre de titres)
- [ ] 32. 🟠 M : image et description personnalisées pour une playlist
- [ ] 33. 🟠 M : playlists intelligentes (les plus écoutés, jamais écoutés, likés ce mois-ci)
- [ ] 34. 🟢 M : dossiers de playlists

## Découverte et récap

- [ ] 35. 🟠 M : suivre un artiste et afficher ses nouvelles sorties sur l'accueil
- [ ] 36. 🟠 S : bouton « Ne plus recommander » pour un titre ou un artiste
- [ ] 37. 🟠 M : image du récap à partager, dans le style du thème actif
- [ ] 38. 🟢 S : comparer le récap avec la période précédente

## Thèmes et interface

- [ ] 39. 🟠 L : éditeur de thèmes (couleurs, scène, barre de lecture)
- [ ] 40. 🟠 M : partager un thème par fichier ou QR code
- [ ] 41. 🟢 M : thème automatique selon l'heure ou la playlist
- [ ] 42. 🟢 S : taille du texte réglable dans les paroles
- [ ] 43. 🟢 M : image des paroles à partager, limitée à un court extrait

## Intégration iOS

- [ ] 44. 🟠 M : actions Siri et Raccourcis pour lancer une playlist, les titres likés ou une radio
- [ ] 45. 🟢 M : bouton lecture/pause dans le centre de contrôle (iOS 18 et plus)
- [ ] 46. 🟢 L : CarPlay (demande une autorisation d'Apple, difficile à obtenir avec SideStore)

## Qualité et projet

- [ ] 47. 🔴 M : compilation et tests automatiques à chaque push (GitHub Actions)
- [ ] 48. 🔴 S : captures d'écran et GIF des thèmes dans le README et dans `source.json`
- [ ] 49. 🟠 M : traduire l'interface en anglais (langue déclarée dans `Info.plist`, mais aucune traduction)
- [ ] 50. 🟢 L : source Jellyfin ou Navidrome, via `MusicSourceService`

## Ordre conseillé

1. **Correctifs rapides** : 1 et 2
2. **Prochaine version** : 47 et 48
3. **Version suivante** : 28, puis 39 et 40
