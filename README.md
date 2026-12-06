# Biomarker Tracker online demo

The online demo of [Biomarker Tracker](https://github.com/ai-2070/biomarker-tracker) at
`demo.biomarkers.ai2070.net`: the app's own static page, in the browser, opened on its made-up
example profile. Everything a visitor adds stays in their browser. The website is
[biomarker-tracker-site](https://github.com/ai-2070/biomarker-tracker-site).

This repository holds no copy of the app. At build time it fetches the app at the version in
`app-version.txt`, applies `patches/online-demo.patch`, and builds the static page into `dist/`.
It uses exactly the Bun version in the app's `packageManager`, because only that version can read
the app's lockfile; when the machine has a different one (Vercel's is older), it installs the right
one from npm into `.bun/`:

```bash
bash scripts/build.sh                                       # needs git, bash and Node
APP_REPO=../biomarker-tracker bash scripts/build.sh         # build from a local checkout instead
```

## What the patch changes

Nothing is switched off: the app's static build already runs in the browser, with one profile
and no server. With `VITE_BT_DEMO=1` the patched app:

- skips the local-server check and opens the example profile on the first visit, with no setup
  screen;
- says in the example banner that this is the online demo, that anything added stays in this
  browser, and links to the desktop download;
- makes the example profile fresh when the demo moves to a new app version (the version its data was made
  with is kept in the visitor's browser), and the example banner has **Start the demo again**, which makes it
  fresh on request, with its dates up to today;
- shows "Brain isn't in the online demo" instead of instructions to start the local server,
  since the assistant needs the desktop app;
- asks search engines not to index it, with a canonical link to the website. `vercel.json`
  also sends `X-Robots-Tag: noindex`.

The files it touches: `apps/web/src/app/onlineDemo.ts` (new), `App.tsx`, `brain/Brain.tsx`,
`components/AppShell.tsx`, `env.d.ts` and `vite.config.ts`.

## A new app release

1. Put the new tag in `app-version.txt` (for example `v1.1.0`).
2. Run `bash scripts/build.sh`. If the patch no longer applies, `git apply` stops the build and
   names the file. Then make the same changes in a checkout of the new tag, and write the patch
   again from it:

   ```bash
   git -C ../biomarker-tracker diff v1.1.0 -- apps/web > patches/online-demo.patch
   ```

3. Open the built page (`npx serve dist`), check the dashboard, the banner and Brain, and push.

The **Build** workflow builds the demo on every push. Once a week it also tries the app's newest
release, so a release that breaks the patch shows up as a failed run before anyone bumps the
version.


## Deploy

Import this repository as a Vercel project. `vercel.json` sets everything: no install step, the
build script, the `dist` output and the noindex header. Add the domain
`demo.biomarkers.ai2070.net` and create the DNS record Vercel shows (a `CNAME` for
`demo.biomarkers`). The app uses hash routes, so no rewrites are needed.

## Licence

This repository is public so the site can be built and deployed from it. It is not open source: no licence is
granted, and all rights are reserved by AI 2070. The app itself, [Biomarker Tracker](https://github.com/ai-2070/biomarker-tracker),
is open source under its own MIT licence.
