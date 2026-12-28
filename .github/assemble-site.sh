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
if [ ! -f "$docs/sitemap-0.xml" ]; then
    echo "::error::$docs/sitemap-0.xml is missing: the site's sitemap lists the pages of the docs from it"
    exit 1
fi
if [ -e www/sitemap.xml ]; then
    echo "::error::www/sitemap.xml would be replaced by the one made here, from the home page and the docs"
    exit 1
fi

rm -rf "$out"
mkdir -p "$out/docs"
cp -a www/. "$out/"
cp -a "$docs/." "$out/docs/"

# The sitemap at the root lists the home page, then each page of the docs, which the docs build names in
# sitemap-0.xml. robots.txt (in www) points crawlers at it.
{
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'
    echo '  <url><loc>https://paysignal.dev/</loc></url>'
    grep -o '<loc>[^<]*</loc>' "$docs/sitemap-0.xml" | sed 's|^|  <url>|; s|$|</url>|'
    echo '</urlset>'
} > "$out/sitemap.xml"

# The footer, which product-pages.js draws, written into the pages' HTML for a reader that doesn't run script. Its links
# carry the placeholders the bundle does, which set-stage.sh fills for each stage.
if [ ! -f "$out/assets/js/product-pages.js" ]; then
    echo "::error::www/assets/js/product-pages.js is missing: build it with 'node build.mjs --pages --site paysignal' in the portal's ui"
    exit 1
fi
node docs-site/scripts/prerender-footer.mjs "$out" https://paysignal.dev/

# GitHub Pages answers a missing path with the 404.html at the site's root. Until www has its own,
# the docs' one serves: its links carry the full /docs/ path, so it works from there too.
if [ ! -f "$out/404.html" ]; then
    cp "$docs/404.html" "$out/404.html"
fi

# Fail here rather than deploy the wrong thing.
if [ ! -f "$out/index.html" ]; then
    echo "::error::www/index.html is missing: the site has no home page"
    exit 1
fi
if [ ! -f "$out/robots.txt" ]; then
    echo "::error::www/robots.txt is missing: crawlers are not pointed at the sitemap"
    exit 1
fi
if [ "$(grep -c '<loc>https://paysignal.dev/docs/' "$out/sitemap.xml")" -eq 0 ]; then
    echo "::error::the sitemap lists no page of the docs: their build should name https://paysignal.dev/docs/ pages"
    exit 1
fi
if [ ! -f "$out/docs/pagefind/pagefind.js" ]; then
    echo "::error::the docs search index is missing from $out/docs/pagefind"
    exit 1
fi

echo "Assembled $out: $(find "$out" -type f | wc -l) files, docs at /docs"
