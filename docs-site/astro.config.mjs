// The PaySignal docs as a Starlight site, served at paysignal.dev/docs, beside the home page in ../www. See README.md.

import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

// OpenPanel's visit counter is added only when the build has a client id: the OPENPANEL_CLIENT_ID repository variable
// in CI. The same files go to pre.paysignal.dev and paysignal.dev, so www/assets/js/analytics.js counts visits to
// paysignal.dev only. The home page loads the same file (.github/assemble-site.sh).
const openpanelClientId = process.env.OPENPANEL_CLIENT_ID;

export default defineConfig({
    site: 'https://paysignal.dev',
    base: '/docs',
    integrations: [
        starlight({
            title: 'PaySignal Docs',
            description: 'Guides and reference for PaySignal, which verifies payment webhooks, turns them into neutral signals and makes the provider calls an app needs.',
            favicon: '/favicon.ico',
            head: openpanelClientId
                ? [
                    {
                        tag: 'script',
                        attrs: {
                            defer: true,
                            src: '/assets/js/analytics.js',
                            'data-client-id': openpanelClientId,
                        },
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
