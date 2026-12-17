# Retro LUMIX Sync website

Run these commands from `website/` with Node 22 or newer. No dependency install is required.

- `npm run preview` builds the pages and serves them on http://127.0.0.1:4173/. After editing content, run `npm run build` and refresh.
- `npm test` builds temporary preview and production sites and checks the catalog, links, assets, metadata, structured data and sitemap.
- `SITE_URL=https://camera.example npm run build` writes static files to `dist/`. Replace the example with the public HTTPS origin, without a trailing slash. A missing value produces a non-indexable preview.

## Cloudflare Pages

The existing Direct Upload project is `retrolumixsync`. Builds require the repository’s root-level `COMPATIBILITY.md` and `PRIVACY.md`. Run `npm test` and `SITE_URL=https://retrolumixsync.com npm run build` from this directory in a clean checkout of the exact merged revision. Upload only `dist/` to the existing Pages project, with the production branch set to main and the full commit hash recorded. Check the project and deployment identity, canonical HTML, sitemap, and public article text independently. The website workflow runs checks only. A merge does not publish the site.

## App Store links

The app listings use `/support/` and `/privacy/`. Edit support instructions in `help.js`. The privacy page uses `../PRIVACY.md` as its source. Use a single title, blank lines between paragraphs, and level-two section headings.

## Blog

Add one JSON file per post in `posts/`. Its lowercase, hyphenated filename becomes the permanent URL under `/blog/`. Use plain text in the title, description, alt text, headings and paragraphs. Each section has a heading and an array of paragraphs. The links array contains label and href pairs for useful internal pages and primary sources. Use an existing illustration under `/images/` or place an original WebP in `public/images/blog/`. Keep the publication date in YYYY-MM-DD format. Preserve it on updates and add an updated date for substantive changes. See `blog.js` for validation and `test.js` for a minimal example.

The build generates the index, navigation, article pages, structured data and sitemap automatically. No empty index is published. Daily editorial changes should only need article JSON and optional WebP images.

## Content and artwork

- Keep regional names in the same row in [COMPATIBILITY.md](../COMPATIBILITY.md). The first model code determines the URL. Preserve it or redirect the old path if that order changes.
- Update `cameras.js` with each model’s note and North American support code. The tested status is explicitly limited to the GM1S. Review physical results before expanding that list. Update the counts in the tests when the catalog changes.
- Check [Panasonic’s model and release history](https://av.jpn.support.panasonic.com/support/global/cs/soft/image_app/) and [iOS instructions](https://av.jpn.support.panasonic.com/support/global/cs/soft/image_app/dsc/ios/index.html) separately from the app’s hardware results. The model pages link to the original manuals or support pages.
- Edit `guides.js` for guides and `build.js` for shared templates. The directory enhances ordinary links with a local search field. The static build adds no analytics scripts. Cloudflare can inject its own Web Analytics beacon in production.
- `bash artwork.sh` regenerates the optimized WebP files from the app icons and screenshots using cwebp. The coast scene is an AI-generated illustration, separate from the app screenshots. The download badge is [Apple’s US App Store artwork](https://tools.applemediaservices.com/api/badges/download-on-the-app-store/black/en-us?size=250x83). DM Sans is self-hosted from @fontsource-variable/dm-sans 5.3.1 with its [OFL license](public/dm-sans-license.txt).

## Camera icon gallery

The gallery at `/app-icons/` uses the checked-in `icons.tsv` catalog and the WebP previews in `public/icons/`. After an icon change, run `./icon-artwork.sh` on macOS with Swift and cwebp installed. It exports the picker’s model names and labels and generates the website images locally. Run `npm test` to check every camera page and the gallery. The static website build itself only needs Node.
