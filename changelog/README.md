# Smalltalk Changelog

This folder contains a small Vite site for browsing the Smalltalk build timeline.
It presents release milestones, shipped stories, source notes, and the current PRD
delta in a bilingual interface.

## Run Locally

```sh
npm install
npm run dev
```

The Vite dev server will print the local URL after it starts.

## Edit Content

- Timeline and copy live in `src/content.js`.
- Rendering logic lives in `src/main.js`.
- Page styling lives in `src/styles.css`.

After changing content or styles, run:

```sh
npm run build
```

This checks that the changelog still builds successfully.
