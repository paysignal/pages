# PaySignal docs

The docs for PaySignal, built as a static site with [Starlight](https://starlight.astro.build/) and served at https://paysignal.dev/docs/, beside the home page in `../www`. The pages are written here, in `src/content/docs`.

## Commands

Run from this folder, in PowerShell or any shell. The first time, install the dependencies:

    npm install

| Command | What it does |
|---|---|
| `npm run dev` | Dev server at http://localhost:4321/docs/. Search says it is unavailable in dev |
| `npm run build` | Builds the static site into `dist/`, with the search index and a sitemap |
| `npm run preview` | Serves `dist/` at http://localhost:4321/docs/, as it would be deployed |

**On paysignal.local.** The Caddyfile in `_local` serves `dist/` at http://paysignal.local/docs, beside the home page. Run `npm run build`, then reload; there is no server to restart.

**Search works only after a build.** The index is built with the site, so use `npm run build`, then reload paysignal.local or run `npm run preview`, and press Ctrl+K or click Search.

## Pages

The pages are markdown in `src/content/docs`, one folder for each part of PaySignal: `start`, `signals`, `dotnet`, `ui` and `api`. A folder is a group in the sidebar, so a new markdown file in one joins it, ordered by its `sidebar.order` or else by its name. A new folder needs a group in `astro.config.mjs`. `index.mdx` is the docs' landing page, reached from the "Docs" label in the header. Links between pages include the base: `/docs/signals/overview/`.

Each page has a `description` of 120 to 160 characters, and a title short enough to stay under 60 with the site's name added.

## Counting visits

Visits are counted with OpenPanel, on the docs and on the home page. The
counter is added only when the build has `OPENPANEL_CLIENT_ID` set, from the
repository variable of that name, which holds the client id of the OpenPanel
project. The docs load `www/assets/js/analytics.js` from their head
(`astro.config.mjs`), and `.github/assemble-site.sh` adds the same tag to
each page of `www`, then checks that every page of the site loads it once,
or none does when the build has no id. The file counts page views and clicks
on links that leave the site, and only when the page is served from
paysignal.dev: pre.paysignal.dev and localhost load nothing from OpenPanel
and send nothing.

## Other files

The look is the other product docs' (lpdf.io, authstack.id), copied from authstack's `docs-site`, with PaySignal's mark and tones:

- `src/styles/docs.css`: the neutral surfaces and greys, and the accent tones, with their measured contrast. The brand tokens are not here: it imports `../www/assets/css/brand.css`, so the docs and the home page share one set.
- `src/components/page-frame.astro`: with a mouse, the content scrolls in Starlight's own `.main-frame`, below the header, not in the window (see "Scrolling" in `docs.css`), so the header never shifts between pages that scroll and pages that don't. This component gives the frame keyboard focus on load and keeps a clicked tab in place. A touch screen scrolls the window.
- `src/components/header.astro`: Starlight's header with the pre-release notice as a second, full-width row under it. Its height is `--docs-notice-height` in `docs.css`. Remove the component, its entry in `astro.config.mjs` and that variable at v1.0.
- `src/components/site-title.astro`: the header lockup: the mark at 24px (`codesense/logos/dist/paysignal-mark.svg`) and the word, which go to the home page, and a "Docs" label, which goes to the docs home.
- `src/components/theme-toggle.astro` and `theme-provider.astro`: the half-circle theme toggle in place of Starlight's three-way picker. Dark by default, stored the way the other product sites store it (`src/theme.ts`, key `cs-theme`).
