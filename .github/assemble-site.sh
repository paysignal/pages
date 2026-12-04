#!/usr/bin/env bash
#
# Builds the folder that gets deployed: the static pages in www/, with the docs site's build
# (docs-site/dist) at /docs. Run it after `npm run build` in docs-site.
#
# Usage: assemble-site.sh <output-dir>
set -euo pipefail

out=${1:?usage: assemble-site.sh <output-dir>}
docs=docs-site/dist

if [ ! -f "$docs/index.html" ]; then
    echo "::error::$docs/index.html is missing — build the docs first ('npm run build' in docs-site)"
    exit 1
fi
if [ -e www/docs ]; then
    echo "::error::www/docs would be replaced by the docs build: the docs are written in docs-site"
    exit 1
fi

rm -rf "$out"
mkdir -p "$out/docs"
cp -a www/. "$out/"
cp -a "$docs/." "$out/docs/"

# The footer, which product-pages.js draws, written into the pages' HTML for a reader that doesn't run script.
if [ ! -f "$out/assets/js/product-pages.js" ]; then
    echo "::error::www/assets/js/product-pages.js is missing: build it with 'node build.mjs --pages --site paysignal' in the portal's ui"
    exit 1
fi
node docs-site/scripts/prerender-footer.mjs "$out" https://paysignal.github.io/pages/

# The footer's links to the portal and to Terms, Privacy and Refunds on codesense.dev follow the stage they are
# deployed to. The bundle and the footer written into the pages carry placeholders for them, as on the other product
# sites. This site has one stage, prod, so they are filled here.
portal=https://my.codesense.dev
codesense=https://codesense.dev
{ grep -rlE '__PORTAL_URL__|__CODESENSE_URL__' "$out" --include='*.html' --include='*.js' --exclude-dir=docs || true; } \
    | xargs -r sed -i "s|__PORTAL_URL__|$portal|g; s|__CODESENSE_URL__|$codesense|g"

# GitHub Pages answers a missing path with the 404.html at the site's root. Until www has its own,
# the docs' one serves: its links carry the full /pages/docs/ path, so it works from there too.
if [ ! -f "$out/404.html" ]; then
    cp "$docs/404.html" "$out/404.html"
fi

# Fail here rather than deploy the wrong thing.
if [ ! -f "$out/index.html" ]; then
    echo "::error::www/index.html is missing: the site has no home page"
    exit 1
fi
if grep -rqE '__[A-Z]+_URL__' "$out" --include='*.html' --include='*.js' --exclude-dir=docs; then
    echo "::error::a placeholder is still in a page or a script after setting the prod URLs"
    exit 1
fi
# A bundle built for local development has the local hosts in it in place of the placeholders
if grep -rqE 'my-local\.codesense\.dev|codesense\.local|pre\.codesense\.dev' "$out" --include='*.html' --include='*.js' --exclude-dir=docs; then
    echo "::error::the site refers to a local or pre host: build the bundle with 'node build.mjs --pages --site paysignal' in the portal's ui"
    exit 1
fi
if [ ! -f "$out/docs/pagefind/pagefind.js" ]; then
    echo "::error::the docs search index is missing from $out/docs/pagefind"
    exit 1
fi

echo "Assembled $out: $(find "$out" -type f | wc -l) files, docs at /docs"
