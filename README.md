# PaySignal pages

The website of PaySignal, served at https://paysignal.github.io/pages/:

| Folder | What it is | Served at |
|---|---|---|
| `www/` | The home page, static files served as they are | https://paysignal.github.io/pages/ |
| `docs-site/` | The docs, a [Starlight](https://starlight.astro.build/) site; see its README | https://paysignal.github.io/pages/docs/ |

## Home page

`www/index.html`, with no build step: the look of the other product sites (lpdf.io, authstack.id, Relayout's), and the docs' theme choice (`cs-theme`), so dark or light carries between the two. Paths are relative, since the site lives under `/pages/`. The demo's place is a window with a line in it until the demo is built. What is in `www/assets`:

| File | What it is | Keep it in step |
|---|---|---|
| `css/relayout.css` | `dist/css/relayout.css` of `@relayoutui/relayout` 0.3.0, the same copy as Relayout's own pages | Copy it again from a newer Relayout release when the other product sites move to it |
| `css/pages-base.css`, `fonts/JetBrainsMono-Variable.ttf` | The product sites' shared look, copied unedited from `codesense/portal/ui/pages` and `ui/assets/fonts` | Copy them again after a change there; never edit the copy |
| `css/brand.css` | PaySignal's tones for `pages-base.css`, with their measured contrast. The docs import it too, so both share one set | |
| `css/home.css`, `js/home.js` | The page's own rules, and its theme toggle | |
| `images/paysignal-mark.svg`, `favicon.ico` | From `codesense/logos/dist`, the same files as the docs' | |

The page loads nothing from another site.

## Locally

The Caddyfile in `_local` serves this repo at http://paysignal.local: `www/` at `/pages/` and the docs' build at `/pages/docs/`, and `/` goes to `/pages/`. Clone the repo into `paysignal/repos/paysignal-pages`. A change in `www/` shows on reload. The docs need `npm run build` in `docs-site` first, then reload; `/pages/docs` is 404 until a build has run.

## Deploy

`.github/workflows/deploy.yml` builds the docs and assembles the site on every pull request (`.github/assemble-site.sh`: `www/`, with the docs' build at `/docs`). A push to `main` deploys it to GitHub Pages once approved in the `production` environment.

Analytics: the docs add the Umami script only when the `UMAMI_WEBSITE_ID` repository variable is set. The home page has none yet.
