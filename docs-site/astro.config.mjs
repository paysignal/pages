// The PaySignal docs as a Starlight site, served at paysignal.github.io/pages/docs, beside the home page in
// ../www. See README.md.

import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

// Umami is added only when the build has a website id: the UMAMI_WEBSITE_ID repository variable in CI.
const umamiWebsiteId = process.env.UMAMI_WEBSITE_ID;

export default defineConfig({
    site: 'https://paysignal.github.io',
    base: '/pages/docs',
    integrations: [
        starlight({
            title: 'PaySignal Docs',
            description: 'Guides and reference for PaySignal, which verifies payment webhooks, turns them into neutral signals and makes the provider calls an app needs.',
            favicon: '/favicon.ico',
            head: umamiWebsiteId
                ? [
                    {
                        tag: 'script',
                        attrs: { defer: true, src: 'https://cloud.umami.is/script.js', 'data-website-id': umamiWebsiteId },
                    },
                ]
                : [],
            // The header, frame, title and theme toggle of the other product docs (lpdf.io, authstack.id)
            components: {
                Header: './src/components/header.astro',
                PageFrame: './src/components/page-frame.astro',
                SiteTitle: './src/components/site-title.astro',
                ThemeProvider: './src/components/theme-provider.astro',
                ThemeSelect: './src/components/theme-toggle.astro',
            },
            customCss: ['./src/styles/docs.css'],
            // A folder of pages is a group: add a markdown file to one and it joins the sidebar
            sidebar: [
                { label: 'Getting Started', items: [{ autogenerate: { directory: 'start' } }] },
                { label: 'Signals', items: [{ autogenerate: { directory: 'signals' } }] },
                { label: 'ASP.NET Core', items: [{ autogenerate: { directory: 'dotnet' } }] },
                { label: 'UI components', items: [{ autogenerate: { directory: 'ui' } }] },
                { label: 'API', items: [{ autogenerate: { directory: 'api' } }] },
            ],
        }),
    ],
});
