import { defineConfig } from "vitest/config";
import react from "@vitejs/plugin-react";
import { VitePWA } from "vite-plugin-pwa";

export default defineConfig({
  plugins: [
    react(),
    VitePWA({
      registerType: "autoUpdate",
      includeAssets: ["smalltalk-mark.svg"],
      manifest: {
        name: "Smalltalk — conversation, less pressure",
        short_name: "Smalltalk",
        description: "Bilingual, low-pressure English conversation practice.",
        start_url: "/",
        display: "standalone",
        background_color: "#f8f2e7",
        theme_color: "#1c8178",
        icons: [
          { src: "/icon-192.png", sizes: "192x192", type: "image/png" },
          { src: "/icon-512.png", sizes: "512x512", type: "image/png" },
          { src: "/icon-512.png", sizes: "512x512", type: "image/png", purpose: "maskable" }
        ]
      },
      workbox: {
        navigateFallback: "/index.html",
        globPatterns: ["**/*.{js,css,html,svg,png}"],
        runtimeCaching: [
          {
            urlPattern: ({ request }) => request.destination === "font",
            handler: "CacheFirst",
            options: {
              cacheName: "smalltalk-fonts",
              expiration: { maxEntries: 80, maxAgeSeconds: 60 * 60 * 24 * 365 },
            },
          },
        ]
      },
      devOptions: { enabled: false }
    })
  ],
  server: {
    port: 5173,
    fs: { allow: ["../../.."] },
    proxy: {
      "/api": { target: "http://localhost:8787", changeOrigin: true, ws: true }
    }
  },
  build: { outDir: "dist", sourcemap: true },
  test: { environment: "node" }
});
