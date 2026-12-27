import { defineConfig } from 'vite';

export default defineConfig({
  // Relative asset paths, so the build works at any GitHub Pages repo path.
  base: './',
  build: {
    target: 'es2022',
    // Three.js alone is over the default 500 kB warning threshold; 261 kB gzipped in all.
    chunkSizeWarningLimit: 1000,
  },
});
