# NextAnime

NextAnime recommande des anime par swipe : tu notes quelques références, l'application cerne tes goûts et te propose des titres qui te ressemblent, plutôt que ceux que tout le monde regarde. Projet portfolio.

## Fonctionnalités

- **Swipe** pour cerner ses goûts, sans créer de compte
- **Recommandations** personnalisées à partir des swipes
- **Catalogue** filtrable et fiche détaillée de chaque anime
- **Disponibilités de streaming** selon le pays, avec un lien vers la plateforme
- **Watchlist** et **calendrier** des sorties
- **Compte** (Devise) avec export et suppression des données depuis le profil
- **Politique de confidentialité** et balises de partage (Open Graph, Twitter Card)

## Aperçu

![Écran de swipe](docs/screenshots/swipe.png)

![Recommandations personnalisées](docs/screenshots/recommendations.png)

![Catalogue](docs/screenshots/catalogue.png)

![Fiche d'un anime et ses plateformes de streaming](docs/screenshots/anime.png)

![Watchlist](docs/screenshots/watchlist.png)

![Calendrier des sorties](docs/screenshots/calendar.png)

## Stack

Ruby 3.3.5, Rails 8.1, PostgreSQL, Hotwire (Turbo + Stimulus, importmap), Bootstrap + SCSS, ViewComponent (design atomique), Devise, Pundit, Solid Queue, RSpec + Capybara (Selenium, Chrome headless).

Les couleurs, typographies et espacements sont décrits dans [docs/DESIGN_TOKENS.md](docs/DESIGN_TOKENS.md).

## Prérequis

- Ruby 3.3.5
- Node 20.20.2 et Yarn
- PostgreSQL
- Google Chrome (pour les tests système)

## Installation

```bash
git clone git@github.com:mtremauville/nextanime.git
cd nextanime
bin/setup
```

`bin/setup` installe les dépendances, prépare les bases de données (celle de l'application et celle des jobs) puis lance `bin/dev`. Pour ne pas démarrer le serveur : `bin/setup --skip-server`.

`bin/dev` démarre trois process : le serveur (`web`), la compilation du CSS (`css`) et le worker des jobs (`jobs`). L'application est sur http://localhost:3000.

## Importer les données

Le catalogue est vide au départ. Les deux imports AniList sont des jobs : la commande les met en file, puis le worker lancé avec `bin/dev` les exécute, avec une pause entre deux pages. L'import TMDB s'exécute directement dans la commande. Les guillemets sont nécessaires avec zsh.

```bash
bin/rails "anilist:import[500]"          # les 500 anime les plus populaires
bin/rails "anilist:import_airing[500]"   # jusqu'à 500 anime en cours de diffusion
bin/rails "tmdb:import_availabilities[100]"   # où regarder les 100 plus populaires (voir ci-dessous)
bin/rails "tmdb:import[movie,5]"              # les 100 films les plus populaires de TMDB (5 pages de 20)
bin/rails "tmdb:import[tv,5]"                 # les 100 séries les plus populaires de TMDB
bin/rails "tmdb:enrich[100]"                  # mots-clés et où regarder des 100 titres les plus populaires pas encore enrichis
```

Sans argument, la limite est de 500 anime (100 pour les disponibilités). Pour `tmdb:import`, le premier argument (`movie` ou `tv`) est obligatoire et le second est le nombre de pages de 20 titres (5 par défaut). L'import des disponibilités se lance une fois le catalogue importé. L'enrichissement (`tmdb:enrich`) se lance ensuite : il traite les titres TMDB les plus populaires qui n'ont pas encore été enrichis (100 par défaut), avec un appel TMDB par titre.

La progression des imports AniList se suit dans `log/development.log` : chaque page importée y donne une ligne `Performed` (`ImportTopAnimeJob` ou `ImportAiringAnimeJob`).

### Disponibilités de streaming (jeton TMDB)

Les imports TMDB (le catalogue et les disponibilités) ont besoin d'un jeton TMDB. Il est lu dans les credentials Rails sous `tmdb.read_access_token`. Le fichier `config/credentials.yml.enc` du dépôt est chiffré avec la clé de l'auteur : pour utiliser le tien, crée un compte sur [TMDB](https://www.themoviedb.org/), récupère ton « API Read Access Token », puis :

```bash
rm config/credentials.yml.enc
EDITOR=nano bin/rails credentials:edit
```

Ajoute dans le fichier qui s'ouvre :

```yaml
tmdb:
  read_access_token: ton_jeton
```

Ne commite pas ce changement : `config/master.key` reste local.

Pour chaque anime, le lien de streaming est le lien direct d'AniList quand il existe, sinon une recherche sur la plateforme (`config/streaming_platform_searches.yml`), sinon sa page d'accueil (`config/streaming_platform_homepages.yml`).

## Tests et qualité

```bash
bundle exec rspec        # suite complète, tests système et audits d'accessibilité inclus
bundle exec rubocop
bin/brakeman
```

La couverture est mesurée par SimpleCov (rapport dans `coverage/index.html`). Les tests système vérifient aussi l'accessibilité des écrans (axe, cibles tactiles d'au moins 44 px).

La CI (GitHub Actions) exécute trois jobs sur chaque pull request et sur `dev` et `main` : `lint`, `security` et `test`.

## Sources des données

- **Catalogue** : [AniList](https://anilist.co/).
- **Disponibilités de streaming** : données [JustWatch](https://www.justwatch.com/), fournies par l'API [TMDB](https://www.themoviedb.org/) et affichées avec leur source.

This product uses the TMDB API but is not endorsed or certified by TMDB.

## Conventions Git

- `main` (releases) et `dev` (intégration). Chaque branche (`feature/xxx`, `fix/xxx`, `docs/xxx`, `chore/xxx`, `refactor/xxx`) part de `dev` et y revient par pull request avec la CI verte, en squash merge. `dev` est fusionnée dans `main` à chaque release.
- Commits au format Conventional Commits (`feat:`, `fix:`, `test:`, `docs:`, `chore:`, `refactor:`).
- Les messages de commit, les titres et descriptions des pull requests et les noms de branche sont rédigés en anglais.
