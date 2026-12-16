# Retro LUMIX Sync website

Run these commands from `website/` with Node 22 or newer. No dependency install is required.

- `npm run preview` builds the pages and serves them on http://127.0.0.1:4173/. After editing content, run `npm run build` and refresh.
- `npm test` builds temporary preview and production sites and checks the catalog, links, assets, metadata, structured data and sitemap.
- `SITE_URL=https://camera.example npm run build` writes static files to `dist/`. Replace the example with the public HTTPS origin, without a trailing slash. A missing value produces a non-indexable preview.

## Cloudflare Pages

Use the repository root as the working directory so the build has access to `COMPATIBILITY.md`. Use `cd website && npm test && npm run build` as the build command and `website/dist` as the output directory. Set `SITE_URL` only for production. Use a separate preview environment with no value. The site uses directory URLs and a root 404.html.

Once a domain is connected, redirect any alternative hostnames to the chosen origin. Verify the home page, a camera page, the 404 response, robots.txt and sitemap.xml on the public host. Use the canonical HTTPS origin for the App Store marketing link and submit its sitemap to Search Console.

## Content and artwork

- Keep regional names in the same row in [COMPATIBILITY.md](../COMPATIBILITY.md). The first model code determines the URL. Preserve it or redirect the old path if that order changes.
- Update `cameras.js` with each model’s note and North American support code. The tested status is explicitly limited to the GM1S. Review physical results before expanding that list. Update the counts in the tests when the catalog changes.
- Check [Panasonic’s model and release history](https://av.jpn.support.panasonic.com/support/global/cs/soft/image_app/) and [iOS instructions](https://av.jpn.support.panasonic.com/support/global/cs/soft/image_app/dsc/ios/index.html) separately from the app’s hardware results. The model pages link to the original manuals or support pages.
- Edit `guides.js` for guides and `build.js` for shared templates. The directory enhances ordinary links with a local search field. No analytics or external scripts run on the page.
- `bash artwork.sh` regenerates the optimized WebP files from the app icons and screenshots using cwebp. The coast scene is an AI-generated illustration, separate from the app screenshots. The download badge is [Apple’s US App Store artwork](https://tools.applemediaservices.com/api/badges/download-on-the-app-store/black/en-us?size=250x83). DM Sans is self-hosted from @fontsource-variable/dm-sans 5.3.1 with its [OFL license](public/dm-sans-license.txt).
