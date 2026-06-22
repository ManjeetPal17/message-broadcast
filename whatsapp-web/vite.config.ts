import { defineConfig } from 'vite';

export default defineConfig({
  base: '/whatsapp-web/',
  server: {
    port: 5001,
    host: true,
    proxy: {
      '/api': {
        target: 'http://localhost:5000',
        changeOrigin: true,
      }
    }
  }
});
