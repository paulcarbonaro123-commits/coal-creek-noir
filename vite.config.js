import { defineConfig } from 'vite';

export default defineConfig({
  // Relative asset paths, so the build works at any GitHub Pages repo path.
  base: './',
  build: {
    target: 'es2022',
    // Three.js is its own file, so a change to the game does not make anyone download it again.
    rolldownOptions: { output: { codeSplitting: { groups: [{ name: 'three', test: /node_modules[\\/]three/ }] } } },
    // That file is over the default 500 kB threshold by itself.
    chunkSizeWarningLimit: 800,
  },
});
